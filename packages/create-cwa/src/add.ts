import { cancel, confirm, intro, isCancel, log, note, outro, text } from '@clack/prompts'
import { downloadTemplate } from 'giget'
import { parseModule } from 'magicast'
import fg from 'fast-glob'
import { createHash } from 'node:crypto'
import { spawnSync } from 'node:child_process'
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { parseArgs } from 'node:util'

const REPO = 'components-web-app/components-web-app'
const VERSION: string = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')).version
const LOCK = 'cwa.lock.json'
const NUXT_CONFIG = 'app/nuxt.config.ts'

const USAGE = `Usage: cwa add <kit> [options]

<kit> is an official kit's name (blog), github:owner/repo[/folder][#ref], or a local path (./my-kit).

Options:
  --prefix <Name>  rename the kit's prefix, e.g. --prefix News turns BlogArticleData into NewsArticleData
  --ref <ref>      the tag or branch official kits come from (default v${VERSION})
  --content        load the kit's example pages too (--no-content: leave them out)
  --no-migrate     copy the files only
  -y, --yes        answer yes to every question; example pages still need --content
  -h, --help       show this help`

// A kit's cwa.json. `add` is for shared files only, and only ever adds: everything else is a file of the kit's own.
export interface Kit {
  name: string
  description: string
  prefix?: string
  names: string[]
  provides?: string[]
  requires?: { kits?: string[], components?: string[] }
  content?: string[]
  add?: { nuxt?: Record<string, unknown>, npm?: Record<string, string>, composer?: Record<string, string> }
}

interface Source { dir: string, from: string, commit?: string, official: boolean }
interface Locked { source: string, commit?: string, prefix?: { from: string, to: string }, names: string[], files: Record<string, string>, nuxt?: string[] }
interface Lock { version: 1, kits: Record<string, Locked> }
interface PlannedFile { path: string, contents: Buffer }

const TEXT = /\.(?:php|ya?ml|json|vue|ts|js|mjs|css|md|twig|svg)$/
const snake = (name: string) => name.replace(/(?!^)([A-Z])/g, '_$1').toLowerCase()
const camel = (name: string) => name.charAt(0).toLowerCase() + name.slice(1)
const sha = (contents: Buffer) => createHash('sha256').update(contents).digest('hex')

export function renamer(names: string[], from: string, to: string): (value: string) => string {
  const pairs = [...names].sort((a, b) => b.length - a.length).flatMap((name) => {
    const next = to + name.slice(from.length)
    return [[name, next], [camel(name), camel(next)], [snake(name), snake(next)], [snake(name).replaceAll('_', '-'), snake(next).replaceAll('_', '-')]]
  })
  return value => pairs.reduce((out, [before, after]) => out.replaceAll(before, after), value)
}

export function readKit(dir: string): Kit {
  const kit: Kit = JSON.parse(readFileSync(join(dir, 'cwa.json'), 'utf8'))
  if (!/^[a-z][a-z0-9-]*$/.test(kit.name ?? '')) throw new Error(`Invalid kit name in ${dir}/cwa.json`)
  if (!Array.isArray(kit.names)) throw new Error(`${kit.name}: cwa.json has no "names" list`)
  if (kit.names.length && !/^[A-Z][A-Za-z0-9]+$/.test(kit.prefix ?? '')) throw new Error(`${kit.name}: a kit that defines names needs a prefix`)
  const bad = kit.names.filter(name => !/^[A-Za-z0-9]+$/.test(name) || !name.startsWith(kit.prefix!) || name === kit.prefix)
  if (bad.length) throw new Error(`${kit.name}: ${bad.join(', ')} must start with the prefix ${kit.prefix}`)
  return kit
}

export function planFiles(dir: string, kit: Kit, withContent: boolean, rename: (value: string) => string): PlannedFile[] {
  const files = fg.sync(['api/**', 'app/**'], { cwd: dir, dot: true, followSymbolicLinks: false, onlyFiles: false, markDirectories: false })
  return files.sort().flatMap((file) => {
    const stat = lstatSync(join(dir, file))
    if (stat.isSymbolicLink()) throw new Error(`${kit.name}: ${file} is a symbolic link, which kits can't contain`)
    if (!stat.isFile() || (!withContent && kit.content?.includes(file))) return []
    const path = rename(file)
    // PHP classes, templates and front-end files may be added; migrations are generated, and nothing else is a kit's to change.
    if (!/^(?:api\/(?:src|templates|config\/serializer|tests)|app\/(?:app|public))\//.test(path)) {
      throw new Error(`${kit.name}: a kit can't add ${file}`)
    }
    const contents = readFileSync(join(dir, file))
    return [{ path, contents: TEXT.test(file) ? Buffer.from(rename(contents.toString('utf8'))) : contents }]
  })
}

/** Sets each dotted key that isn't there yet. A key that exists is left alone and returned in `kept`. */
export function addNuxtConfig(code: string, values: Record<string, unknown>): { code: string, added: string[], kept: string[] } {
  const mod = parseModule(code)
  const root = mod.exports.default
  const config = root.$type === 'function-call' ? root.$args[0] : root
  const added: string[] = []
  const kept: string[] = []
  for (const [key, value] of Object.entries(values)) {
    const parts = key.split('.')
    const last = parts.pop()!
    let target = config
    for (const part of parts) {
      target[part] ??= {}
      target = target[part]
    }
    if (target[last] !== undefined) {
      kept.push(key)
      continue
    }
    target[last] = value
    added.push(key)
  }
  return { code: added.length ? `${mod.generate().code.trimEnd()}\n` : code, added, kept }
}

async function fetchSource(kit: string, ref: string): Promise<Source> {
  if (/^[./~]/.test(kit)) {
    const dir = resolve(kit)
    return { dir, from: kit, official: false }
  }
  const spec = /^[a-z][a-z0-9-]*$/.test(kit) ? `github:${REPO}/packages/kits/${kit}#${ref}` : kit
  const match = /^github:([\w.-]+)\/([\w.-]+)(\/[\w./-]+)?(?:#([\w./-]+))?$/.exec(spec)
  if (!match || match[3]?.split('/').includes('..')) throw new Error(`Unknown kit "${kit}"\n\n${USAGE}`)
  const [, owner, repo, folder = '', branch = 'HEAD'] = match
  // Downloading by commit means what's shown, copied and locked is the same code.
  const res = await fetch(`https://api.github.com/repos/${owner}/${repo}/commits/${encodeURIComponent(branch)}`, { headers: { accept: 'application/vnd.github.sha' } })
  if (!res.ok) throw new Error(`Couldn't find ${spec} (GitHub answered ${res.status})`)
  const commit = (await res.text()).trim()
  const dir = mkdtempSync(join(tmpdir(), 'cwa-kit-'))
  await downloadTemplate(`github:${owner}/${repo}${folder}#${commit}`, { dir, force: true })
  return { dir, from: `github:${owner}/${repo}${folder}`, commit, official: owner === 'components-web-app' }
}

function console_(root: string, args: string[]): { ok: boolean, out: string } {
  const res = spawnSync('docker', ['compose', 'exec', '-T', 'php', 'bin/console', '--no-interaction', '--no-ansi', ...args], { cwd: root, encoding: 'utf8' })
  return { ok: res.status === 0, out: `${res.stdout ?? ''}${res.stderr ?? ''}`.trim() }
}

function mustRun(root: string, args: string[], failure: string): string {
  const { ok, out } = console_(root, args)
  if (!ok) throw new Error(`${failure}\n\n${out}`)
  return out
}

function usedNames(root: string, lock: Lock, entities: string): Map<string, string> {
  const used = new Map<string, string>()
  for (const file of fg.sync(['api/src/**/*.php', 'app/app/{components,cwa}/**/*.vue'], { cwd: root })) {
    used.set(file.split('/').pop()!.replace(/\.\w+$/, '').toLowerCase(), file)
  }
  // Entities from installed extensions, which have no file in the project.
  for (const [name] of entities.matchAll(/[A-Z]\w*(?:\\\w+)+/g)) {
    const short = name.split('\\').pop()!.toLowerCase()
    used.has(short) || used.set(short, name)
  }
  for (const [kit, { names }] of Object.entries(lock.kits)) names.forEach(name => used.set(name.toLowerCase(), `the ${kit} kit`))
  return used
}

async function ask(message: string, yes: boolean, initialValue = true): Promise<boolean> {
  if (yes) return true
  if (!process.stdin.isTTY) throw new Error(`${message} Run it in a terminal, or pass --yes.`)
  const answer = await confirm({ message, initialValue })
  if (isCancel(answer)) {
    cancel('Stopped.')
    process.exit(1)
  }
  return answer
}

/** Migrations here only go up, so the generated down() goes. */
export const withoutDown = (php: string) => php.replace(/\n\s*public function down\(Schema \$schema\): void\n {4}\{[\s\S]*?\n {4}\}\n/, '\n').replace(/\n+\}\n*$/, '\n}\n')

export async function run(argv = process.argv.slice(2)): Promise<void> {
  const { values: opts, positionals } = parseArgs({
    args: argv,
    allowPositionals: true,
    allowNegative: true,
    options: {
      prefix: { type: 'string' },
      ref: { type: 'string', default: `v${VERSION}` },
      content: { type: 'boolean' },
      migrate: { type: 'boolean', default: true },
      yes: { type: 'boolean', short: 'y', default: false },
      help: { type: 'boolean', short: 'h', default: false },
    },
  })
  if (opts.help || positionals[0] !== 'add' || positionals.length !== 2) {
    console.log(USAGE)
    process.exitCode = opts.help ? 0 : 1
    return
  }
  const root = process.cwd()
  if (!existsSync(join(root, 'api/composer.json')) || !existsSync(join(root, NUXT_CONFIG))) {
    throw new Error('Run this in the root of a CWA project (the folder with api/ and app/).')
  }
  intro(`cwa add ${positionals[1]}`)

  const lock: Lock = existsSync(join(root, LOCK)) ? JSON.parse(readFileSync(join(root, LOCK), 'utf8')) : { version: 1, kits: {} }
  const provided = (component: string) => existsSync(join(root, 'app/app/cwa/components', component))

  // The kit asked for, after any kit it needs that the project doesn't have.
  const queue: { source: Source, kit: Kit }[] = []
  const collect = async (name: string, wanted: boolean, parent?: Source) => {
    const local = parent && !parent.commit
    const source = await fetchSource(local ? join(dirname(parent.dir), name) : name, opts.ref!)
    const kit = readKit(source.dir)
    if (queue.some(entry => entry.kit.name === kit.name)) return
    if (!wanted && (lock.kits[kit.name] || (kit.provides?.length && kit.provides.every(provided)))) return
    for (const needed of kit.requires?.kits ?? []) {
      if (!/^[a-z][a-z0-9-]*$/.test(needed)) throw new Error(`${kit.name}: "${needed}" isn't an official kit's name`)
      await collect(needed, false, source)
    }
    queue.push({ source, kit })
  }
  await collect(positionals[1], true)
  const main = queue[queue.length - 1].kit
  if (lock.kits[main.name]) throw new Error(`The ${main.name} kit is already in this project. Its files are yours to edit.`)
  const provides = new Set(queue.flatMap(({ kit }) => [...kit.provides ?? [], ...kit.names]))
  const missing = queue.flatMap(({ kit }) => kit.requires?.components ?? []).filter(name => !provides.has(name) && !provided(name))
  if (missing.length) throw new Error(`The ${main.name} kit needs components this project doesn't have: ${missing.join(', ')}`)

  if (opts.migrate) {
    const status = console_(root, ['doctrine:schema:update', '--dump-sql'])
    if (!status.ok) throw new Error(`Couldn't check the database. Start the project with "sh bin/up", or pass --no-migrate.\n\n${status.out}`)
    if (!/Nothing to update/.test(status.out)) {
      throw new Error(`The database doesn't match your code yet, so the kit's migration would include your own changes. Create and run a migration for them first.\n\n${status.out}`)
    }
  }
  const used = usedNames(root, lock, opts.migrate ? console_(root, ['doctrine:mapping:info']).out : '')

  let prefix = opts.prefix ?? main.prefix
  const taken = (to?: string) => main.names.map(name => main.prefix && to ? to + name.slice(main.prefix.length) : name).filter(name => used.has(name.toLowerCase()))
  const invalid = (to?: string) => {
    if (!/^[A-Z][A-Za-z0-9]+$/.test(to ?? '')) return 'A prefix starts with a capital letter and has only letters and numbers.'
    if (/^cwa/i.test(to!)) return 'Cwa is reserved for CWA itself.'
    const clash = taken(to)
    return clash.length ? `Already used: ${clash.map(name => `${name} (${used.get(name.toLowerCase())})`).join(', ')}` : undefined
  }
  if (opts.prefix && !main.prefix) throw new Error(`The ${main.name} kit has no prefix to change.`)
  const problem = main.prefix && invalid(prefix)
  if (problem) {
    if (opts.prefix || opts.yes || !process.stdin.isTTY) throw new Error(`${problem}\nChoose another with --prefix.`)
    log.warn(problem)
    const answer = await text({ message: 'Choose another prefix', validate: value => invalid(value) })
    if (isCancel(answer)) return cancel('Stopped.')
    prefix = answer
  }
  const rename = main.prefix && prefix !== main.prefix ? renamer(main.names, main.prefix, prefix!) : (value: string) => value

  const hasScaffold = existsSync(join(root, 'api/src/DataFixtures/Parts/ScaffoldPartInterface.php'))
  const planned = queue.map(({ source, kit }) => {
    const own = kit === main ? rename : (value: string) => value
    const add: Kit['add'] = JSON.parse(own(JSON.stringify(kit.add ?? {})))
    if (add?.npm || add?.composer) throw new Error(`${kit.name}: adding packages isn't built yet`)
    return { source, kit, add, files: planFiles(source.dir, kit, hasScaffold && opts.content !== false, own), names: kit.names.map(own) }
  })
  const files = planned.flatMap(entry => entry.files)
  const exists = files.filter(file => existsSync(join(root, file.path)))
  if (exists.length) throw new Error(`These files already exist, and a kit never replaces a file:\n${exists.map(file => `  ${file.path}`).join('\n')}`)

  for (const { source, kit, files, add } of planned) {
    note([
      kit.description,
      `From ${source.from}${source.commit ? ` at ${source.commit.slice(0, 7)}` : ''} (${source.official ? 'official' : source.commit ? 'community' : 'local'})`,
      `Read it first: ${source.dir}`,
      '',
      ...files.map(file => `+ ${file.path}`),
      ...Object.keys(add?.nuxt ?? {}).map(key => `~ ${NUXT_CONFIG}: ${key}`),
    ].join('\n'), kit.name)
  }
  if (planned.some(({ source }) => !source.official)) log.warn('Not an official kit. Its code runs on your site, so read it before you add it.')
  if (!await ask(`Add ${files.length} files?`, opts.yes!)) return cancel('Nothing was changed.')

  // Worked out before anything is written, so a config the CLI can't read changes nothing.
  let config = readFileSync(join(root, NUXT_CONFIG), 'utf8')
  for (const entry of planned) {
    const result = addNuxtConfig(config, entry.add?.nuxt ?? {})
    config = result.code
    result.kept.forEach(key => log.warn(`${NUXT_CONFIG} already sets ${key}, so it was left alone.`))
    lock.kits[entry.kit.name] = {
      source: entry.source.from,
      ...(entry.source.commit ? { commit: entry.source.commit } : {}),
      ...(entry.kit === main && prefix !== main.prefix ? { prefix: { from: main.prefix!, to: prefix! } } : {}),
      names: entry.names,
      files: Object.fromEntries(entry.files.map(file => [file.path, sha(file.contents)])),
      ...(result.added.length ? { nuxt: result.added } : {}),
    }
  }
  for (const file of files) {
    mkdirSync(dirname(join(root, file.path)), { recursive: true })
    writeFileSync(join(root, file.path), file.contents, { flag: 'wx' })
  }
  if (config !== readFileSync(join(root, NUXT_CONFIG), 'utf8')) writeFileSync(join(root, NUXT_CONFIG), config)
  writeFileSync(join(root, LOCK), `${JSON.stringify(lock, null, 2)}\n`)
  log.success(`Added ${files.length} files.`)

  const later = 'docker compose exec php bin/console doctrine:migrations:diff\ndocker compose exec php bin/console app:database:migrate'
  if (!opts.migrate) return outro(`Create and run the migration when you're ready:\n${later}`)
  if (!/Nothing to update/.test(mustRun(root, ['doctrine:schema:update', '--dump-sql'], 'The files were added, but Symfony failed to load them.'))) {
    const before = new Set(fg.sync('api/migrations/*.php', { cwd: root }))
    mustRun(root, ['doctrine:migrations:diff'], 'The files were added, but the migration couldn\'t be created.')
    const migration = fg.sync('api/migrations/*.php', { cwd: root }).find(file => !before.has(file))
    if (!migration) throw new Error('The migration was created, but it isn\'t in api/migrations.')
    const php = withoutDown(readFileSync(join(root, migration), 'utf8'))
    writeFileSync(join(root, migration), php)
    const sql = [...php.matchAll(/addSql\((['"])([\s\S]*?)\1\);/g)].map(match => match[2])
    note(sql.join('\n\n'), migration)
    if (sql.some(line => /\b(?:DROP|TRUNCATE)\b|^\s*DELETE\b/i.test(line))) log.warn('This migration removes something. Check it before you run it.')
    if (!await ask('Run this migration?', opts.yes!)) return outro('The migration is saved. Run it with:\ndocker compose exec php bin/console app:database:migrate')
    mustRun(root, ['app:database:migrate'], 'The migration failed.')
    log.success('Database updated.')
  }

  if (main.content?.length && hasScaffold && opts.content !== false) {
    const load = opts.content || (!opts.yes && await ask('Load the example pages? This also resets the admin password to ADMIN_PASSWORD.', false, false))
    if (load) {
      mustRun(root, ['doctrine:fixtures:load', '--append'], 'The example pages couldn\'t be loaded.')
      log.success('Example pages loaded.')
    }
  }
  outro(`${main.name} added. The files are yours to edit; commit them with ${LOCK}.`)
}
