#!/usr/bin/env node
// cwa add|remove theme|component|extension <name>. No dependencies, so it runs from a checkout without a build.
import { spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmdirSync, unlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { createInterface } from 'node:readline/promises'
import { parseArgs } from 'node:util'
import { isOlder, lockedVersion } from './versions.js'

const THEMES_REPO = 'https://github.com/components-web-app/themes.git'
const EXTENSIONS_REPO = 'https://github.com/components-web-app/extensions.git'
// What each kind is, where it lives in its repository, and the file that describes it.
const KINDS = {
  theme: { repo: THEMES_REPO, folder: name => name, json: 'theme.json' },
  component: { repo: THEMES_REPO, folder: name => `components/${name}`, json: 'component.json' },
  extension: { repo: EXTENSIONS_REPO, folder: name => name, json: 'extension.json' },
}
const LOCK = 'cwa.lock.json'
// Before alpha.68 each extension had a lock of its own; they fold into cwa.lock.json.
const oldExtensionLocks = () => readdirSync(root).filter(file => /^cwa\.[a-z][a-z0-9-]*\.lock\.json$/.test(file)).sort()
// Files cwa writes from the lock, never copied from an item.
const EXTENSIONS_JSON = 'app/extensions.json'
const THEMES_JSON = 'app/themes/themes.json'
const COMPONENTS = 'app/themes/components'
const COMPONENTS_CONFIG = `${COMPONENTS}/nuxt.config.ts`
const HIDDEN_PACKAGES = ['app/themes/package.json', 'app/themes/pnpm-workspace.yaml']
const PACKAGE_JSON = 'app/package.json'
const COMPOSER_JSON = 'api/composer.json'
const FLEX_FILES = [COMPOSER_JSON, 'api/composer.lock', 'api/symfony.lock', 'api/.env', 'api/.env.dev', 'api/.env.test', 'api/.gitignore']
// A theme's or component's PHP, and settings for the bundles it installs.
const API_FILES = /^(?:(?:src|templates|config\/serializer|tests)\/|config\/(?:packages|routes)\/(?:(?:dev|prod|test)\/)?[^/]+\.yaml$)/
const NAME = /^[a-z][a-z0-9-]*$/
// In the template repository only. Peers such as vue come from app/node_modules, so there's never a second copy.
const THEME_WORKSPACE = 'packages: []\nautoInstallPeers: false\nnodeLinker: hoisted\nlockfile: false\n'
const USAGE = `Usage: cwa add theme|component|extension <name or folder> [options]
       cwa remove theme|component|extension <name> [options]

A project has one theme, and any number of components and extensions.
Themes and components come from ${THEMES_REPO} (a theme such as playground,
a component from components/), extensions from ${EXTENSIONS_REPO}; a folder (../themes/playground) uses your own copy.
Adding a theme or component adds the components it needs first. Run it in the project's root, with the stack running (sh bin/up).

  --reset-database   delete everything in the local database, then load the fixtures:
                     the example pages after add, the starter home page after remove
  --no-pages         add theme: leave out the example pages
  --no-database      only change files
  --ref <ref>        add: the branch or tag of the repository (default main)
  --force            remove: also delete files you changed or added
  -y, --yes          don't ask before changing files; remove theme then keeps its components
  -h, --help         show this help`

const DIFFERS = `The database already differed from your entities, so the migration would include those changes too.
"docker compose exec php bin/console doctrine:schema:update --dump-sql" lists them. A DROP deletes a table or column and everything in it:
never run or deploy a migration with one unless you want that. Make the two match, then add it again.
If they're from something you removed, add that back, or use --reset-database on a local database you don't need.`

const root = process.cwd()
const at = path => join(root, path)
const sha = contents => createHash('sha256').update(contents).digest('hex')
const list = paths => paths.map(path => `  ${path}`).join('\n')
const json = path => JSON.parse(readFileSync(at(path), 'utf8'))
const run = (command, args, cwd = root) => {
  const { status, stdout, stderr } = spawnSync(command, args, { cwd, encoding: 'utf8' })
  return { ok: status === 0, stdout: (stdout ?? '').trim(), out: `${stdout ?? ''}${stderr ?? ''}`.trim() }
}
const php = (...args) => run('docker', ['compose', 'exec', '-T', 'php', ...args])
const symfony = (failure, ...args) => {
  const { ok, out } = php('bin/console', '--no-interaction', '--no-ansi', ...args)
  if (!ok) throw new Error(`${failure}\n\n${out}`)
  return out
}
const label = (kind, name) => `the ${name} ${kind}`

/** Runs a command in the app's image, whether or not the stack is running, then gives the files it wrote back to you. */
function inApp(failure, command, ...written) {
  const owner = process.getuid ? ` && chown ${process.getuid()}:${process.getgid()} ${written.join(' ')}` : ''
  const { ok, out } = run('docker', ['compose', 'run', '--rm', '--no-deps', '-T', 'app', 'sh', '-c', `${command}${written.length ? owner : ''}`])
  if (!ok) throw new Error(`${failure}\n\n${out}`)
}

/** Changes app/package.json's dependencies and the lockfile to match, or neither. */
function changePackages(change) {
  const before = readFileSync(at(PACKAGE_JSON), 'utf8')
  const pkg = JSON.parse(before)
  pkg.dependencies = Object.fromEntries(Object.entries(change({ ...pkg.dependencies })).sort(([a], [b]) => a < b ? -1 : 1))
  writeFileSync(at(PACKAGE_JSON), `${JSON.stringify(pkg, null, 2)}\n`)
  try {
    inApp('app/pnpm-lock.yaml couldn\'t be updated.', 'pnpm install --lockfile-only --no-frozen-lockfile --ignore-scripts', 'pnpm-lock.yaml')
  }
  catch (error) {
    writeFileSync(at(PACKAGE_JSON), before)
    throw error
  }
}

/** Runs composer in the php container, where Symfony Flex also switches a package's bundle on or off. */
function composer(failure, before, ...args) {
  const { ok, out } = php('composer', ...args, '--no-interaction', '--no-ansi', '--no-progress')
  const written = [...changedSince(before).keys()].filter(path => path.startsWith('api/') && existsSync(at(path))).map(path => path.slice(4))
  if (process.getuid && written.length) php('chown', `${process.getuid()}:${process.getgid()}`, ...new Set([...written, ...written.map(dirname).filter(dir => dir !== '.')]))
  if (!ok) throw new Error(`${failure}\n\n${out}`)
}

/** The items' files, and those cwa, Composer, Symfony Flex and pnpm change. Nothing else, so undoing a failure never undoes your own edits. */
function snapshot(paths) {
  const files = Object.assign(new Map(), { paths })
  const read = (path) => {
    // A key file that only root can read is never an item's.
    try { files.set(path, readFileSync(at(path))) }
    catch (error) { if (!['EACCES', 'ENOENT'].includes(error.code)) throw error }
  }
  const walk = (dir) => {
    if (!existsSync(at(dir))) return
    for (const entry of readdirSync(at(dir), { withFileTypes: true })) {
      const path = `${dir}/${entry.name}`
      if (entry.isFile()) read(path)
      else if (entry.isDirectory() && entry.name !== 'node_modules' && path !== 'api/config/jwt') walk(path)
    }
  }
  for (const path of [LOCK, ...oldExtensionLocks(), EXTENSIONS_JSON, PACKAGE_JSON, 'app/pnpm-lock.yaml', ...FLEX_FILES, ...paths]) read(path)
  for (const dir of ['api/config', 'api/migrations', 'app/themes']) walk(dir)
  return files
}

/** Each path that differs from the snapshot, with the contents it had. */
function changedSince(before) {
  const now = snapshot(before.paths)
  return new Map([...new Set([...before.keys(), ...now.keys()])]
    .filter(path => !(before.has(path) && now.has(path) && before.get(path).equals(now.get(path))))
    .map(path => [path, before.get(path)]))
}

/** Puts the project's files back as they were, and the installed Composer packages if those changed. */
function restore(before, withComposer) {
  const files = () => {
    for (const [path, contents] of changedSince(before)) contents ? write(path, contents) : remove(path)
  }
  files()
  if (!withComposer) return
  const { ok, out } = php('composer', 'install', '--no-interaction', '--no-ansi', '--no-progress')
  files()
  if (!ok) console.warn(`api/vendor couldn't be put back. Run "docker compose exec php composer install".\n${out}`)
}

/** The template repository itself (or a fork), where themes and components must stay out of git. Projects made from it aren't. */
const isTemplateRepository = () => existsSync(at('cwa-manifest.json')) && existsSync(at('bin/template/check-plain.sh'))
  && /[/:]components-web-app(?:\.git)?\/?$/m.test(run('git', ['config', '--get-regexp', '^remote\\..*\\.url$']).stdout)

function filesIn(dir, prefix = '') {
  if (!existsSync(join(dir, prefix))) return []
  return readdirSync(join(dir, prefix), { withFileTypes: true }).flatMap((entry) => {
    const path = prefix ? `${prefix}/${entry.name}` : entry.name
    if (entry.name === '.DS_Store' || entry.name === 'node_modules') return []
    if (entry.isDirectory()) return filesIn(dir, path)
    if (!entry.isFile()) throw new Error(`${join(dir, path)} isn't a plain file, so cwa can't copy it`)
    return [path]
  }).sort()
}

function write(path, contents) {
  mkdirSync(dirname(at(path)), { recursive: true })
  try { writeFileSync(at(path), contents) }
  catch (error) {
    // On Linux the app container's own install, run as root, can own pnpm-lock.yaml. Your folder lets you replace it.
    if (error.code !== 'EACCES') throw error
    unlinkSync(at(path))
    writeFileSync(at(path), contents)
  }
}

function remove(path) {
  if (existsSync(at(path))) unlinkSync(at(path))
  for (let dir = dirname(path); dir !== '.' && existsSync(at(dir)) && !readdirSync(at(dir)).length; dir = dirname(dir)) rmdirSync(at(dir))
}

/** Hides these paths from git in this clone only; none clears them. */
function hideFromGit(paths) {
  const file = resolve(root, run('git', ['rev-parse', '--git-path', 'info/exclude']).stdout)
  const [start, end] = [`# cwa theme in ${root}: start\n`, `# cwa theme in ${root}: end\n`]
  let text = existsSync(file) ? readFileSync(file, 'utf8') : ''
  const from = text.indexOf(start)
  const to = text.indexOf(end)
  if (from !== -1 && to > from) text = text.slice(0, from) + text.slice(to + end.length)
  if (paths.length) text = `${text}${text && !text.endsWith('\n') ? '\n' : ''}${start}${paths.map(path => `/${path}\n`).join('')}${end}`
  mkdirSync(dirname(file), { recursive: true })
  writeFileSync(file, text)
}

async function ask(question) {
  const prompt = createInterface({ input: process.stdin, output: process.stdout })
  const answer = await prompt.question(`${question} (y/N) `)
  prompt.close()
  return /^y(?:es)?$/i.test(answer.trim())
}

async function confirmed(question, yes) {
  if (yes) return true
  if (!process.stdin.isTTY) throw new Error(`${question} Run it in a terminal, or pass --yes.`)
  return ask(question)
}

// ---- The lock ----

/** cwa.lock.json, with locks from before alpha.68 folded in: {version: 2, theme?, components: {}, extensions: {}}. */
function readLock() {
  const lock = { version: 2, components: {}, extensions: {}, ...existsSync(at(LOCK)) ? json(LOCK) : {} }
  lock.folded = []
  if (lock.version === 1) {
    // One theme, with the themes it needed as layers.
    const old = lock
    const layers = existsSync(at(THEMES_JSON)) ? json(THEMES_JSON) : [old.theme]
    const declared = existsSync(at(HIDDEN_PACKAGES[0])) ? Object.keys(json(HIDDEN_PACKAGES[0]).dependencies ?? {}) : old.packages ?? []
    const files = Object.fromEntries(Object.entries(old.files).filter(([path]) => ![THEMES_JSON, ...HIDDEN_PACKAGES].includes(path)))
    Object.assign(lock, { version: 2, components: {}, extensions: {}, theme: { name: old.theme, layers, files, migration: old.migration, packages: declared, addedPackages: old.packages ?? [], composer: old.composer ?? [], addedComposer: old.composer ?? [], extensions: old.extensions ?? [], components: [], addedComponents: [] } })
    for (const key of ['files', 'migration', 'packages', 'composer']) delete lock[key]
    lock.folded.push(LOCK)
  }
  for (const file of oldExtensionLocks()) {
    const old = json(file)
    lock.extensions[old.theme] = { files: old.files, migration: old.migration, needs: old.needs ?? [], nuxtModules: old.nuxtModules ?? [], packages: old.packages ?? [], addedPackages: old.packages ?? [], composer: old.composer ?? [], addedComposer: old.composer ?? [] }
    lock.folded.push(file)
  }
  if (!lock.theme) delete lock.theme
  return lock
}

/** Every item in the lock, as [kind, name, entry]. */
const items = lock => [
  ...lock.theme ? [['theme', lock.theme.name, lock.theme]] : [],
  ...Object.entries(lock.components).map(([name, entry]) => ['component', name, entry]),
  ...Object.entries(lock.extensions).map(([name, entry]) => ['extension', name, entry]),
]
const entryOf = (lock, kind, name) => kind === 'theme' ? (lock.theme?.name === name ? lock.theme : undefined) : lock[`${kind}s`][name]

/** Writes the lock and the files cwa makes from it, and hides them all from git in the template repository. */
function saveLock(lock, hidden) {
  const { folded, ...data } = lock
  const empty = !data.theme && !Object.keys(data.components).length && !Object.keys(data.extensions).length
  if (empty) remove(LOCK)
  else write(LOCK, `${JSON.stringify(data, null, 2)}\n`)
  for (const file of oldExtensionLocks()) remove(file)
  // The layers, highest first: the theme's, then the components', which the theme can restyle.
  const layers = [...data.theme?.layers ?? [], ...Object.keys(data.components).length ? ['components'] : []]
  if (layers.length) write(THEMES_JSON, `${JSON.stringify(layers)}\n`)
  else remove(THEMES_JSON)
  const configs = Object.keys(data.components).filter(name => `${COMPONENTS}/.config/${name}/nuxt.config.ts` in data.components[name].files).sort()
  if (Object.keys(data.components).length) {
    write(COMPONENTS_CONFIG, `// Written by cwa: the components' own Nuxt settings, each a layer of this one.\nexport default defineNuxtConfig({\n  $meta: { name: 'components' },\n  extends: [${configs.map(name => `'./.config/${name}'`).join(', ')}],\n})\n`)
  }
  else remove(COMPONENTS_CONFIG)
  const modules = Object.values(data.extensions).flatMap(entry => entry.nuxtModules ?? [])
  if (modules.length) write(EXTENSIONS_JSON, `${JSON.stringify(modules)}\n`)
  else remove(EXTENSIONS_JSON)
  if (hidden) {
    const paths = items(data).flatMap(([, , entry]) => [...Object.keys(entry.files), entry.migration]).filter(path => path?.startsWith('api/'))
    hideFromGit(empty ? [] : [LOCK, 'app/themes/', ...new Set(paths)])
  }
}

// ---- Finding and reading items ----

/** A clone of each repository and ref, made once per run, and the commit it's at. */
const clones = new Map()
function clone(repo, ref) {
  const key = `${repo}#${ref}`
  if (!clones.has(key)) {
    const dir = mkdtempSync(join(tmpdir(), 'cwa-'))
    const { ok, out } = run('git', ['clone', '--quiet', '--depth', '1', `--branch=${ref}`, repo, dir])
    if (!ok) throw new Error(`Couldn't download ${repo} at ${ref}. Pass a folder instead.\n\n${out}`)
    clones.set(key, { dir, commit: run('git', ['rev-parse', 'HEAD'], dir).stdout })
  }
  return clones.get(key)
}

/** Where an item came from: its repository and ref, or a folder, and the commit its files are from. */
function sourceOf(dir, origin) {
  if (origin) return { source: { repo: origin.repo, ref: origin.ref }, commit: origin.commit }
  const commit = run('git', ['rev-parse', 'HEAD'], dir)
  const dirty = commit.ok && run('git', ['status', '--porcelain', '--', '.'], dir).stdout !== ''
  return { source: { folder: dir }, ...commit.ok ? { commit: commit.stdout } : {}, ...dirty ? { changed: true } : {} }
}

/** Reads one item's description from its folder. */
function readItem(kind, dir, origin) {
  const file = join(dir, KINDS[kind].json)
  if (!existsSync(file)) throw new Error(`No ${KINDS[kind].json} in ${dir}, so it isn't a ${kind}`)
  const item = { ...JSON.parse(readFileSync(file, 'utf8')), kind, dir, ...sourceOf(dir, origin) }
  if (!NAME.test(item.name ?? '') || (kind === 'theme' && item.name === 'components')) throw new Error(`${file} has an invalid name: ${item.name}`)
  for (const name of [...item.needs ?? [], ...item.components ?? [], ...item.extensions ?? []]) {
    if (!NAME.test(name)) throw new Error(`${file} names an invalid ${kind} or component: ${name}`)
  }
  for (const [name, constraint] of Object.entries(item.composer ?? {})) {
    if (!/^[a-z0-9][a-z0-9_.-]*\/[a-z0-9][a-z0-9_.-]*$/.test(name) || typeof constraint !== 'string' || !/^[\w.*^~<>=!|@, -]+$/.test(constraint)) throw new Error(`${file} has an invalid Composer package: ${name} ${constraint}`)
  }
  if (kind === 'extension') {
    if (!Object.keys(item.composer ?? {}).length && !Object.keys(item.packages ?? {}).length) throw new Error(`${file} lists no Composer or npm package`)
    for (const name of item.nuxtModules ?? []) {
      if (!(name in (item.packages ?? {}))) throw new Error(`${file}: the Nuxt module ${name} isn't one of its npm packages`)
    }
  }
  return item
}

/** The item asked for, by name from its repository or from a folder. */
function findItem(kind, target, ref) {
  if (/[/\\.]/.test(target)) return readItem(kind, realpathSync(resolve(target)))
  if (!NAME.test(target)) throw new Error(`"${target}" isn't a ${kind}'s name or folder`)
  const { repo, folder } = KINDS[kind]
  const { dir, commit } = clone(repo, ref)
  if (!existsSync(join(dir, folder(target)))) throw new Error(`There's no ${kind} called ${target}.`)
  return readItem(kind, join(dir, folder(target)), { repo, ref, commit })
}

/** A theme or component the item needs, from beside it: the same clone, or the same folder of themes. */
function sibling(item, kind, name) {
  const top = item.kind === 'component' ? dirname(dirname(item.dir)) : dirname(item.dir)
  const dir = join(top, KINDS[kind].folder(name))
  if (!existsSync(dir)) throw new Error(`${label(item.kind, item.name)} needs the ${name} ${kind}, which isn't in ${top}`)
  return readItem(kind, dir, item.source.repo ? { ...item.source, commit: item.commit } : undefined)
}

/** The theme and the themes it needs: the order of its Nuxt layers. */
function themeLayers(theme, found = []) {
  if (!found.some(({ name }) => name === theme.name)) {
    found.push(theme)
    for (const name of theme.needs ?? []) themeLayers(sibling(theme, 'theme', name), found)
  }
  return found
}

/** The components these need and the project doesn't have, the ones they need first. */
function neededComponents(lock, from, found = []) {
  for (const owner of from) {
    for (const name of [...owner.components ?? [], ...owner.kind === 'component' ? owner.needs ?? [] : []]) {
      if (lock.components[name] || found.some(item => item.name === name)) continue
      const component = sibling(owner, 'component', name)
      neededComponents(lock, [component], found)
      if (!found.some(item => item.name === name)) found.push(component)
    }
  }
  return found
}

// ---- Checks ----

function checkVersions(adding) {
  // The version pnpm locked, not the range: ^2.0.0-alpha.88 can install beta.1. A project not installed yet has only the range.
  const pnpmLock = existsSync(at('app/pnpm-lock.yaml')) ? readFileSync(at('app/pnpm-lock.yaml'), 'utf8') : ''
  const installed = lockedVersion(pnpmLock, '@cwa/nuxt') ?? json(PACKAGE_JSON).dependencies?.['@cwa/nuxt'] ?? ''
  const composerLock = existsSync(at('api/composer.lock')) ? json('api/composer.lock') : { packages: [] }
  const bundle = composerLock.packages.find(({ name }) => name === 'components-web-app/api-components-bundle')?.version ?? ''
  for (const { kind, name, module, bundle: needed } of adding) {
    if (module && !installed.includes('edge') && isOlder(installed, module)) throw new Error(`${label(kind, name)} needs @cwa/nuxt ${module} or later. This project has ${installed}.`)
    if (needed && bundle && !bundle.startsWith('dev-') && isOlder(bundle, needed)) throw new Error(`${label(kind, name)} needs api-components-bundle ${needed} or later. This project has ${bundle}.`)
  }
}

/** Stops when a component the project has is older than the one these items need, and says how to replace it. `module` is its version: a component raises it when what it offers changes. */
function checkInstalledComponents(lock, adding, item) {
  const old = new Map()
  for (const owner of adding) {
    for (const name of [...owner.components ?? [], ...owner.kind === 'component' ? owner.needs ?? [] : []]) {
      const entry = lock.components[name]
      if (!entry || old.has(name)) continue
      const { module } = sibling(owner, 'component', name)
      if (module && isOlder(entry.module ?? '0', module)) old.set(name, `${label(owner.kind, owner.name)} needs a newer ${name} component: yours is for @cwa/nuxt ${entry.module ?? 'an older version'}, the new one for ${module}`)
    }
  }
  if (!old.size) return
  // What uses them has to go first, and come back last.
  const going = []
  const visit = (kind, name) => {
    if (going.some(other => other.kind === kind && other.name === name)) return
    for (const [otherKind, otherName] of usersOf(lock, kind, name)) visit(otherKind, otherName)
    going.push({ kind, name })
  }
  for (const name of old.keys()) visit('component', name)
  const top = item.kind === 'component' ? dirname(dirname(item.dir)) : dirname(item.dir)
  const from = (kind, name) => item.source.repo ? `${name}${item.source.ref === 'main' ? '' : ` --ref ${item.source.ref}`}` : join(top, KINDS[kind].folder(name))
  const back = [...going].reverse().filter(({ kind, name }) => !(kind === item.kind && name === item.name))
  const commands = [
    ...going.map(({ kind, name }) => `cwa remove ${kind} ${name} --no-database`),
    ...[...back, item].map(({ kind, name }) => `cwa add ${kind} ${from(kind, name)} --no-database`),
  ]
  throw new Error(`${[...old.values()].join('\n')}\nNothing was changed. Commit your work, then replace them in this order. Your content stays in the database:\n${list(commands)}\nThen, with the stack running, "docker compose exec php bin/console doctrine:migrations:diff" writes a migration if their tables changed. Read it before you run it.`)
}

function checkExtensions(lock, adding) {
  for (const item of adding) {
    const missing = [...item.kind === 'extension' ? item.needs ?? [] : [], ...item.extensions ?? []].filter(name => !lock.extensions[name])
    if (missing.length) throw new Error(`${label(item.kind, item.name)} needs the ${missing.join(', ')} extension. Add it first: cwa add extension ${missing[0]}`)
  }
}

/** Whether app/node_modules has a package, as @nuxt/ui's TipTap is: a second copy of ProseMirror or Yjs breaks the editor. */
function isInstalled(name, range) {
  const file = at(`app/node_modules/${name}/package.json`)
  if (!existsSync(file)) return false
  const { version } = JSON.parse(readFileSync(file, 'utf8'))
  return version.split('.')[0] === range.match(/\d+/)?.[0] && !isOlder(version, range)
}

/** Each npm or Composer package these items need, with its version: the first item that names one wins. */
const declared = (adding, key) => Object.assign({}, ...adding.map(item => item[key] ?? {}).reverse())

/** The npm packages and constraints of every item in the lock, from app/themes/package.json in the template repository. */
function hiddenPackages(lock) {
  const all = new Set(items(lock).flatMap(([, , entry]) => entry.packages ?? []))
  const known = existsSync(at(HIDDEN_PACKAGES[0])) ? json(HIDDEN_PACKAGES[0]).dependencies ?? {} : {}
  return Object.fromEntries(Object.entries(known).filter(([name]) => all.has(name)))
}

function checkDatabase(reset) {
  if (!php('true').ok) throw new Error('The stack isn\'t running. Start it with "sh bin/up", or pass --no-database.')
  if (!reset) return
  // Only ever empties the dev stack's own database, whatever DATABASE_URL says.
  const [env, host] = php('php', '-r', 'require "vendor/autoload.php"; (new Symfony\\Component\\Dotenv\\Dotenv())->bootEnv(".env"); echo $_SERVER["APP_ENV"], " ", parse_url($_SERVER["DATABASE_URL"], PHP_URL_HOST);').stdout.split(' ')
  if (env !== 'dev' || host !== 'database') throw new Error(`--reset-database only empties the dev stack's own database. This is ${env || 'unknown'}, on ${host || 'an unknown host'}.`)
}

/** Migrations here only go up, so the generated down() goes. */
const withoutDown = code => code.replace(/\n\s*public function down\(Schema \$schema\): void\n {4}\{[\s\S]*?\n {4}\}\n/, '\n').replace(/\n+\}\n*$/, '\n}\n')

function emptyDatabase() {
  symfony('The database couldn\'t be emptied.', 'doctrine:schema:drop', '--full-database', '--force')
  symfony('The migrations failed.', 'app:database:migrate')
}

const loadFixtures = () => symfony('The fixtures couldn\'t be loaded.', 'doctrine:fixtures:load', '--append')

// The app's own install on restart can leave node_modules behind its lockfile after a remove then an add, so install first.
const INSTALL = 'docker compose exec app pnpm install --frozen-lockfile'

function restartApp() {
  console.log('Installing the app\'s npm packages and restarting the app container...')
  const installed = run('docker', ['compose', 'exec', '-T', 'app', 'pnpm', 'install', '--frozen-lockfile'])
  if (!installed.ok) console.warn(`Run it yourself: ${INSTALL}\n${installed.out}`)
  const { ok, out } = run('docker', ['compose', 'restart', 'app'])
  if (!ok) console.warn(`Restart it yourself: docker compose restart app\n${out}`)
}

// Deletes app/themes/node_modules' copy of a dependency app/node_modules has on the same major, so there's one TipTap, ProseMirror and Yjs.
const PRUNE_SCRIPT = `const fs = require('fs'), keep = new Set(process.argv.slice(1)), major = d => JSON.parse(fs.readFileSync(d + '/package.json', 'utf8')).version.split('.')[0]
const names = fs.readdirSync('node_modules').flatMap(n => n.startsWith('@') ? fs.readdirSync('node_modules/' + n).map(s => n + '/' + s) : n.startsWith('.') ? [] : [n])
for (const n of names) { try { if (!keep.has(n) && major('node_modules/' + n) === major('../node_modules/' + n)) fs.rmSync('node_modules/' + n, { recursive: true }) } catch {} }`
const PRUNE_HIDDEN = `echo ${Buffer.from(PRUNE_SCRIPT).toString('base64')} | base64 -d | node -`
// Vite keeps its pre-bundled copies of the packages it saw, so a changed app/themes/node_modules needs a new one.
const CLEAR_VITE_CACHE = 'rm -rf node_modules/.cache/vite'

/** Installs the npm packages every item in the template repository needs and app/node_modules lacks, in app/themes/node_modules. */
function installHidden(packages) {
  if (Object.keys(packages).length) {
    write(HIDDEN_PACKAGES[0], `${JSON.stringify({ private: true, dependencies: packages }, null, 2)}\n`)
    write(HIDDEN_PACKAGES[1], THEME_WORKSPACE)
    inApp('The npm packages couldn\'t be installed.', `cd themes && pnpm install --ignore-scripts && ${PRUNE_HIDDEN} ${Object.keys(packages).join(' ')} && ${CLEAR_VITE_CACHE}`)
  }
  else {
    for (const path of HIDDEN_PACKAGES) remove(path)
    if (existsSync(at('app/themes/node_modules'))) inApp('app/themes/node_modules couldn\'t be deleted.', `rm -rf themes/node_modules && ${CLEAR_VITE_CACHE}`)
  }
}

// ---- What an item copies ----

function apiFile(item, base, file) {
  if (!API_FILES.test(file) || (item.kind === 'extension' && file.startsWith('tests/'))) throw new Error(`${label(item.kind, item.name)} can't add api/${file}`)
  return { path: `api/${file}`, from: join(base, file) }
}

/** The files an item copies, and where to. */
function plan(item, { pages }) {
  const { kind, name, dir } = item
  if (kind === 'extension') return filesIn(join(dir, 'install', 'api')).map(file => apiFile(item, join(dir, 'install', 'api'), file))
  if (kind === 'component') {
    const own = `${COMPONENTS}/.config/${name}/nuxt.config.ts`
    return [
      ...filesIn(join(dir, 'app')).map(file => ({ path: file === 'nuxt.config.ts' ? own : `${COMPONENTS}/${file}`, from: join(dir, 'app', file) })),
      ...filesIn(join(dir, 'api')).map(file => apiFile(item, join(dir, 'api'), file)),
    ]
  }
  return [
    ...filesIn(join(dir, 'app')).map(file => ({ path: `app/themes/${name}/${file}`, from: join(dir, 'app', file) })),
    ...filesIn(join(dir, 'api')).map(file => apiFile(item, join(dir, 'api'), file)),
  ].filter(({ path }) => pages || !path.startsWith('api/src/DataFixtures/'))
}

// ---- add ----

async function add(kind, target, opts) {
  const lock = readLock()
  const item = findItem(kind, target, opts.ref)
  const hidden = isTemplateRepository()
  if (entryOf(lock, kind, item.name)) throw new Error(`This project already has ${label(kind, item.name)}.`)
  if (kind === 'theme' && lock.theme) throw new Error(`This project already has the ${lock.theme.name} theme. A project has one theme: remove it first with "cwa remove theme ${lock.theme.name}".`)
  if (kind === 'extension' && hidden) throw new Error('An extension changes files the template repository tracks. Make a project to use it in: node packages/create-cwa/bin/create-cwa.js my-site --template-dir .')
  if (kind !== 'theme' && !opts.pages) throw new Error('--no-pages is for themes: a component never adds content.')
  const layers = kind === 'theme' ? themeLayers(item) : []
  const components = kind === 'extension' ? [] : neededComponents(lock, kind === 'theme' ? layers : [item])
  // What this add brings, the item last: its components and layers come first.
  const adding = [...components, ...kind === 'theme' ? layers.slice().reverse() : [item]]
  checkVersions(adding)
  checkInstalledComponents(lock, adding, item)
  checkExtensions(lock, adding)
  const pages = kind === 'theme' && opts.pages && existsSync(at('api/src/DataFixtures/AppScaffold.php'))
  const files = adding.flatMap(each => plan(each, { pages }).map(file => ({ ...file, owner: each })))
  const twice = files.map(({ path }) => path).filter((path, i, all) => all.indexOf(path) !== i)
  if (twice.length) throw new Error(`Two of the items being added have the same files:\n${list([...new Set(twice)])}`)
  const existing = files.map(({ path }) => path).filter(path => existsSync(at(path)))
  if (existing.length) throw new Error(`These files already exist, and cwa never replaces one:\n${list(existing)}`)
  if (opts.database) checkDatabase(opts['reset-database'])
  // Tables left by an earlier "cwa remove" differ now, and match again once the classes are back.
  const differed = opts.database && !opts['reset-database'] && !/Nothing to update/.test(symfony('Couldn\'t check the database.', 'doctrine:schema:update', '--dump-sql'))

  const npmWanted = declared(adding, 'packages')
  const { dependencies = {}, devDependencies = {} } = json(PACKAGE_JSON)
  if (hidden && !existsSync(at('app/node_modules/nuxt/package.json')) && Object.keys(npmWanted).length) throw new Error('app/node_modules is empty. Start the stack first with "sh bin/up".')
  const npmAdded = Object.keys(npmWanted).filter(name => !dependencies[name] && !devDependencies[name] && !(hidden && isInstalled(name, npmWanted[name])))
  const composerWanted = declared(adding, 'composer')
  const composerJson = json(COMPOSER_JSON)
  for (const name of Object.keys(composerWanted)) {
    if (composerJson['require-dev']?.[name]) throw new Error(`${name} is needed in production, but ${COMPOSER_JSON} has it in require-dev. Move it to require first.`)
  }
  const composerAdded = Object.keys(composerWanted).filter(name => !composerJson.require?.[name])
  if (composerAdded.length && hidden) throw new Error(`${item.name} installs Composer packages (${composerAdded.join(', ')}), which would change files the template repository tracks. Make a project to use it in: node packages/create-cwa/bin/create-cwa.js my-site --template-dir .`)
  if (composerAdded.length && !opts.database && !php('true').ok) throw new Error('The stack isn\'t running, and the Composer packages need it. Start it with "sh bin/up".')

  console.log(`${item.name}: ${item.description ?? ''}\nFrom ${item.source.repo ? `${item.source.repo} at ${item.source.ref} (${item.commit.slice(0, 7)})` : item.dir}`)
  if (components.length) console.log(`With the components it needs: ${components.map(({ name }) => name).join(', ')}`)
  console.log(`${files.length} files${hidden ? ', hidden from git in this clone' : ''}.`)
  if (npmAdded.length) console.log(`npm packages, in ${hidden ? 'app/themes/node_modules' : PACKAGE_JSON}: ${npmAdded.join(', ')}`)
  if (composerAdded.length) console.log(`Composer packages, in ${COMPOSER_JSON}: ${composerAdded.map(name => `${name} ${composerWanted[name]}`).join(', ')}`)
  if (opts['reset-database']) console.log('Everything in the local database will be deleted.')
  if (!await confirmed(`Add ${label(kind, item.name)}?`, opts.yes)) return console.log('Nothing was changed.')

  const contents = files.map(({ path, from, owner }) => ({ path, owner, contents: readFileSync(from) }))
  const entry = each => ({
    source: each.source,
    ...each.commit ? { commit: each.commit } : {},
    ...each.changed ? { changed: true } : {},
    files: Object.fromEntries(contents.filter(file => file.owner === each).map(file => [file.path, sha(file.contents)])),
    packages: Object.keys(each.packages ?? {}),
    addedPackages: npmAdded.filter(name => name in (each.packages ?? {}) && adding.find(other => name in (other.packages ?? {})) === each),
    composer: Object.keys(each.composer ?? {}),
    addedComposer: composerAdded.filter(name => name in (each.composer ?? {}) && adding.find(other => name in (other.composer ?? {})) === each),
    ...each.module ? { module: each.module } : {},
  })
  for (const component of components) lock.components[component.name] = { ...entry(component), needs: component.needs ?? [] }
  if (kind === 'component') lock.components[item.name] = { ...entry(item), needs: item.needs ?? [] }
  if (kind === 'extension') lock.extensions[item.name] = { ...entry(item), needs: item.needs ?? [], nuxtModules: item.nuxtModules ?? [] }
  if (kind === 'theme') {
    const all = layers.map(entry)
    lock.theme = {
      name: item.name,
      layers: layers.map(({ name }) => name),
      source: item.source,
      ...item.commit ? { commit: item.commit } : {},
      ...item.changed ? { changed: true } : {},
      files: Object.assign({}, ...all.map(each => each.files)),
      packages: [...new Set(all.flatMap(each => each.packages))],
      addedPackages: [...new Set(all.flatMap(each => each.addedPackages))],
      composer: [...new Set(all.flatMap(each => each.composer))],
      addedComposer: [...new Set(all.flatMap(each => each.addedComposer))],
      extensions: [...new Set(layers.flatMap(layer => layer.extensions ?? []))],
      // The components it needs, and those this add brought, which "cwa remove theme" offers to remove.
      components: [...new Set(layers.flatMap(layer => layer.components ?? []))],
      addedComponents: components.map(({ name }) => name),
    }
  }
  const owner = kind === 'theme' ? lock.theme : entryOf(lock, kind, item.name)
  const save = () => saveLock(lock, hidden)
  if (hidden) console.log(run('sh', ['bin/template/check-plain.sh', '--install-hook']).out)
  const before = snapshot(contents.map(({ path }) => path))
  try {
    // The lock first, so "cwa remove" can clear an add that stopped half way.
    save()
    for (const file of contents) write(file.path, file.contents)
    if (composerAdded.length) {
      console.log('Adding the Composer packages...')
      composer('The Composer packages couldn\'t be installed.', before, 'require', ...composerAdded.map(name => `${name}:${composerWanted[name]}`))
    }
    if (npmAdded.length) {
      console.log('Adding the npm packages...')
      if (hidden) installHidden({ ...hiddenPackages(lock), ...Object.fromEntries(npmAdded.map(name => [name, npmWanted[name]])) })
      else changePackages(all => ({ ...all, ...Object.fromEntries(npmAdded.map(name => [name, npmWanted[name]])) }))
    }

    if (opts.database) {
      if (opts['reset-database']) emptyDatabase()
      if (!/Nothing to update/.test(symfony('Symfony couldn\'t load the new classes.', 'doctrine:schema:update', '--dump-sql'))) {
        if (differed) throw new Error(DIFFERS)
        const migrations = readdirSync(at('api/migrations'))
        symfony('The migration couldn\'t be created.', 'doctrine:migrations:diff')
        const created = readdirSync(at('api/migrations')).find(file => !migrations.includes(file))
        if (!created) throw new Error('The new migration isn\'t in api/migrations.')
        owner.migration = `api/migrations/${created}`
        // The components this add brought have their tables in it too.
        for (const component of components) lock.components[component.name].migration = owner.migration
        if (process.getuid) php('chown', `${process.getuid()}:${process.getgid()}`, owner.migration.replace('api/', ''))
        write(owner.migration, withoutDown(readFileSync(at(owner.migration), 'utf8')))
        save()
        symfony('The migration failed.', 'app:database:migrate')
        console.log(`Created and ran ${owner.migration}.`)
      }
    }
  }
  catch (error) {
    console.log('That failed, so the project is being put back as it was...')
    restore(before, composerAdded.length)
    if (hidden) {
      saveLock(readLock(), true)
      if (npmAdded.length) installHidden(hiddenPackages(readLock()))
    }
    throw error
  }

  if (opts.database) {
    // An emptied database gets the fixtures back: the theme's example pages, else the starter home page.
    if (pages || opts['reset-database']) {
      // The theme is in and migrated by now, so a failure here leaves it installed and says what to do.
      try {
        loadFixtures()
        if (!pages) console.log('Loaded the starter home page.')
        else console.log(opts['reset-database'] ? 'Loaded the example pages.' : 'Loaded the example pages that were missing. Pages you already had, Home included, are unchanged.')
      }
      catch (error) {
        console.error(`${item.name} was added, but the ${pages ? 'example pages' : 'fixtures'} couldn't be loaded:\n\n${error.message}\n\nFix that, then run "docker compose exec php bin/console doctrine:fixtures:load --append". Or take the theme out again: cwa remove theme ${item.name}`)
        process.exitCode = 1
      }
    }
    restartApp()
  }
  else if (npmAdded.length && !hidden) console.log(`Then update the app's packages: ${INSTALL} && docker compose restart app`)
  if (lock.folded.length) console.log(`${lock.folded.filter(file => file !== LOCK).join(', ') || 'The old lock'} ${lock.folded.length > 1 ? 'are' : 'is'} now in ${LOCK}.`)
  console.log(`${item.name} added.${hidden ? ' Git ignores its files here.' : ` Commit its files with ${LOCK}${kind === 'extension' && lock.extensions[item.name].nuxtModules.length ? `, ${EXTENSIONS_JSON}` : ''}${npmAdded.length ? `, ${PACKAGE_JSON}, app/pnpm-lock.yaml` : ''}${composerAdded.length ? `, ${COMPOSER_JSON}, api/composer.lock, api/symfony.lock, api/config` : ''}.`}`)
}

// ---- remove ----

/** Who still needs this item, among the others in the lock. */
function usersOf(lock, kind, name) {
  return items(lock).filter(([otherKind, otherName, entry]) => !(otherKind === kind && otherName === name) && (
    (kind === 'component' && (otherKind === 'component' ? entry.needs : entry.components)?.includes(name))
    || (kind === 'extension' && ((otherKind === 'extension' && entry.needs?.includes(name)) || (otherKind === 'theme' && entry.extensions?.includes(name))))
  ))
}

const neededBy = (lock, kind, name) => usersOf(lock, kind, name).map(([otherKind, otherName]) => label(otherKind, otherName))

/** How many rows use a component: content of its types, pages and layouts on its templates, and rows of its own classes. 0 when none, undefined when that can't be told. */
function storedContent(entry) {
  const names = (pattern, map) => [...new Set(Object.keys(entry.files).map(path => path.match(pattern)?.[1]).filter(Boolean).map(map))]
  // The bundle's discriminator is the class's short name in lower case, for its own classes (Collection, Form) too.
  // Any file in a type's folder: the form component ships only parts and variants of the module's Form.
  const types = names(/\/cwa\/components\/([A-Za-z0-9]+)\//, name => name.toLowerCase())
  const pages = names(/\/cwa\/pages\/([A-Za-z0-9]+)\.vue$/, name => `CwaPage${name}`)
  const layouts = names(/\/cwa\/layouts\/([A-Za-z0-9-]+)\.vue$/, name => `CwaLayout${name.split('-').map(part => part.charAt(0).toUpperCase() + part.slice(1)).join('')}`)
  const quoted = values => values.length ? values.map(value => `'${value}'`).join(', ') : 'NULL'
  const sql = `SELECT (SELECT COUNT(*) FROM _acb_abstract_component WHERE dtype IN (${quoted(types)})) + (SELECT COUNT(*) FROM _acb_page WHERE ui_component IN (${quoted(pages)})) + (SELECT COUNT(*) FROM _acb_layout WHERE ui_component IN (${quoted(layouts)})) AS used`
  const used = php('bin/console', '--no-interaction', '--no-ansi', 'dbal:run-sql', sql)
  const rows = used.stdout.match(/^\s*(\d+)\s*$/m)
  if (!used.ok || !rows) return undefined
  let total = Number(rows[1])
  // Classes that aren't components, such as page data.
  for (const path of Object.keys(entry.files).filter(file => /^api\/src\/Entity\/[^/]+\.php$/.test(file))) {
    if (!existsSync(at(path))) continue
    const code = readFileSync(at(path), 'utf8')
    const namespace = code.match(/^namespace\s+([\w\\]+);/m)?.[1]
    const cls = code.match(/^(?:final\s+|abstract\s+|readonly\s+)*class\s+(\w+)/m)
    if (!namespace || !cls || /abstract\s+class/.test(cls[0]) || types.includes(cls[1].toLowerCase())) continue
    const { ok, out, stdout } = php('bin/console', '--no-interaction', '--no-ansi', 'doctrine:query:dql', `SELECT COUNT(e) FROM ${namespace}\\${cls[1]} e`, '--hydrate=single_scalar')
    // No table, so no rows: an emptied database whose migration has gone.
    if (!ok && /SQLSTATE\[42P01\]/.test(out)) continue
    const count = stdout.match(/(?:int|string)\((\d+)\)(?: "(\d+)")?/)
    if (!ok || !count) return undefined
    total += Number(count[2] ?? count[1])
  }
  return total
}

async function removeItem(kind, name, opts, lock = readLock()) {
  const entry = entryOf(lock, kind, name)
  if (!entry) throw new Error(kind === 'theme' && lock.theme ? `This project has the ${lock.theme.name} theme, not ${name}.` : `This project has no ${kind} called ${name}.`)
  const needing = neededBy(lock, kind, name)
  if (needing.length) throw new Error(`${needing.join(' and ').replace(/^the/, 'The')} ${needing.length > 1 ? 'need' : 'needs'} ${name}. Remove ${needing.length > 1 ? 'them' : 'it'} first.`)
  const paths = Object.keys(entry.files)
  const outside = [...paths, entry.migration ?? 'api/migrations/x'].filter(path => !/^(?:app\/themes|api)\//.test(path) || path.split('/').includes('..'))
  if (outside.length) throw new Error(`${LOCK} lists files ${label(kind, name)} can't have:\n${list(outside)}`)
  const changed = paths.filter(path => existsSync(at(path)) && sha(readFileSync(at(path))) !== entry.files[path])
  // Files you added in the theme's own folders. The components' folder is shared, so nothing there counts.
  const added = kind === 'theme' ? entry.layers.flatMap(layer => filesIn(at(`app/themes/${layer}`)).map(file => `app/themes/${layer}/${file}`)).filter(path => !(path in entry.files)) : []
  if ((changed.length || added.length) && !opts.force) {
    throw new Error(`Nothing was removed, because you changed or added these files. Copy what you want to keep, then pass --force:\n${list([...changed, ...added])}`)
  }
  const hidden = isTemplateRepository()
  if (opts.database && !opts.checked) checkDatabase(opts['reset-database'])
  const others = items(lock).filter(([otherKind, otherName]) => !(otherKind === kind && otherName === name)).map(([, , other]) => other)
  const { dependencies = {} } = json(PACKAGE_JSON)
  const npmGone = (entry.addedPackages ?? []).filter(pkg => pkg in dependencies && !others.some(other => other.packages?.includes(pkg)))
  const { require = {} } = json(COMPOSER_JSON)
  const composerGone = (entry.addedComposer ?? []).filter(pkg => pkg in require && !others.some(other => other.composer?.includes(pkg)))
  if (composerGone.length && !opts.database && !php('true').ok) throw new Error('The stack isn\'t running, and removing the Composer packages needs it. Start it with "sh bin/up".')
  if (composerGone.length) console.log(`Composer packages to remove: ${composerGone.join(', ')}`)
  if (!opts.quiet) {
    if (opts['reset-database']) console.log('Everything in the local database will be deleted.')
    else if (kind === 'extension') console.log(`The tables ${name} added, and everything in them, stay in the database.`)
    else console.log(`The ${kind}'s tables and content stay in the database, and the API fails on content whose class is gone.\nTo keep the rest of the site working, delete that content in the admin first.`)
  }
  if (!opts.asked && !await confirmed(`Remove ${label(kind, name)} (${paths.length + added.length} files)?`, opts.yes)) return console.log('Nothing was changed.')

  const before = snapshot(paths)
  try {
    if (npmGone.length && !hidden) {
      console.log(`Removing the npm packages it added: ${npmGone.join(', ')}`)
      changePackages(all => Object.fromEntries(Object.entries(all).filter(([pkg]) => !npmGone.includes(pkg))))
    }
    // Before the bundles go, as Symfony can't load settings or classes for one that's missing.
    for (const path of [...paths, ...added]) remove(path)
    // Symfony's cache still names the files that went (serializer mappings, classes) until it's rebuilt.
    if (paths.some(path => path.startsWith('api/'))) php('sh', '-c', 'rm -rf "var/cache/${APP_ENV:-dev}"')
    if (composerGone.length) {
      console.log('Removing the Composer packages it added...')
      composer('The Composer packages couldn\'t be removed. Your own code may use them.', before, 'remove', ...composerGone)
    }
    // A project may have deployed the migration, so it stays there.
    if (hidden && entry.migration && !others.some(other => other.migration === entry.migration)) remove(entry.migration)
    if (kind === 'theme') delete lock.theme
    else delete lock[`${kind}s`][name]
    saveLock(lock, hidden)
    if (hidden) installHidden(hiddenPackages(lock))
  }
  catch (error) {
    console.log('That failed, so the project is being put back as it was...')
    restore(before, composerGone.length)
    if (hidden) {
      saveLock(readLock(), true)
      installHidden(hiddenPackages(readLock()))
    }
    throw error
  }
  if (!hidden && entry.migration && !opts.quiet) console.log(`${entry.migration} was kept, because you may have deployed it. "doctrine:migrations:diff" now writes one that drops its tables and everything in them: don't deploy that unless you want it.`)
  console.log(`${name} removed.`)
  return { npm: npmGone.length }
}

async function removeCommand(kind, name, opts) {
  const lock = readLock()
  const theme = kind === 'theme' ? lock.theme : undefined
  const result = await removeItem(kind, name, opts, lock)
  if (!result) return
  let npm = result.npm
  if (theme) {
    if (opts.database && opts['reset-database']) {
      emptyDatabase()
      loadFixtures()
      console.log('The database is back to the starter home page.')
    }
    // The components the theme added: those with content stay; the rest are yours to keep or remove.
    // Those that need others first, so a component they needed can go too.
    for (const component of [...theme.addedComponents ?? []].reverse()) {
      const now = readLock()
      const entry = now.components[component]
      if (!entry) continue
      const needing = neededBy(now, 'component', component)
      if (needing.length) {
        console.log(`Kept the ${component} component: ${needing.join(' and ')} ${needing.length > 1 ? 'need' : 'needs'} it.`)
        continue
      }
      const rows = opts.database ? storedContent(entry) : undefined
      if (rows) {
        console.log(`Kept the ${component} component: the database has content for it.`)
        continue
      }
      const why = rows === 0 ? 'nothing in the database uses it' : 'it may still be used'
      if (opts.yes || !process.stdin.isTTY) {
        console.log(`Kept the ${component} component (${why}). To remove it: cwa remove component ${component}`)
        continue
      }
      if (await ask(`The ${theme.name} theme added the ${component} component, and ${why}. Remove it?`)) {
        npm += (await removeItem('component', component, { ...opts, force: true, checked: true, asked: true, quiet: true }, now)).npm
      }
    }
  }
  if (opts.database) {
    if (!theme && opts['reset-database']) {
      emptyDatabase()
      loadFixtures()
      console.log('The database is back to the starter home page.')
    }
    restartApp()
  }
  else if (npm) console.log(`Then update the app's packages: ${INSTALL} && docker compose restart app`)
  if (!opts['reset-database'] && kind !== 'extension') console.warn('The database still has the tables and any content you left in them. Adding them again brings that content back.')
}

async function main() {
  const { values: opts, positionals: [command, kind, target, ...rest] } = parseArgs({
    allowPositionals: true,
    allowNegative: true,
    options: {
      'reset-database': { type: 'boolean', default: false },
      'pages': { type: 'boolean', default: true },
      'database': { type: 'boolean', default: true },
      'ref': { type: 'string', default: 'main' },
      'force': { type: 'boolean', default: false },
      'yes': { type: 'boolean', short: 'y', default: false },
      'help': { type: 'boolean', short: 'h', default: false },
    },
  })
  if (opts.help) return console.log(USAGE)
  if (!['add', 'remove'].includes(command) || !(kind in KINDS) || !target || rest.length) {
    if (['add', 'remove'].includes(command) && kind && !(kind in KINDS) && !target) throw new Error(`Name what it is: cwa ${command} theme ${kind}, cwa ${command} component ${kind} or cwa ${command} extension ${kind}.\n\n${USAGE}`)
    throw new Error(USAGE)
  }
  if (!existsSync(at('api/composer.json')) || !existsSync(at('app/nuxt.config.ts'))) throw new Error('Run this in the root of a CWA project (the folder with api/ and app/).')
  if (opts['reset-database'] && !opts.database) throw new Error('Use --reset-database or --no-database, not both.')
  await (command === 'add' ? add(kind, target, opts) : removeCommand(kind, target, opts))
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error)
  process.exit(1)
})
