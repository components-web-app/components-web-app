// The themes and components a new project can start with, read from the themes repository.
import { downloadTemplate } from 'giget'
import { existsSync, readFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'

export const THEMES_REPO = 'components-web-app/themes'

export interface CatalogueItem {
  name: string
  label: string
  description: string
  // Themes: the themes it's layered on. Components: the components it needs.
  needs: string[]
  // Themes only: the components it lists.
  components: string[]
}

export interface Catalogue {
  themes: CatalogueItem[]
  components: CatalogueItem[]
}

// "cheese-shop" reads as "Cheese shop".
const labelOf = (name: string): string => name.charAt(0).toUpperCase() + name.slice(1).replace(/-/g, ' ')

function read(dir: string, file: string): CatalogueItem | undefined {
  const path = join(dir, file)
  if (!existsSync(path)) return undefined
  const json = JSON.parse(readFileSync(path, 'utf8')) as Record<string, unknown>
  const list = (value: unknown): string[] => (Array.isArray(value) ? value.filter((v): v is string => typeof v === 'string') : [])
  const name = typeof json.name === 'string' ? json.name : ''
  if (!/^[a-z][a-z0-9-]*$/.test(name)) return undefined
  return {
    name,
    label: typeof json.title === 'string' ? json.title : labelOf(name),
    description: typeof json.description === 'string' ? json.description : '',
    needs: list(json.needs),
    components: list(json.components),
  }
}

/** Downloads the themes repository at a ref and lists its themes (essentials first) and components. */
export async function loadCatalogue(ref: string, dir: string): Promise<Catalogue> {
  await downloadTemplate(`github:${THEMES_REPO}#${ref}`, { dir, force: true })
  const folders = (path: string): string[] =>
    existsSync(path) ? readdirSync(path, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name).sort() : []
  const themes = folders(dir)
    .map((name) => read(join(dir, name), 'theme.json'))
    .filter((item): item is CatalogueItem => item !== undefined)
    .sort((a, b) => (a.name === 'essentials' ? -1 : b.name === 'essentials' ? 1 : 0))
  const components = folders(join(dir, 'components'))
    .map((name) => read(join(dir, 'components', name), 'component.json'))
    .filter((item): item is CatalogueItem => item !== undefined)
  return { themes, components }
}

/** The components these need, their needs included, in the order cwa adds them. */
export function withNeeds(catalogue: Catalogue, names: string[], found: string[] = []): string[] {
  for (const name of names) {
    if (found.includes(name)) continue
    const component = catalogue.components.find((c) => c.name === name)
    withNeeds(catalogue, component?.needs ?? [], found)
    if (!found.includes(name)) found.push(name)
  }
  return found
}

/** The components a theme brings: those its layers list, and what those need. */
export function themeComponents(catalogue: Catalogue, theme: string): string[] {
  const layers: CatalogueItem[] = []
  const walk = (name: string): void => {
    const item = catalogue.themes.find((t) => t.name === name)
    if (!item || layers.includes(item)) return
    layers.push(item)
    item.needs.forEach(walk)
  }
  walk(theme)
  return withNeeds(catalogue, layers.flatMap((layer) => layer.components))
}
