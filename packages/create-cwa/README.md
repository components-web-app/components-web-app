# create-cwa

Create a new [CWA (Components Web App)](https://cwa.rocks) project: a Nuxt front end with the [`@cwa/nuxt`](https://github.com/components-web-app/cwa-nuxt-module) module, and a Symfony and API Platform API with the [API Components Bundle](https://github.com/components-web-app/api-components-bundle), run locally with Docker.

> **Prerelease.** CWA 2 is in alpha: expect breaking changes between versions. Each release's changes and upgrade notes are in the template's [CHANGELOG](https://github.com/components-web-app/components-web-app/blob/main/CHANGELOG.md).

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
- **Start the Docker stack?** Before anything is downloaded, it checks that Docker is running and that ports 80, 443, 3001, 5432 and 8025 are free, and names whatever holds a port. If you don't start the stack now, it offers to install `app/` dependencies on your machine for editor types (default No): the app container installs its own either way.

If you start the stack, the CLI runs the project's `bin/up`: it waits until the stack is healthy, loads the fixtures (which create the admin, and the home page if you chose it), pre-compiles the first pages and prints the login. Run `bin/up` again any time; it's safe to repeat. The site is at `https://localhost`, the admin signs in at `https://localhost/login` (`admin` / `admin` in dev), and Mailpit shows the emails the API sends at `http://localhost:8025`. Without a POSIX shell (Windows without WSL), the CLI prints the steps instead.

## Options

- `--ref <tag or branch>`: the template version to download. By default `create-cwa` X downloads the template tagged `vX`, so an install is reproducible. `--ref main` gets the latest unreleased template.
- `--template-dir <path>`: copy the template from a local checkout instead of downloading it: the files git tracks (or would track), minus `export-ignore` paths, like a download. The manifest's excludes apply as usual. Can't be combined with `--ref`.

Each of these answers its question, so it isn't asked:

- `--pipeline <github|gitlab|none>`: the CI/CD pipeline.
- `--deploy <kubernetes|server>`: where the pipeline deploys; needs a pipeline.
- `--content <home|empty>`: the starting content. `--fixtures` and `--no-fixtures` are the same as `--content home` and `--content empty`.
- `--start` / `--no-start`: run `bin/up` once the project is created, or not. With `--start`, a check that fails (Docker not running, a port taken) stops the CLI before anything is created.
- `--install-deps` / `--no-install-deps`: `pnpm install` in `app/` on this machine; only when the stack isn't started.

For unattended runs:

- `-y`, `--yes`: take the default for every question no flag answers: GitHub Actions, Kubernetes, a home page, start the stack (when Docker is there and the checks pass), no host install. The project name has no default, so it's still asked for when not given.
- `--ci`: never prompt (implies `--yes`). A missing or invalid project name is an error, and a failed `bin/up` makes the CLI exit 1. For example:

```sh
npx create-cwa my-app --ci --pipeline none --no-start
```

## Privacy

`create-cwa` downloads the template and its manifest from GitHub. At the end of the questions it asks, default No, whether to send anonymous usage stats: one request with your choices (pipeline, deploy target, starting content, template source, start and install), the CLI and Node major versions, OS and architecture, Docker's memory band, whether it worked and how long it took. No names, paths, hostnames or IDs, and nothing is stored on your machine. It never asks with `--yes`, `--ci`, `CI` set or without a terminal, and `--no-telemetry` or `DO_NOT_TRACK=1` skips it.

## Licence

MIT

## Themes

A new project is plain. `cwa`, installed with `create-cwa`, adds a theme with its components and example pages, and removes it again. Run it in the project's root with the stack running. It downloads the theme from the [themes repository](https://github.com/components-web-app/themes); a folder path (`../themes/playground`) uses your own copy:

```sh
npx -p create-cwa cwa add playground
npx -p create-cwa cwa remove playground
```

- `add` copies the theme to `app/themes/` and its PHP classes to `api/`, then creates and runs a migration for them. It never replaces a file. The npm packages the theme needs and you don't have go in `app/package.json` and `app/pnpm-lock.yaml`. Commit it all with `cwa.lock.json`.
- An extension (from the [extensions repository](https://github.com/components-web-app/extensions)) is added the same way, beside the theme: `cwa add ecommerce`. It installs the extension's Composer and npm packages, writes its settings to `api/config/`, adds its Nuxt module to `app/extensions.json` and creates the migration. Commit it all with `cwa.<name>.lock.json`. Updates come with `composer update` and `pnpm up`, like the bundle and module. An extension or theme that needs another extension asks you to add that first, and `cwa remove` refuses to remove one that something else needs.
- A theme can also install an extension: its Composer packages go in `api/composer.json`, Symfony Flex switches their bundles on, and the theme's own settings go in new files in `api/config/packages/` and `api/config/routes/`. A package from a private source needs its repository in your `composer.json` first.
- If a step fails before the migration has run, the project's files and packages are put back as they were. A database you asked to empty stays empty.
- The example pages only fill in what's missing, so your home page stays. `--reset-database` empties the local database first, for a project with nothing in it yet.
- `remove` deletes what `add` put in, and stops if you changed or added theme files unless you pass `--force`. Packages that were already in `app/package.json` or `api/composer.json` stay. It never drops a table, so adding the theme again brings its content back. It keeps the migration, because you may have deployed it.
- Delete the theme's content in the admin before removing a theme from a site you want to keep: the API fails on content whose class is gone.
