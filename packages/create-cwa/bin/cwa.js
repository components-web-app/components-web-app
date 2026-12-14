#!/usr/bin/env node
// cwa add <theme> / cwa remove <theme>. No dependencies, so it runs from a checkout without a build.
import { spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmdirSync, unlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { createInterface } from 'node:readline/promises'
import { parseArgs } from 'node:util'

const THEMES_REPO = 'https://github.com/components-web-app/themes.git'
const EXTENSIONS_REPO = 'https://github.com/components-web-app/extensions.git'
const LOCK = 'cwa.lock.json'
// An extension sits beside the theme and other extensions, so each has a lock of its own.
const lockOf = ({ name, extension }) => extension ? `cwa.${name}.lock.json` : LOCK
const extensionLocks = () => readdirSync(root).filter(file => /^cwa\.[a-z][a-z0-9-]*\.lock\.json$/.test(file)).sort()
// The Nuxt modules of every extension added, which nuxt.config.ts reads.
const EXTENSIONS_JSON = 'app/extensions.json'
const THEMES_JSON = 'app/themes/themes.json'
const PACKAGE_JSON = 'app/package.json'
const COMPOSER_JSON = 'api/composer.json'
const FLEX_FILES = [COMPOSER_JSON, 'api/composer.lock', 'api/symfony.lock', 'api/.env', 'api/.env.dev', 'api/.env.test', 'api/.gitignore']
// A theme's PHP, and settings for the bundles it installs.
const API_FILES = /^(?:(?:src|templates|config\/serializer|tests)\/|config\/(?:packages|routes)\/(?:(?:dev|prod|test)\/)?[^/]+\.yaml$)/
// In the template repository only. Peers such as vue come from app/node_modules, so there's never a second copy.
const THEME_WORKSPACE = 'packages: []\nautoInstallPeers: false\nnodeLinker: hoisted\nlockfile: false\n'
const USAGE = `Usage: cwa add <theme or extension> [options]
       cwa remove <theme or extension> [options]

A name from ${THEMES_REPO} (playground) or ${EXTENSIONS_REPO} (ecommerce), or a folder (../themes/playground).
A project has one theme, and any number of extensions.
Run it in the project's root, with the stack running (sh bin/up).

  --reset-database   delete everything in the local database, then load the fixtures:
                     the theme's example pages after add, the starter home page after remove
  --no-pages         add: leave out the example pages
  --no-database      only change files
  --ref <ref>        add: the branch or tag of the themes repository (default main)
  --force            remove: also delete theme files you changed or added
  -y, --yes          don't ask before changing files
  -h, --help         show this help`

const DIFFERS = `The database already differed from your entities, so the theme's migration would include those changes too.
"docker compose exec php bin/console doctrine:schema:update --dump-sql" lists them. A DROP deletes a table or column and everything in it:
never run or deploy a migration with one unless you want that. Make the two match, then add the theme again.
If they're from a theme you removed, add that theme back, or use --reset-database on a local database you don't need.`

const root = process.cwd()
const at = path => join(root, path)
const sha = contents => createHash('sha256').update(contents).digest('hex')
const list = paths => paths.map(path => `  ${path}`).join('\n')
const run = (command, args) => {
  const { status, stdout, stderr } = spawnSync(command, args, { cwd: root, encoding: 'utf8' })
  return { ok: status === 0, stdout: (stdout ?? '').trim(), out: `${stdout ?? ''}${stderr ?? ''}`.trim() }
}
const php = (...args) => run('docker', ['compose', 'exec', '-T', 'php', ...args])
const symfony = (failure, ...args) => {
  const { ok, out } = php('bin/console', '--no-interaction', '--no-ansi', ...args)
  if (!ok) throw new Error(`${failure}\n\n${out}`)
  return out
}

/** Runs a command in the app's image, whether or not the stack is running, then gives the files it wrote back to you. */
function inApp(failure, command, ...written) {
  const owner = process.getuid ? ` && chown ${process.getuid()}:${process.getgid()} ${written.join(' ')}` : ''
  const { ok, out } = run('docker', ['compose', 'run', '--rm', '--no-deps', '-T', 'app', 'sh', '-c', `${command}${written.length ? owner : ''}`])
  if (!ok) throw new Error(`${failure}\n\n${out}`)
}

/** Changes app/package.json's dependencies and the lockfile to match, or neither. */
function changePackages(change) {
  const before = readFileSync(at(PACKAGE_JSON), 'utf8')
  const json = JSON.parse(before)
  json.dependencies = Object.fromEntries(Object.entries(change({ ...json.dependencies })).sort(([a], [b]) => a < b ? -1 : 1))
  writeFileSync(at(PACKAGE_JSON), `${JSON.stringify(json, null, 2)}\n`)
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

/** The theme's files, and those Composer, Symfony Flex and pnpm change. Nothing else, so undoing a failure never undoes your own edits. */
function snapshot(paths, lockFile = LOCK) {
  const files = Object.assign(new Map(), { paths, lockFile })
  const read = (path) => {
    // A key file that only root can read is never a theme's.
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
  for (const path of [lockFile, EXTENSIONS_JSON, PACKAGE_JSON, 'app/pnpm-lock.yaml', ...FLEX_FILES, ...paths]) read(path)
  for (const dir of ['api/config', 'api/migrations', 'app/themes']) walk(dir)
  return files
}

/** Each path that differs from the snapshot, with the contents it had. */
function changedSince(before) {
  const now = snapshot(before.paths, before.lockFile)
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

/** The template repository itself (or a fork), where a theme must stay out of git. Projects made from it aren't. */
const isTemplateRepository = () => existsSync(at('cwa-manifest.json')) && existsSync(at('bin/template/check-plain.sh'))
  && /[/:]components-web-app(?:\.git)?\/?$/m.test(run('git', ['config', '--get-regexp', '^remote\\..*\\.url$']).stdout)

function filesIn(dir, prefix = '') {
  if (!existsSync(join(dir, prefix))) return []
  return readdirSync(join(dir, prefix), { withFileTypes: true }).flatMap((entry) => {
    const path = prefix ? `${prefix}/${entry.name}` : entry.name
    if (entry.name === '.DS_Store' || entry.name === 'node_modules') return []
    if (entry.isDirectory()) return filesIn(dir, path)
    if (!entry.isFile()) throw new Error(`${join(dir, path)} isn't a plain file, so it can't be in a theme`)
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

async function confirmed(question, yes) {
  if (yes) return true
  if (!process.stdin.isTTY) throw new Error(`${question} Run it in a terminal, or pass --yes.`)
  const prompt = createInterface({ input: process.stdin, output: process.stdout })
  const answer = await prompt.question(`${question} (y/N) `)
  prompt.close()
  return /^y(?:es)?$/i.test(answer.trim())
}

function findTheme(theme, ref) {
  if (/[/\\.]/.test(theme)) return realpathSync(resolve(theme))
  if (!/^[a-z][a-z0-9-]*$/.test(theme)) throw new Error(`"${theme}" isn't a theme's name or folder`)
  for (const [repo, what] of [[THEMES_REPO, 'themes'], [EXTENSIONS_REPO, 'extensions']]) {
    const dir = mkdtempSync(join(tmpdir(), `cwa-${what}-`))
    const { ok, out } = run('git', ['clone', '--quiet', '--depth', '1', `--branch=${ref}`, repo, dir])
    if (!ok) throw new Error(`Couldn't download the ${what}. Pass a theme's or extension's folder instead.\n\n${out}`)
    if (existsSync(join(dir, theme))) return join(dir, theme)
  }
  throw new Error(`There's no theme or extension called ${theme}.`)
}

/** The theme, then the themes it needs: the order of the Nuxt layers. */
function readThemes(dir, found = []) {
  const extension = existsSync(join(dir, 'extension.json'))
  if (!extension && !existsSync(join(dir, 'theme.json'))) throw new Error(`No theme.json or extension.json in ${dir}`)
  const theme = { ...JSON.parse(readFileSync(join(dir, extension ? 'extension.json' : 'theme.json'), 'utf8')), extension }
  if (extension) return checkExtension(theme, dir) && [{ ...theme, dir }]
  for (const name of [theme.name, ...theme.needs ?? []]) {
    if (!/^[a-z][a-z0-9-]*$/.test(name ?? '')) throw new Error(`${dir}/theme.json has an invalid name: ${name}`)
  }
  if (!found.some(({ name }) => name === theme.name)) {
    found.push({ ...theme, dir })
    for (const name of theme.needs ?? []) readThemes(join(dirname(dir), name), found)
  }
  return found
}

/** An extension is packages, plus files in install/api/ the site then owns: settings, and classes the bundle needs, such as a product page. The extensions it needs are added first. */
function checkExtension(extension, dir) {
  if (!/^[a-z][a-z0-9-]*$/.test(extension.name ?? '')) throw new Error(`${dir}/extension.json has an invalid name: ${extension.name}`)
  if (!Object.keys(extension.composer ?? {}).length && !Object.keys(extension.packages ?? {}).length) throw new Error(`${dir}/extension.json lists no Composer or npm package`)
  for (const name of extension.nuxtModules ?? []) {
    if (!(name in (extension.packages ?? {}))) throw new Error(`${dir}/extension.json: the Nuxt module ${name} isn't one of its npm packages`)
  }
  const missing = (extension.needs ?? []).filter(name => !existsSync(at(lockOf({ name, extension: true }))))
  if (missing.length) throw new Error(`${extension.name} needs ${missing.join(', ')}. Add ${missing.length > 1 ? 'them' : 'it'} first: cwa add ${missing[0]}`)
  return true
}

/** Writes the Nuxt modules every extension's lock lists, or deletes the file when there are none. */
function writeExtensionModules() {
  const modules = extensionLocks().flatMap(file => JSON.parse(readFileSync(at(file), 'utf8')).nuxtModules ?? [])
  if (modules.length) write(EXTENSIONS_JSON, `${JSON.stringify(modules)}\n`)
  else remove(EXTENSIONS_JSON)
}

function isOlder(version, than) {
  const [have, need] = [version, than].map(text => (text.match(/\d+/g) ?? []).map(Number))
  const differs = need.findIndex((part, i) => part !== (have[i] ?? Infinity))
  return differs !== -1 && (have[differs] ?? Infinity) < need[differs]
}

function checkModule(themes) {
  const installed = JSON.parse(readFileSync(at('app/package.json'), 'utf8')).dependencies?.['@cwa/nuxt'] ?? ''
  const lock = existsSync(at('api/composer.lock')) ? JSON.parse(readFileSync(at('api/composer.lock'), 'utf8')) : { packages: [] }
  const bundle = lock.packages.find(({ name }) => name === 'components-web-app/api-components-bundle')?.version ?? ''
  for (const { name, module, bundle: needed, extension } of themes) {
    const what = extension ? `The ${name} extension` : `The ${name} theme`
    if (module && !installed.includes('edge') && isOlder(installed, module)) throw new Error(`${what} needs @cwa/nuxt ${module} or later. This project has ${installed}.`)
    if (needed && bundle && !bundle.startsWith('dev-') && isOlder(bundle, needed)) throw new Error(`${what} needs api-components-bundle ${needed} or later. This project has ${bundle}.`)
  }
  const extensions = themes[0].extension ? [] : themes.flatMap(theme => theme.extensions ?? [])
  const missing = [...new Set(extensions)].filter(name => !existsSync(at(lockOf({ name, extension: true }))))
  if (missing.length) throw new Error(`The ${themes[0].name} theme needs the ${missing.join(', ')} extension. Add it first: cwa add ${missing[0]}`)
}

/** Whether app/node_modules has a package, as @nuxt/ui's TipTap is: a second copy of ProseMirror or Yjs breaks the editor. */
function isInstalled(name, range) {
  const file = at(`app/node_modules/${name}/package.json`)
  if (!existsSync(file)) return false
  const { version } = JSON.parse(readFileSync(file, 'utf8'))
  return version.split('.')[0] === range.match(/\d+/)?.[0] && !isOlder(version, range)
}

/** The npm packages the themes need and the project doesn't list, or in the template repository doesn't have installed. */
function neededPackages(themes, hidden) {
  if (hidden && !existsSync(at('app/node_modules/nuxt/package.json'))) throw new Error('app/node_modules is empty. Start the stack first with "sh bin/up".')
  const { dependencies, devDependencies } = JSON.parse(readFileSync(at(PACKAGE_JSON), 'utf8'))
  const needed = Object.assign({}, ...themes.map(theme => theme.packages ?? {}).reverse())
  return Object.fromEntries(Object.entries(needed).filter(([name]) => !dependencies?.[name] && !devDependencies?.[name] && !(hidden && isInstalled(name, needed[name]))))
}

/** The Composer packages the themes need and the project doesn't list. */
function neededComposer(themes) {
  const json = JSON.parse(readFileSync(at(COMPOSER_JSON), 'utf8'))
  const needed = Object.assign({}, ...themes.map(theme => theme.composer ?? {}).reverse())
  for (const [name, constraint] of Object.entries(needed)) {
    if (!/^[a-z0-9][a-z0-9_.-]*\/[a-z0-9][a-z0-9_.-]*$/.test(name) || typeof constraint !== 'string' || !/^[\w.*^~<>=!|@, -]+$/.test(constraint)) throw new Error(`theme.json has an invalid Composer package: ${name} ${constraint}`)
    if (json['require-dev']?.[name]) throw new Error(`The theme needs ${name} in production, but ${COMPOSER_JSON} has it in require-dev. Move it to require first.`)
  }
  return Object.fromEntries(Object.entries(needed).filter(([name]) => !json.require?.[name]))
}

function plan(themes, withPages) {
  if (themes[0].extension) {
    const { name, dir } = themes[0]
    return filesIn(join(dir, 'install', 'api')).map((file) => {
      if (!API_FILES.test(file) || file.startsWith('tests/')) throw new Error(`${name}: an extension can't add api/${file}`)
      return { path: `api/${file}`, from: join(dir, 'install', 'api', file) }
    })
  }
  return themes.flatMap(({ name, dir }) => [
    ...filesIn(join(dir, 'app')).map(file => ({ path: `app/themes/${name}/${file}`, from: join(dir, 'app', file) })),
    ...filesIn(join(dir, 'api')).map((file) => {
      if (!API_FILES.test(file)) throw new Error(`${name}: a theme can't add api/${file}`)
      return { path: `api/${file}`, from: join(dir, 'api', file) }
    }),
  ]).filter(({ path }) => withPages || !path.startsWith('api/src/DataFixtures/'))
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

async function add(target, opts) {
  const themes = readThemes(findTheme(target, opts.ref))
  const [theme] = themes
  const lockFile = lockOf(theme)
  if (existsSync(at(lockFile))) throw new Error(theme.extension ? `This project already has the ${theme.name} extension.` : `This project already has the ${JSON.parse(readFileSync(at(LOCK), 'utf8')).theme} theme. Remove it first.`)
  checkModule(themes)
  const withPages = !theme.extension && opts.pages && existsSync(at('api/src/DataFixtures/AppScaffold.php'))
  const files = plan(themes, withPages)
  const existing = [...files.map(({ path }) => path), ...theme.extension ? [] : [THEMES_JSON]].filter(path => existsSync(at(path)))
  if (existing.length) throw new Error(`These files already exist, and a theme never replaces one:\n${list(existing)}`)
  if (opts.database) checkDatabase(opts['reset-database'])
  // Tables left by an earlier "cwa remove" differ now, and match again once the theme's classes are back.
  const differed = opts.database && !opts['reset-database'] && !/Nothing to update/.test(symfony('Couldn\'t check the database.', 'doctrine:schema:update', '--dump-sql'))
  const hidden = isTemplateRepository()
  const packages = neededPackages(themes, hidden)
  const names = Object.keys(packages)
  const bundles = neededComposer(themes)
  const bundleNames = Object.keys(bundles)
  if (theme.extension && hidden) throw new Error(`An extension changes files the template repository tracks. Make a project to use it in: node packages/create-cwa/bin/create-cwa.js my-site --template-dir .`)
  if (bundleNames.length && hidden) {
    throw new Error(`${theme.name} installs Composer packages (${bundleNames.join(', ')}), which would change files the template repository tracks. Make a project to use it in: node packages/create-cwa/bin/create-cwa.js my-site --template-dir .`)
  }
  if (bundleNames.length && !opts.database && !php('true').ok) throw new Error('The stack isn\'t running, and the theme\'s Composer packages need it. Start it with "sh bin/up".')
  console.log(`${theme.name}: ${theme.description}\nFrom ${theme.dir}\n${files.length} files, in ${theme.extension ? '' : 'app/themes/ and '}api/${hidden ? ', hidden from git in this clone' : ''}.`)
  if (names.length) console.log(`npm packages, in ${hidden ? 'app/themes/node_modules' : PACKAGE_JSON}: ${names.join(', ')}`)
  if (bundleNames.length) console.log(`Composer packages, in ${COMPOSER_JSON}: ${bundleNames.map(name => `${name} ${bundles[name]}`).join(', ')}`)
  if (opts['reset-database']) console.log('Everything in the local database will be deleted.')
  if (!await confirmed(`Add ${theme.name}?`, opts.yes)) return console.log('Nothing was changed.')

  const lock = { version: 1, theme: theme.name, files: {}, ...theme.extension ? { extension: true, needs: theme.needs ?? [], nuxtModules: theme.nuxtModules ?? [] } : { extensions: [...new Set(themes.flatMap(t => t.extensions ?? []))] } }
  const contents = files.map(({ path, from }) => ({ path, contents: readFileSync(from) }))
  if (!theme.extension) contents.push({ path: THEMES_JSON, contents: `${JSON.stringify(themes.map(({ name }) => name))}\n` })
  if (names.length && hidden) {
    contents.push({ path: 'app/themes/package.json', contents: `${JSON.stringify({ private: true, dependencies: packages }, null, 2)}\n` })
    contents.push({ path: 'app/themes/pnpm-workspace.yaml', contents: THEME_WORKSPACE })
  }
  else if (names.length) lock.packages = names
  if (bundleNames.length) lock.composer = bundleNames
  for (const file of contents) lock.files[file.path] = sha(file.contents)
  const save = () => {
    if (hidden) hideFromGit([lockFile, 'app/themes/', ...[...Object.keys(lock.files), lock.migration].filter(path => path?.startsWith('api/'))])
    write(lockFile, `${JSON.stringify(lock, null, 2)}\n`)
    if (theme.extension) writeExtensionModules()
  }
  if (hidden) console.log(run('sh', ['bin/template/check-plain.sh', '--install-hook']).out)
  const before = snapshot(Object.keys(lock.files), lockFile)
  try {
    // The lock first, so "cwa remove" can clear an add that stopped half way.
    save()
    for (const file of contents) write(file.path, file.contents)
    if (bundleNames.length) {
      console.log('Adding the Composer packages...')
      composer('The theme\'s Composer packages couldn\'t be installed.', before, 'require', ...bundleNames.map(name => `${name}:${bundles[name]}`))
    }
    if (names.length) {
      console.log('Adding the npm packages...')
      if (hidden) inApp('The theme\'s npm packages couldn\'t be installed.', 'cd themes && pnpm install --ignore-scripts')
      else changePackages(dependencies => ({ ...dependencies, ...packages }))
    }

    if (opts.database) {
      if (opts['reset-database']) emptyDatabase()
      if (!/Nothing to update/.test(symfony('Symfony couldn\'t load the theme.', 'doctrine:schema:update', '--dump-sql'))) {
        if (differed) throw new Error(DIFFERS)
        const migrations = readdirSync(at('api/migrations'))
        symfony('The migration couldn\'t be created.', 'doctrine:migrations:diff')
        const created = readdirSync(at('api/migrations')).find(file => !migrations.includes(file))
        if (!created) throw new Error('The new migration isn\'t in api/migrations.')
        lock.migration = `api/migrations/${created}`
        if (process.getuid) php('chown', `${process.getuid()}:${process.getgid()}`, lock.migration.replace('api/', ''))
        write(lock.migration, withoutDown(readFileSync(at(lock.migration), 'utf8')))
        save()
        symfony('The migration failed.', 'app:database:migrate')
        console.log(`Created and ran ${lock.migration}.`)
      }
    }
  }
  catch (error) {
    console.log('That failed, so the project is being put back as it was...')
    if (existsSync(at('app/themes/node_modules'))) run('docker', ['compose', 'run', '--rm', '--no-deps', '-T', 'app', 'rm', '-rf', 'themes/node_modules'])
    restore(before, bundleNames.length)
    if (hidden) hideFromGit([])
    throw error
  }

  if (opts.database) {
    if (withPages) {
      loadFixtures()
      console.log(opts['reset-database'] ? 'Loaded the example pages.' : 'Loaded the example pages that were missing. Pages you already had, Home included, are unchanged.')
    }
    restartApp()
  }
  else if (names.length && !hidden) console.log(`Then update the app's packages: ${INSTALL} && docker compose restart app`)
  console.log(`${theme.name} added.${hidden ? ' Git ignores its files here.' : ` Commit its files with ${lockFile}${theme.extension && lock.nuxtModules.length ? `, ${EXTENSIONS_JSON}` : ''}${names.length ? `, ${PACKAGE_JSON}, app/pnpm-lock.yaml` : ''}${bundleNames.length ? `, ${COMPOSER_JSON}, api/composer.lock, api/symfony.lock, api/config` : ''}.`}`)
}

async function removeTheme(name, opts) {
  const extension = /^[a-z][a-z0-9-]*$/.test(name) && existsSync(at(lockOf({ name, extension: true })))
  const lockFile = lockOf({ name, extension })
  const lock = existsSync(at(lockFile)) ? JSON.parse(readFileSync(at(lockFile), 'utf8')) : undefined
  if (lock?.theme !== name) throw new Error(lock ? `This project has the ${lock.theme} theme, not ${name}.` : `This project has no theme or extension called ${name}.`)
  const needing = [...extensionLocks().filter(file => file !== lockFile).map(file => JSON.parse(readFileSync(at(file), 'utf8'))), ...existsSync(at(LOCK)) && extension ? [JSON.parse(readFileSync(at(LOCK), 'utf8'))] : []]
    .filter(other => [...other.needs ?? [], ...other.extensions ?? []].includes(name)).map(other => other.theme)
  if (needing.length) throw new Error(`${needing.join(' and ')} ${needing.length > 1 ? 'need' : 'needs'} ${name}. Remove ${needing.length > 1 ? 'them' : 'it'} first.`)
  const paths = Object.keys(lock.files)
  const outside = [...paths, lock.migration ?? 'api/migrations/x'].filter(path => !/^(?:app\/themes|api)\//.test(path) || path.split('/').includes('..'))
  if (outside.length) throw new Error(`${lockFile} lists files a theme can't have:\n${list(outside)}`)
  const changed = paths.filter(path => existsSync(at(path)) && sha(readFileSync(at(path))) !== lock.files[path])
  const added = extension ? [] : filesIn(at('app/themes')).map(file => `app/themes/${file}`).filter(path => !(path in lock.files))
  if ((changed.length || added.length) && !opts.force) {
    throw new Error(`Nothing was removed, because you changed or added these files. Copy what you want to keep, then pass --force:\n${list([...changed, ...added])}`)
  }
  const hidden = isTemplateRepository()
  if (opts.database) checkDatabase(opts['reset-database'])
  const required = JSON.parse(readFileSync(at(COMPOSER_JSON), 'utf8')).require
  const bundles = (lock.composer ?? []).filter(name => name in required)
  if (bundles.length && !opts.database && !php('true').ok) throw new Error('The stack isn\'t running, and removing the theme\'s Composer packages needs it. Start it with "sh bin/up".')
  if (bundles.length) console.log(`Composer packages to remove: ${bundles.join(', ')}`)
  if (opts['reset-database']) console.log('Everything in the local database will be deleted.')
  else if (extension) console.log(`The tables ${name} added, and everything in them, stay in the database.`)
  else console.log('The theme\'s tables and content stay in the database, and the API fails on content whose class is gone.\nTo keep the rest of the site working, delete the theme\'s content in the admin first.')
  if (!await confirmed(`Remove ${name} (${paths.length + added.length} files)?`, opts.yes)) return console.log('Nothing was changed.')

  const dependencies = JSON.parse(readFileSync(at(PACKAGE_JSON), 'utf8')).dependencies ?? {}
  const packages = (lock.packages ?? []).filter(name => name in dependencies)
  const before = snapshot(paths, lockFile)
  try {
    if (packages.length) {
      console.log(`Removing the npm packages the ${extension ? 'extension' : 'theme'} added: ${packages.join(', ')}`)
      changePackages(all => Object.fromEntries(Object.entries(all).filter(([name]) => !packages.includes(name))))
    }
    if (existsSync(at('app/themes/node_modules'))) inApp('app/themes/node_modules couldn\'t be deleted.', 'rm -rf themes/node_modules')
    // Before the bundles go, as Symfony can't load settings or classes for one that's missing.
    for (const path of [...paths, ...added]) remove(path)
    if (bundles.length) {
      console.log(`Removing the Composer packages the ${extension ? 'extension' : 'theme'} added...`)
      composer('The theme\'s Composer packages couldn\'t be removed. Your own code may use them.', before, 'remove', ...bundles)
    }
    // A project may have deployed the migration, so it stays there.
    if (hidden && lock.migration) remove(lock.migration)
    remove(lockFile)
    if (extension) writeExtensionModules()
  }
  catch (error) {
    console.log('That failed, so the project is being put back as it was...')
    restore(before, bundles.length)
    throw error
  }
  if (hidden) hideFromGit([])
  if (opts.database) {
    if (opts['reset-database']) {
      emptyDatabase()
      loadFixtures()
      console.log('The database is back to the starter home page.')
    }
    restartApp()
  }
  else if (packages.length) console.log(`Then update the app's packages: ${INSTALL} && docker compose restart app`)
  if (!opts['reset-database'] && !extension) console.warn('The database still has the theme\'s tables and any content you left in them. Adding the theme again brings that content back.')
  if (!hidden && lock.migration) console.log(`${lock.migration} was kept, because you may have deployed it. "doctrine:migrations:diff" now writes one that drops its tables and everything in them: don't deploy that unless you want it.`)
  console.log(`${name} removed.`)
}

async function main() {
  const { values: opts, positionals: [command, target, ...rest] } = parseArgs({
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
  if (!['add', 'remove'].includes(command) || !target || rest.length) throw new Error(USAGE)
  if (!existsSync(at('api/composer.json')) || !existsSync(at('app/nuxt.config.ts'))) throw new Error('Run this in the root of a CWA project (the folder with api/ and app/).')
  if (opts['reset-database'] && !opts.database) throw new Error('Use --reset-database or --no-database, not both.')
  await (command === 'add' ? add(target, opts) : removeTheme(target, opts))
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error)
  process.exit(1)
})
