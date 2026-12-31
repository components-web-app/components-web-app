<h1 align="center">Components Web App (CWA)</h1>

<p align="center"><strong>The open-source Symfony and Nuxt CMS where editors change content on the live page.</strong><br>
Self-hosted, fast from the first visit, and ready to deploy to Kubernetes.</p>

<p align="center">
<a href="#versions-and-support"><img alt="Status: 2.0.0 beta" src="https://img.shields.io/badge/status-2.0.0%20beta-green"></a>
<a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-blue"></a>
<a href="https://www.npmjs.com/package/create-cwa"><img alt="create-cwa on npm" src="https://img.shields.io/npm/v/create-cwa?label=create-cwa"></a>
<a href="https://cwa.rocks"><img alt="Components Web App documentation: cwa.rocks" src="https://img.shields.io/badge/docs-cwa.rocks-informational"></a>
</p>

<p align="center">
<a href="https://cwa.rocks"><strong>Components Web App docs</strong></a> ·
<a href="https://trycwa.com/start"><strong>Try it live</strong></a> ·
<a href="#quick-start"><strong>Quick start</strong></a> ·
<a href="CHANGELOG.md"><strong>Changelog</strong></a>
</p>

<p align="center">
<img src=".github/assets/readme/edit-on-the-page.webp" width="900" alt="Editing a website built with the CWA CMS: a product card on the live page is selected, its text changed as a draft, with Publish now and the component's Card, Link, Order, Publish, History and Info tabs below">
</p>

**CWA** ([Components Web App](https://cwa.rocks)) is an open-source, self-hosted **content management system** built on **Symfony**, **API Platform**, **Nuxt** and **Vue**. Developers build a site's components in PHP and Vue. Editors then sign in and change text, images and whole sections on the page itself, with drafts, history and one-click publishing, and no separate back office.

Every page is served from a full-page cache, and publishing purges only the pages that changed. That makes a CWA site fast for visitors and safe to edit.

This repository is the **CWA template**: the project that [`create-cwa`](packages/create-cwa/README.md) generates. It puts a Symfony + API Platform API (with [api-components-bundle](https://github.com/components-web-app/api-components-bundle)) and a Nuxt front end (with [`@cwa/nuxt`](https://github.com/components-web-app/cwa-nuxt-module)) behind [FrankenPHP](https://frankenphp.dev), with caching, real-time updates and deploy pipelines already set up.

## Highlights

- **Edit on the page:** click any text, image or section on the live site to change it. Add, move, clone and share components between pages.
- **Drafts, history and Trash:** changes stay drafts until published, earlier versions can be compared and restored, and deleted components go to Trash.
- **Fast by default:** full-page caching with tag-based purging, at the origin and on Cloudflare, plus WebP images and an installable PWA.
- **Real-time:** open browsers see published changes at once, over [Mercure](https://mercure.rocks).
- **Secure sign-in:** two-factor authentication for admins, a security log, and roles for content and user admins.
- **AI-ready:** each site has its own MCP server for AI assistants to edit content, and new projects include an `AGENTS.md` and a docs MCP server for AI coding tools.
- **Deploy anywhere:** GitLab CI and GitHub Actions pipelines for Kubernetes with Helm, or (in preview) one server with Docker Compose.
- **Yours to own:** MIT-licensed and self-hosted. Your site sends no analytics anywhere.

## Screenshots

<table>
<tr>
<td width="50%"><img src=".github/assets/readme/site-home.webp" alt="The home page of an example shop website built with CWA, with a hero image, product cards and blog posts"><br><sub><b>The site your visitors see.</b> Built from your own components, served from cache.</sub></td>
<td width="50%"><img src=".github/assets/readme/history.webp" alt="The CWA editor's What changed panel for a product card: who changed it and when, the text before and after, and a Restore this version button"><br><sub><b>Drafts and history.</b> See what changed, and restore any earlier version.</sub></td>
</tr>
<tr>
<td width="50%"><img src=".github/assets/readme/admin-pages.webp" alt="The CWA admin's Pages list, with search, filters for static pages and templates, live status and Edit and View links"><br><sub><b>Pages, data and routes.</b> Manage the whole site from the same admin.</sub></td>
<td width="50%"><img src=".github/assets/readme/admin-menu.webp" alt="The CWA admin menu open over the live site: Dashboard, Pages, Data, Routes, Layouts, Users and Site settings"><br><sub><b>One menu for everything.</b> Pages, layouts, users and site settings.</sub></td>
</tr>
</table>

<p align="center"><img src=".github/assets/readme/mobile.webp" width="640" alt="The same CWA website on two phones: the home page and a product page with its price"><br><sub><b>Responsive and installable.</b> Every site is a PWA that works offline for pages already visited.</sub></p>

<sub>Screenshots show the <code>cheese-shop</code> example theme from <a href="https://github.com/components-web-app/themes">components-web-app/themes</a>. Add it to a new project with <code>npx -p create-cwa cwa add theme cheese-shop</code>.</sub>

## Try it live

**[trycwa.com](https://trycwa.com/start)** gives you your own CWA site to edit, signed in as its admin. It's private to your browser, and it's deleted after 15 minutes without use.

## Status

CWA 2 is in beta, and we're proud of it: it already runs live websites. We're polishing it for 2.0.0, so if something doesn't work as you'd expect, [report it on GitHub](https://github.com/components-web-app/components-web-app/issues).

Before 2.0.0, configuration can change between releases, and every release comes with upgrade notes in the [CHANGELOG](CHANGELOG.md). See [Versions and support](#versions-and-support).

## Requirements

- Docker, with about **3 GiB** of memory available to it, for local development (a server is sized separately).
- Free ports **80** and **443**. The dev stack also publishes **3001** (Nuxt), **5432** (PostgreSQL) and **8025** (Mailpit).
- **Node 22.13** or later and **pnpm**, to run `create-cwa`.
- A POSIX shell for `bin/up` (macOS, Linux, or WSL / Git Bash on Windows).

## Quick start

```bash
pnpm create cwa my-site
```

`create-cwa` asks which CI pipeline you want, checks Docker and the ports, creates the project and runs `bin/up`. That starts the stack, waits until it's healthy, loads the admin user (and a home page, if you want one) and prints where to sign in:

| URL | |
|---|---|
| https://localhost | The site |
| https://localhost/login | Sign in (dev: `admin` / `admin`) |
| http://localhost:8025 | Mailpit: every email the API sends in dev |

The first run builds the images and installs dependencies, so it takes several minutes. The browser warns about the certificate on the first visit: Caddy signs it with its own local CA, which is expected in development. Run `bin/up` again any time; `bin/up --skip-fixtures` keeps an admin password you changed. If a phase fails, `bin/up` names it and prints that service's last log lines.

Full instructions: [cwa.rocks › Installation](https://cwa.rocks/getting-started/installation).

## What you get

**Caching that purges itself**
- Every page is rendered once and then served from Caddy's cache ([Souin](https://github.com/darkweak/souin)). Each cached page is tagged with every resource it was rendered from (`Surrogate-Key`).
- Saving or publishing a component purges only the pages that used it. A site-wide setting purges every page. Nothing waits for a cache lifetime to run out.
- With Cloudflare in front, the same purges reach the edge, paced to stay within Cloudflare's API limits.
- The origin drops unknown query parameters, rate-limits cache misses and sheds load instead of queueing.

**Editing on the page**
- Editors sign in and edit content where it appears, with no separate back office.
- Changes are drafts until published, so editors can work without touching the live site.
- Components can be added, ordered, moved, cloned and shared between pages.
- Changes are pushed to open browsers over [Mercure](https://mercure.rocks).

**Content and media**
- Images get WebP variants at three sizes, generated with libvips, with `srcset` in the page.
- Symfony forms are rendered and validated in Nuxt. Collections come with search and pagination.
- A fixture builder seeds new sites and adds missing pages to existing ones without overwriting editors' content.
- The front end is an installable PWA that works offline for pages already visited.

**Deploys**
- GitLab CI and GitHub Actions pipelines build, test (PHPUnit, optional Playwright browser tests) and deploy to Kubernetes with Helm: review apps, staging, canary and production.
- Deployed images are pinned by digest and promoted only after the rollout succeeds.
- Before migrating production, a deploy can show the pending SQL, back up the database to Cloud Storage and put the site in maintenance mode.
- Each site runs one API pod and one Nuxt pod. Scaled mode (opt-in) runs several of each, with a shared Redis for the API's cache, another for live co-editing, and a separate Mercure hub.
- A prebuilt php base image (`ghcr.io/components-web-app/cwa-php-base`) carries the patched FrankenPHP build, so projects don't compile Go.

## Deploying

| Option | Status |
|---|---|
| Kubernetes with Helm, through the template's GitLab CI or GitHub Actions pipelines | **Supported.** This is how the demo and the sites built on CWA run. |
| One server with `compose.prod.yaml` | **Preview.** `bin/server/init`, `deploy.sh`, `backup.sh` and `restore.sh` set it up, deploy and back it up (media is stored on the server), and GitLab CI or GitHub Actions can deploy it over SSH. CI tests them, but they haven't yet run a production site ([#212](https://github.com/components-web-app/components-web-app/issues/212)). |

See [cwa.rocks › Deployment](https://cwa.rocks/deployment).

## Themes

A new project is plain: one layout, one page template, a home page and no components. `npx -p create-cwa cwa add theme playground` adds a theme with its components and example pages, `cwa add component <name>` adds one component, and `cwa remove` takes them out again: see [create-cwa's README](packages/create-cwa/README.md#themes).

Working on this repository with a theme: [CONTRIBUTING.md](CONTRIBUTING.md#running-the-template-with-a-theme).

## Without create-cwa

Create a repository from this template:

```bash
gh repo create my-site --template="components-web-app/components-web-app" --private --clone
cd my-site
rm -rf packages/   # the create-cwa CLI, not part of your site
sh bin/up
```

A copy made this way also keeps the files that describe the template rather than your project, such as `CHANGELOG.md` and `LICENSE`. `create-cwa` leaves them out (`alwaysExclude` in [cwa-manifest.json](cwa-manifest.json)).

## Versions and support

- **One version for the template and `create-cwa`.** `create-cwa` X installs the template tagged `vX`.
- **SemVer from 2.0.0.** Until then, configuration can change between releases, and every release comes with upgrade notes in the [CHANGELOG](CHANGELOG.md). Update the template, bundle and module together, and follow the upgrade notes of every release you skip over.
- **The beta freezes the data model.** At 2.0.0-beta.1 the migrations were squashed into one baseline for new projects ([#192](https://github.com/components-web-app/components-web-app/issues/192)); existing sites keep their own. From now on, schema changes come as new migrations only, and breaking changes still come with upgrade notes.
- **Only the latest prerelease is supported**, as [SECURITY.md](SECURITY.md) says. Older releases get no fixes: upgrade to the latest release.
- **npm:** `create-cwa` publishes every prerelease under the `latest` tag until 2.0.0, so `pnpm create cwa` always installs the newest release.

Each template release names the api-components-bundle and `@cwa/nuxt` versions it moves to in its release notes. Some bundle and module versions must be updated together:

| Template | api-components-bundle | `@cwa/nuxt` |
|---|---|---|
| 2.0.0-beta.4 (latest) | 2.0.0-beta.7 | 2.0.0-beta.3 |
| 2.0.0-beta.3 | 2.0.0-beta.5 | 2.0.0-beta.3 |
| 2.0.0-beta.2 | 2.0.0-beta.5 | 2.0.0-beta.3 |
| 2.0.0-beta.1 | 2.0.0-beta.1 | 2.0.0-beta.1 |
| 2.0.0-alpha.73 | 2.0.0-alpha.81 | 2.0.0-alpha.74 |
| 2.0.0-alpha.72 | 2.0.0-alpha.79 | 2.0.0-alpha.72 |
| 2.0.0-alpha.71 | 2.0.0-alpha.74 | 2.0.0-alpha.65 |

<details>
<summary>Older template releases</summary>

| Template | api-components-bundle | `@cwa/nuxt` |
|---|---|---|
| 2.0.0-alpha.70 | 2.0.0-alpha.71 | 2.0.0-alpha.59 |
| 2.0.0-alpha.69 | 2.0.0-alpha.70 | 2.0.0-alpha.58 |
| 2.0.0-alpha.68 | 2.0.0-alpha.68 | 2.0.0-alpha.56 |
| 2.0.0-alpha.67 | 2.0.0-alpha.66 | 2.0.0-alpha.55 |
| 2.0.0-alpha.66 | 2.0.0-alpha.59 | 2.0.0-alpha.49 |
| 2.0.0-alpha.65 | 2.0.0-alpha.54 | 2.0.0-alpha.48 |
| 2.0.0-alpha.64 | 2.0.0-alpha.52 | 2.0.0-alpha.47 |
| 2.0.0-alpha.63 | 2.0.0-alpha.51 | 2.0.0-alpha.45 |
| 2.0.0-alpha.62 | 2.0.0-alpha.51 | 2.0.0-alpha.45 |
| 2.0.0-alpha.61 | 2.0.0-alpha.49 | 2.0.0-alpha.44 |
| 2.0.0-alpha.60 | 2.0.0-alpha.44 | 2.0.0-alpha.39 |
| 2.0.0-alpha.59 | 2.0.0-alpha.44 | 2.0.0-alpha.39 |
| 2.0.0-alpha.58 | 2.0.0-alpha.43 | 2.0.0-alpha.37 |
| 2.0.0-alpha.57 | 2.0.0-alpha.41 | 2.0.0-alpha.32 |
| 2.0.0-alpha.56 | 2.0.0-alpha.41 | 2.0.0-alpha.32 |
| 2.0.0-alpha.55 | 2.0.0-alpha.40 | 2.0.0-alpha.32 |
| 2.0.0-alpha.54 | 2.0.0-alpha.40 | 2.0.0-alpha.32 |
| 2.0.0-alpha.53 | 2.0.0-alpha.40 | 2.0.0-alpha.32 |
| 2.0.0-alpha.52 | 2.0.0-alpha.39 | 2.0.0-alpha.31 |
| 2.0.0-alpha.51 | 2.0.0-alpha.38 | 2.0.0-alpha.31 |
| 2.0.0-alpha.50 | 2.0.0-alpha.37 | 2.0.0-alpha.30 |
| 2.0.0-alpha.49 | 2.0.0-alpha.37 | 2.0.0-alpha.30 |
| 2.0.0-alpha.48 | 2.0.0-alpha.37 | 2.0.0-alpha.30 |
| 2.0.0-alpha.47 | 2.0.0-alpha.37 | 2.0.0-alpha.30 |
| 2.0.0-alpha.46 | 2.0.0-alpha.35 | 2.0.0-alpha.26 |
| 2.0.0-alpha.45 | 2.0.0-alpha.34 | 2.0.0-alpha.25 |
| 2.0.0-alpha.44 | 2.0.0-alpha.34 | 2.0.0-alpha.24 |

</details>

| `@cwa/nuxt` | Needs api-components-bundle at least | Why |
|---|---|---|
| 2.0.0-alpha.72 | 2.0.0-alpha.79 | The Security log's live updates and CSV export |
| 2.0.0-alpha.71 | 2.0.0-alpha.78 | The Security log's search, filters, counts and chart |
| 2.0.0-alpha.70 | 2.0.0-alpha.77 | Trash, for deleted components |

<details>
<summary>Older `@cwa/nuxt` requirements</summary>

| `@cwa/nuxt` | Needs api-components-bundle at least | Why |
|---|---|---|
| 2.0.0-alpha.63 | 2.0.0-alpha.73 | The status and role filters on admin lists; with an older bundle they are hidden |
| 2.0.0-alpha.61 | 2.0.0-alpha.72 | Sorting admin lists by updated date, route and page count; with an older bundle those columns don't sort |
| 2.0.0-alpha.58 | 2.0.0-alpha.69 | Purge all cached data sends `{"all": true}`, and the orphan reports read `/_/content_health` and `/_/uploadable_health` (skip alpha.57: it moved `#cwa/composables/*` imports) |
| 2.0.0-alpha.56 | 2.0.0-alpha.67 | Two-factor setup says when a skip is the only one, from alpha.67's setup deadline |
| 2.0.0-alpha.55 | 2.0.0-alpha.66 | The warning before a session ends reads `/me`'s `sessionEndsAt` |
| 2.0.0-alpha.54 | 2.0.0-alpha.63 | User admins edit the alpha.63 site settings (idle sign-out, two-factor setup skip days) |
| 2.0.0-alpha.53 | 2.0.0-alpha.62 | Two-factor setup can be skipped for a while, which alpha.62 records |
| 2.0.0-alpha.52 | 2.0.0-alpha.60 | Rich text keeps a heading's anchor `id`, which older bundles strip |
| 2.0.0-alpha.49 | 2.0.0-alpha.59 | Go together: an admin's delete also publishes a private update, which an older module stores as a stub |
| 2.0.0-alpha.48 | 2.0.0-alpha.54 | Go together: admin-type accounts need two-factor sign-in, which alpha.48 sets up |
| 2.0.0-alpha.45 | 2.0.0-alpha.50 | Go together: each login is its own session, and email requests such as a password reset are POSTs |
| 2.0.0-alpha.44 | 2.0.0-alpha.49 | The admin top bar's shortcuts are saved on the user's `adminPreferences` (`/me`) |
| 2.0.0-alpha.40 | 2.0.0-alpha.47 | Admin screens follow the narrow roles (`ROLE_CMS_ADMIN`, `ROLE_USER_ADMIN`), and `cwa.layout` fetches layouts by reference |
| 2.0.0-alpha.38 | 2.0.0-alpha.44 | Go together: the admin's path input shows the required start the bundle now enforces, and moving a page relies on the bundle rewriting its routes |
| 2.0.0-alpha.36 | 2.0.0-alpha.43 | Go together: a new page or page data is created with its route in one request, and bundle alpha.43 removes `POST /_/routes/generate`, which older modules call |
| 2.0.0-alpha.33 | 2.0.0-alpha.42 | The admin's page lists use `GET /_/routes?pages[]=…` and `_metadata.pageDataCount` |
| 2.0.0-alpha.32 | 2.0.0-alpha.40 | Go together: bundle alpha.40 refuses non-admin content writes, which older modules' synchroniser makes, and needs `oldPassword` on an email change, which alpha.32's admin user page sends |
| 2.0.0-alpha.29 | 2.0.0-alpha.37 | The Yjs editor stores its state in `/_/collaboration_states` and saves with `If-Match` |
| 2.0.0-alpha.26 | 2.0.0-alpha.35 | Co-editing reads `_metadata.lastWrite` on admin writes |
| 2.0.0-alpha.24 | 2.0.0-alpha.32 | Move uses `POST {component}/move`; the shared-component list reads `GET {component}/usage` |
| 2.0.0-alpha.21 | 2.0.0-alpha.29 recommended | Anonymous Mercure updates and cookie changes. The module also works with older bundles, but skip bundle 2.0.0-alpha.27 and alpha.28: they return 500 on publish under a debug kernel (api-components-bundle#501) |
| 2.0.0-alpha.20 | 2.0.0-alpha.25 | "Purge this page" needs the scoped purge (an older bundle flushes everything) |
| 2.0.0-alpha.19 | 2.0.0-alpha.24 | The API orders component positions |
| 2.0.0-alpha.10 | 2.0.0-alpha.13 | Publishing sends `"publishedAt": "now"` |

</details>

Release notes for all three projects: [cwa.rocks › Releases](https://cwa.rocks/getting-started/releases).

## Telemetry

The API and the front end send no analytics or usage data. `create-cwa` downloads the template from GitHub and asks once per run, default No, whether to send anonymous usage stats: your choices, the CLI and Node versions, OS, Docker's memory band, whether it worked and how long it took. Never names, paths or hostnames, and nothing is stored on your machine. It never asks under `--yes`, `--ci`, `CI` or without a terminal; `--no-telemetry` or `DO_NOT_TRACK=1` skips it. Details: [create-cwa's usage statistics](https://cwa.rocks/privacy#create-cwas-usage-statistics).

Nuxt has its own anonymous telemetry, which is opt-in: it asks before collecting anything, and inside Docker it never asks and stays off. To turn it off on your machine too, set `NUXT_TELEMETRY_DISABLED=1`.

## FAQ

**Is CWA a headless CMS?**
It's API-first: all content lives in a Symfony and API Platform API, which any client can read. But unlike a headless CMS, it also ships the front end: a Nuxt site where editors change content on the page itself.

**Who is CWA for?**
Developers and agencies who build bespoke websites in PHP and Vue, and want their clients to edit those sites without a separate admin panel or page builder.

**How is it different from WordPress or a page builder?**
Developers define every component in code, so editors can only make changes the design allows. Pages are cached as a whole and purged when content changes, and the site deploys as containers through CI.

**Does it cost anything?**
No. CWA is MIT-licensed and self-hosted. You pay only for your own hosting.

**Can I try it without installing anything?**
Yes: [trycwa.com](https://trycwa.com/start) gives you your own CWA site to edit for 15 minutes.

## Documentation, contributing and security

- Documentation: [Components Web App](https://cwa.rocks).
- Changes in each release: [CHANGELOG.md](CHANGELOG.md).
- Issues and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md).
- Report security problems privately, as [SECURITY.md](SECURITY.md) describes, never in a public issue.
- Released under the [MIT licence](LICENSE). Projects created with `create-cwa` don't get this licence file: your project's licence is yours to choose.
