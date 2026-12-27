import { existsSync, readFileSync } from 'node:fs'
import { readdir, readFile, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import { promisify } from 'node:util'
import { brotliCompress, constants as zlib, gzip } from 'node:zlib'

// The layers `cwa add <theme>` put in themes/, highest first. The site's own files in app/ win over them.
const themesFile = new URL('./themes/themes.json', import.meta.url)
const themes: string[] = existsSync(themesFile) ? JSON.parse(readFileSync(themesFile, 'utf8')) : []
// The Nuxt modules of the extensions `cwa add` installed.
const extensionsFile = new URL('./extensions.json', import.meta.url)
const extensions: string[] = existsSync(extensionsFile) ? JSON.parse(readFileSync(extensionsFile, 'utf8')) : []

// Writes .br/.gz beside each compressible build asset, with Nitro's compressPublicAssets settings, but only under /_nuxt (#117, #155).
const precompressBuildAssets = async (dir: string) => {
  const files = (await readdir(dir, { recursive: true })).filter(file => /\.(?:js|mjs|css|svg|json|html|txt|xml|ttf|otf)$/.test(file))
  for (let i = 0; i < files.length; i += 10) {
    await Promise.all(files.slice(i, i + 10).map(async (file) => {
      const path = join(dir, file)
      const contents = await readFile(path)
      if (contents.length < 1024) {
        return
      }
      await writeFile(`${path}.gz`, await promisify(gzip)(contents, { level: zlib.Z_BEST_COMPRESSION }))
      await writeFile(`${path}.br`, await promisify(brotliCompress)(contents, {
        params: { [zlib.BROTLI_PARAM_QUALITY]: zlib.BROTLI_MAX_QUALITY, [zlib.BROTLI_PARAM_SIZE_HINT]: contents.length }
      }))
    }))
  }
}

// Admin-only chunks (/_cwa pages, and any a layer's own `build:manifest` hook marked `adminOnly`), kept out of the SW
// precache by source, as hashed names defeat globIgnores. The module ships no service worker.
const adminOnlyFiles = new Set<string>()
const basename = (path: string) => path.split('/').pop() ?? path
type ManifestChunk = { file: string, adminOnly?: boolean, isEntry?: boolean, isDynamicEntry?: boolean, imports?: string[], css?: string[] }
const collectAdminOnlyFiles = (manifest: Record<string, ManifestChunk>) => {
  const isAdminOnlySource = (id: string) => manifest[id]?.adminOnly || id.includes('/pages/_cwa/')
  const reach = (roots: string[]) => {
    const seen = new Set<string>()
    const files = new Set<string>()
    const visit = (id: string) => {
      const chunk = manifest[id]
      if (!chunk || seen.has(id)) {
        return
      }
      seen.add(id)
      // Basenames: the manifest's paths and the precache URLs have different prefixes.
      files.add(basename(chunk.file))
      chunk.css?.forEach(file => files.add(basename(file)))
      chunk.imports?.forEach(visit)
    }
    roots.forEach(visit)
    return files
  }
  const roots = Object.keys(manifest).filter(id => manifest[id]?.isEntry || manifest[id]?.isDynamicEntry)
  // A file shared with anything a visitor can load stays precached.
  const shared = reach(roots.filter(id => !isAdminOnlySource(id)))
  adminOnlyFiles.clear()
  for (const file of reach(roots.filter(isAdminOnlySource))) {
    if (!shared.has(file)) {
      adminOnlyFiles.add(file)
    }
  }
}

export default defineNuxtConfig({
  compatibilityDate: '2025-06-18',
  app: {
    head: {
      htmlAttrs: {
        lang: 'en-GB'
      }
    },
    pageTransition: { name: 'page', mode: 'out-in' },
  },
  css: [
    '~/assets/css/tailwind.css',
  ],
  cwa: {
    siteConfig: {
      siteName: 'CWA Preview Web App',
    }
  },
  // On, Nuxt DevTools 4 shows an error box over every dev page after a minute.
  devtools: {
    enabled: false
  },
  // Dev-only workaround for #95: @unhead/bundler registers its DevTools plugin twice and the app never hydrates.
  // Remove once an unhead release de-duplicates the registration.
  unhead: {
    vite: {
      devtools: false
    }
  },
  // #230: the entry import map leaves the entry CSS out of chunk hashes, so a chunk keeps its name with new contents.
  // Remove once https://github.com/nuxt/nuxt/issues/36136 is fixed.
  experimental: {
    entryImportMap: false
  },
  extends: [
    ...themes.map(theme => `./themes/${theme}`),
    // By package name, not a path into node_modules (#92): before Nuxt fixed symlinked layers
    // (https://github.com/nuxt/nuxt/issues/36401), a path through pnpm's symlink defeated the page-prefetch filter.
    '@cwa/nuxt/layer'
  ],
  modules: [
    '@nuxt/ui',
    '@vite-pwa/nuxt',
    (_options, nuxt) => {
      nuxt.hook('build:manifest', collectAdminOnlyFiles)
    },
    // Precompressed .br/.gz for /_nuxt, served by Accept-Encoding; php's Caddy passes them through. Don't remove (#117).
    // Not Nitro's compressPublicAssets: it also compresses everything in public/, minutes per build for a large PDF (#155).
    (_options, nuxt) => {
      nuxt.hook('nitro:build:public-assets', nitro => precompressBuildAssets(join(nitro.options.output.publicDir, nuxt.options.app.buildAssetsDir)))
    },
    ...extensions,
  ],
  // Light only, so the visitor's colour mode isn't read.
  ui: {
    colorMode: false
  },
  typescript: {
    typeCheck: true,
    strict: false
  },
  pwa: {
    // 'prompt': a new worker waits, and plugins/pwa-update.client.ts applies it on the next navigation unless editing (#73).
    registerType: 'prompt',
    // Sends sw.js and the manifest `public, max-age=0, must-revalidate`, so a CDN never serves an old worker.
    registerWebManifestInRouteRules: true,
    manifest: {
      name: 'CWA',
      short_name: 'CWA',
      theme_color: '#212121',
      icons: [
        {
          src: 'pwa-192x192.png',
          sizes: '192x192',
          type: 'image/png'
        },
        {
          src: 'pwa-512x512.png',
          sizes: '512x512',
          type: 'image/png'
        },
        {
          src: 'pwa-512x512.png',
          sizes: '512x512',
          type: 'image/png',
          purpose: 'any maskable'
        }
      ]
    },
    workbox: {
      // Must be present (even null), or the prod build serves the app shell for every SSR navigation. Don't remove.
      navigateFallback: null,
      // Required for updates: a page with no controller is otherwise never claimed and never reloads (#73).
      // Safe with 'prompt': activation still waits for SKIP_WAITING.
      clientsClaim: true,
      cleanupOutdatedCaches: true,
      // Leaves the admin-only chunks collected in `build:manifest` out of the precache.
      manifestTransforms: [
        async (entries) => ({
          manifest: entries.filter(entry => !adminOnlyFiles.has(basename(entry.url))),
          warnings: []
        })
      ],
      sourcemap: true,
      globPatterns: ['**/*.{js,css,html,png,svg,ico,woff2,webp,jpg,jpeg}'],
      runtimeCaching: [
        {
          // Anchored and exhaustive: a missing content type breaks offline rendering, and all of /_api would swallow
          // the Mercure stream and /me. Add any new module resource type.
          urlPattern: ({ url }) => /\/_api\/(?:_\/(?:routes|resource_manifest|pages|layouts|component_groups|component_positions)|page_data|component)\b/.test(url.pathname),
          // Cache is only ever read offline; online the network always wins.
          handler: 'NetworkFirst',
          options: {
            cacheName: 'cwa-api',
            networkTimeoutSeconds: 3,
            plugins: [{
              // The authoritative gate: api-components-bundle #200 marks an
              // authenticated GET of an affected resource `private, no-store`, so
              // the SW cache only ever holds public (published) data.
              cacheWillUpdate: async ({ response }) => /no-store|private/.test(response.headers.get('cache-control') || '') || response.status !== 200 ? null : response,
            }],
            // A backstop: the no-store gate keeps authenticated data out, and @cwa/nuxt deletes this cache when a session
            // ends (cwa-nuxt-module#293). Renaming it means setting cwa.auth.clearCachesOnSessionEnd to match.
            expiration: { maxEntries: 100, maxAgeSeconds: 60 * 60 * 4 },
          },
        },
      ]
    },
    client: {
      installPrompt: true,
    },
    // No service worker in dev: it confuses development, and dev coalesces navigateFallback to '/'.
    devOptions: {
      enabled: false,
    }
  },
  vite: {
    server: {
      watch: {
        ignored: ['!**/node_modules/@cwa/**'],
        followSymlinks: true
      }
    },
    optimizeDeps: {
      include: [
        // The hoisted copy, pinned to 8.2.1 in package.json for pinia's @vue/devtools-api 8.2.1: @nuxt/devtools 4.4 brings
        // 9.0.0-rc.6, which has no addCustomCommand. Drop the pin when pinia moves to @vue/devtools-api 9.
        '@vue/devtools-kit',
        '@vue/devtools-core',
        'workbox-window'
      ]
    }
  },
  site: {
    url: import.meta.dev ? 'https://localhost' : undefined,
  },
  // /.well-known/security.txt (RFC 9116, #250), served only when a site sets NUXT_SECURITY_TXT_CONTACT.
  runtimeConfig: {
    securityTxt: { contact: '', policy: '', preferredLanguages: '' },
  },
})
