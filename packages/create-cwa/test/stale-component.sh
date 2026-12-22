#!/bin/sh
# `cwa add` refuses an item that needs a newer version of a component the project already has, and its commands work. Needs node only.
# Usage: packages/create-cwa/test/stale-component.sh
set -eu

CWA="$(cd "$(dirname "$0")" && pwd)/../bin/cwa.js"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# Node resolves symlinks in an item's folder (macOS's /var).
WORK=$(cd "$WORK" && pwd -P)
fail() { echo "stale component test failed: $*" >&2; exit 1; }
cwa() { node "$CWA" "$@" --no-database --yes > "$WORK/log" 2>&1; }
says() { grep -qF -- "$1" "$WORK/log" || { cat "$WORK/log" >&2; fail "it didn't say: $1"; }; }

# component <folder> <name> <module> <needs, as JSON>
component() {
  mkdir -p "$WORK/$1/components/$2/app/app/components"
  echo "{\"name\": \"$2\", \"module\": \"$3\", \"needs\": $4}" > "$WORK/$1/components/$2/component.json"
  echo "<template><p>$1</p></template>" > "$WORK/$1/components/$2/app/app/components/$2.vue"
}
theme() {
  mkdir -p "$WORK/$1/look/app"
  echo '{"name": "look", "components": ["text"]}' > "$WORK/$1/look/theme.json"
  echo "/* $1 */" > "$WORK/$1/look/app/theme.css"
}
component old editor 2.0.0-alpha.55 '[]'
component old text 2.0.0-alpha.55 '["editor"]'
component new editor 2.0.0-alpha.60 '[]'
component new text 2.0.0-alpha.60 '["editor"]'
component new question 2.0.0-alpha.60 '["editor"]'
component old plain 2.0.0-alpha.55 '["editor"]'
component beta badge 2.0.0-beta.1 '[]'
theme old
theme new

mkdir -p "$WORK/site/api" "$WORK/site/app"
cd "$WORK/site"
echo '{}' > api/composer.json
echo 'export default defineNuxtConfig({})' > app/nuxt.config.ts
echo '{"dependencies": {"@cwa/nuxt": "^2.0.0-alpha.60"}}' > app/package.json

cwa add theme "$WORK/old/look" || { cat "$WORK/log" >&2; fail "the old theme wasn't added"; }

echo "==> A component as new as the one needed is fine"
cwa add component "$WORK/old/components/plain" || { cat "$WORK/log" >&2; fail "a component was refused over an up-to-date one"; }
cwa remove component plain || fail "plain wasn't removed"

echo "==> An older one is refused, and nothing changes"
find . -type f -exec cksum {} + | sort > "$WORK/before"
if cwa add component "$WORK/new/components/question"; then fail "question was added beside the old editor"; fi
says 'the question component needs a newer editor component: yours is for @cwa/nuxt 2.0.0-alpha.55, the new one for 2.0.0-alpha.60'
find . -type f -exec cksum {} + | sort | cmp -s - "$WORK/before" || fail "the refused add changed files"

echo "==> The commands it prints replace it"
grep '^  cwa ' "$WORK/log" | sed 's/^  cwa //' > "$WORK/commands"
[ "$(head -n 1 "$WORK/commands")" = 'remove theme look --no-database' ] || { cat "$WORK/commands" >&2; fail "the theme doesn't go first"; }
while read -r command; do
  # shellcheck disable=SC2086
  node "$CWA" $command --yes > "$WORK/log" 2>&1 < /dev/null || { cat "$WORK/log" >&2; fail "cwa $command"; }
done < "$WORK/commands"
for name in editor text question; do
  grep -q new "app/themes/components/app/components/$name.vue" || fail "$name isn't the new one"
done
grep -q new app/themes/look/theme.css || fail "the theme isn't the new one"
echo "==> The module check reads the version pnpm locked, not the range"
if cwa add component "$WORK/beta/components/badge"; then fail "badge was added with only an alpha range"; fi
says 'needs @cwa/nuxt 2.0.0-beta.1 or later. This project has ^2.0.0-alpha.60.'
printf "importers:\n\n  .:\n    dependencies:\n      '@cwa/nuxt':\n        specifier: ^2.0.0-alpha.60\n        version: 2.0.0-beta.1(abc)\n" > app/pnpm-lock.yaml
cwa add component "$WORK/beta/components/badge" || { cat "$WORK/log" >&2; fail "badge was refused with beta.1 locked"; }
[ -f app/themes/components/app/components/badge.vue ] || fail "badge wasn't added"
echo "stale component test passed"
