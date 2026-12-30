# create-cwa

Create a new [Components Web App (CWA)](https://cwa.rocks) project: a Nuxt front end with the [`@cwa/nuxt`](https://github.com/components-web-app/cwa-nuxt-module) module, and a Symfony and API Platform API with the [API Components Bundle](https://github.com/components-web-app/api-components-bundle), run locally with Docker.

> **Beta.** CWA 2 is in beta, and already runs live websites. Before 2.0.0, configuration can change between releases, and every release comes with upgrade notes in the template's [CHANGELOG](https://github.com/components-web-app/components-web-app/blob/main/CHANGELOG.md). Update the three packages together, and follow the upgrade notes of every release you skip over.

## Usage

```sh
pnpm create cwa my-app
# or
npx create-cwa my-app
```

Requires Node.js 22.13 or later, and Docker to run the project.

The CLI asks for:

- **Project name**: lower-case letters, digits and dashes. It becomes the directory (which must not exist yet, or be empty) and the Docker Compose project name.
- **Pipeline**: GitHub Actions, GitLab CI or None to set one up later.
- **Deploy to** (with a pipeline): a Kubernetes cluster, or one server with Docker, which the pipeline deploys over SSH (a preview). The project's README lists the variables to set.
- **Home page**: a home page to edit, or an empty site (only the admin login).
- **Start with a theme?** None (the starter page) by default, or a theme from the [themes repository](https://github.com/components-web-app/themes): a look, with example pages and the components they use.
- **Add components?** None picked by default. Components add code only, for your own pages; a theme's own components are listed as included.
- **Start the Docker stack?** Before anything is downloaded, it checks that Docker is running and that ports 80, 443, 3001, 5432 and 8025 are free, and names whatever holds a port. If you don't start the stack now, it offers to install `app/` dependencies on your machine for editor types (default No): the app container installs its own either way.

If you start the stack, the CLI runs the project's `bin/up`: it waits until the stack is healthy, loads the fixtures (which create the admin, and the home page if you chose it), pre-compiles the first pages and prints the login. Then it adds the theme and components you picked with `cwa`; without the stack it prints those commands. Run `bin/up` again any time; it's safe to repeat. The site is at `https://localhost`, the admin signs in at `https://localhost/login` (`admin` / `admin` in dev), and Mailpit shows the emails the API sends at `http://localhost:8025`. Without a POSIX shell (Windows without WSL), the CLI prints the steps instead.

## Options

- `--ref <tag or branch>`: the template version to download. By default `create-cwa` X downloads the template tagged `vX`, so an install is reproducible. `--ref main` gets the latest unreleased template.
- `--template-dir <path>`: copy the template from a local checkout instead of downloading it: the files git tracks (or would track), minus `export-ignore` paths, like a download. The manifest's excludes apply as usual. Can't be combined with `--ref`.

Each of these answers its question, so it isn't asked:

- `--pipeline <github|gitlab|none>`: the CI/CD pipeline.
- `--deploy <kubernetes|server>`: where the pipeline deploys; needs a pipeline.
- `--content <home|empty>`: the starting content. `--fixtures` and `--no-fixtures` are the same as `--content home` and `--content empty`.
- `--theme <name|none>`: the theme to add once the stack is up.
- `--components <a,b>`: components to add besides the theme's own, comma separated, and the ones they need.
- `--themes-ref <ref>`: the themes repository's branch or tag to read themes and components from (default `main`).
- `--start` / `--no-start`: run `bin/up` once the project is created, or not. With `--start`, a check that fails (Docker not running, a port taken) stops the CLI before anything is created.
- `--install-deps` / `--no-install-deps`: `pnpm install` in `app/` on this machine; only when the stack isn't started.

For unattended runs:

- `-y`, `--yes`: take the default for every question no flag answers: GitHub Actions, Kubernetes, a home page, start the stack (when Docker is there and the checks pass), no host install. The project name has no default, so it's still asked for when not given.
- `--ci`: never prompt (implies `--yes`). A missing or invalid project name is an error, and a failed `bin/up` makes the CLI exit 1. For example:

```sh
npx create-cwa my-app --ci --pipeline none --no-start
```

## Privacy

`create-cwa` downloads the template and its manifest from GitHub. At the end of the questions it asks, default No, whether to send anonymous usage stats: one request with your choices (pipeline, deploy target, starting content, template source, start and install, the theme's name if it's one of the themes repository's, and how many components you added, in bands), the CLI and Node major versions, OS and architecture, Docker's memory band, whether it worked and how long it took. No names, paths, hostnames or IDs, and nothing is stored on your machine. It never asks with `--yes`, `--ci`, `CI` set or without a terminal, and `--no-telemetry` or `DO_NOT_TRACK=1` skips it.

## Licence

MIT

## Themes

A new project is plain. `cwa`, installed with `create-cwa`, adds and removes a theme, components and extensions. A project has one theme, and any number of components and extensions. Run it in the project's root with the stack running. It downloads themes and components from the [themes repository](https://github.com/components-web-app/themes); a folder path (`../themes/playground`) uses your own copy:

```sh
npx -p create-cwa cwa add theme playground
npx -p create-cwa cwa add component price
npx -p create-cwa cwa remove theme playground
```

- `add theme` copies the theme to `app/themes/` and its PHP classes to `api/`, with the components it lists, then creates and runs a migration for them. It never replaces a file. The npm packages it needs and you don't have go in `app/package.json` and `app/pnpm-lock.yaml`. Commit it all with `cwa.lock.json`, which records where each item came from and the exact commit.
- `add component` adds one component's code (never content: that comes with a theme), and the components it needs first. Components share `app/themes/components/`, below the theme, so a theme can restyle one. If one it needs is already there but too old, nothing is changed and it prints the commands that replace it.
- An extension (from the [extensions repository](https://github.com/components-web-app/extensions)) is added the same way: `cwa add extension ecommerce`. It installs the extension's Composer and npm packages, writes its settings to `api/config/`, adds its Nuxt module to `app/extensions.json` and creates the migration. Updates come with `composer update` and `pnpm up`, like the bundle and module. An extension or theme that needs another extension asks you to add that first, and `cwa remove` refuses to remove one that something else needs.
- A theme can also install an extension: its Composer packages go in `api/composer.json`, Symfony Flex switches their bundles on, and the theme's own settings go in new files in `api/config/packages/` and `api/config/routes/`. A package from a private source needs its repository in your `composer.json` first.
- If a step fails before the migration has run, the project's files and packages are put back as they were. A database you asked to empty stays empty.
- The example pages only fill in what's missing, so your home page stays. `--reset-database` empties the local database first, for a project with nothing in it yet.
- `remove` deletes what `add` put in, and stops if you changed or added theme files unless you pass `--force`. `remove theme` then keeps the components it added that still have content, and asks about the rest. A component another one needs can't be removed first. Packages that were already in `app/package.json` or `api/composer.json` stay. It never drops a table, so adding the theme again brings its content back. It keeps the migration, because you may have deployed it.
- Delete the theme's content in the admin before removing a theme from a site you want to keep: the API fails on content whose class is gone.
