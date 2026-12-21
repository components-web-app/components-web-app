# Building this site

This is a CWA (Components Web App) website: a Symfony API in `api/`, and a Nuxt app in `app/`. Editors build pages from components in the browser. Your job is usually to make the layouts, page templates, components and page types they use.

Docs for agents: https://cwa.rocks/llms.txt. Add `.md` to any docs page's address for plain markdown. Read the page for a task before you start it; don't guess at CWA's APIs. To plan a new site or a big new feature first, follow https://cwa.rocks/getting-started/plan-your-site-with-ai.md. If the `cwa-developer` MCP server is connected (optional, `.mcp.json`), use its `get_site_guide`, `search_docs` and `read_page` tools instead of searching the web.

This site also has its own MCP server, at `/_api/mcp`, for editing content. It's separate from `cwa-developer`, which only reads the docs. Use it only if the person has connected it and asks for a content change. Its changes are real, so ask before you change a live site.

## Choose what to make

- **Component**: something an editor places on a page, such as a quote or a gallery. Before writing one, check https://cwa.rocks/extensions-and-themes for one you can add.
- **Page type** (page data): many entries that share one design, each with its own address, such as news or team members. Not a component for each entry.
- **Page template**: how a page is arranged, and where editors can add components.
- **Layout**: what goes around every page, such as the header and footer.

If the request doesn't say which fields there are, or whether changes need a draft before going live, ask.

## Where things go

| What | File |
|---|---|
| Layout | `app/app/cwa/layouts/<Name>.vue` |
| Page template | `app/app/cwa/pages/<Name>.vue` |
| Component | `app/app/cwa/components/<Name>/<Name>.vue` |
| Component's admin tab | `app/app/cwa/components/<Name>/admin/<Name>.vue` |
| Component's PHP entity | `api/src/Entity/Component/<Name>.php` |
| Page type's PHP entity | `api/src/Entity/<Name>Data.php` |
| Starting content | `api/src/DataFixtures/` |
| Migrations | `api/migrations/` |

CWA finds these files by where they are. There's nothing to register.

## Make a component

Run from the project root, with the stack running (`bin/up` starts it):

```bash
docker compose exec -T app pnpm exec cwa make:component TeamMember --type basic --publishable --json
docker compose exec -T php bin/console make:api-component TeamMember --publishable --no-interaction
```

Use `--type file` for an upload and `--type collection` for a list. Leave out `--publishable` if it doesn't need drafts. Ignore the second command's warning about non-interactive mode. Then:

1. Add the fields to the PHP entity, with validation. A short string needs `Length(max: 255)`.
2. Write the template in the Vue file. Every field can be empty while someone is editing.
3. Write the admin tab, so editors can change the fields.
4. Make the migration, **read it**, then run it:

```bash
docker compose exec -T php bin/console cwa:api:generate-migration
docker compose exec -T php bin/console doctrine:migrations:migrate --no-interaction
```

Full example, with every file: https://cwa.rocks/guides/your-first-component.md

## Rules

- **Run PHP, Composer and pnpm in the containers**, never on the host. A `pnpm install` on the host breaks the running app.
- **Never run `npx cwa`.** That npm package isn't CWA's. Use the commands above, and `npx -p create-cwa cwa add …` for themes, components and extensions.
- **Stop and ask if a migration has `DROP TABLE` or `DROP COLUMN`.** It deletes content. To undo a migration that has run, write a new one.
- **Load fixtures only with `--append`.** Without it, the whole database is emptied first.
- **Keep `defineExpose(exposeMeta)`** in every component and admin tab. Editing stops working without it.
- **Write `defineCwaConfig` as one plain object**, with no variables or function calls.
- **Use `v-cwa-html` for content editors write**, never `v-html`. It comes from a composable, not globally: https://cwa.rocks/nuxt-module/component-helpers/html-content.md
- **Send `Cache-Control: private, no-store`** with any response of your own that depends on the visitor. With `no-store` alone, one visitor can get another's.
- **Don't edit `vendor/` or `node_modules/`.** Change behaviour through configuration.
- **Don't commit secrets.** `admin` / `admin` is for this machine only.

## Before you say it's done

1. If `api/tests` has tests, run them. A new project has none yet: https://cwa.rocks/nuxt-module/building-your-ui/testing-your-components.md
2. Check that both logs are free of new errors: `docker compose logs --since 5m app php`
3. Open the page at https://localhost, signed out and in edit mode. The certificate warning is expected.
4. Say what you didn't check.
