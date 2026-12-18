#!/bin/sh
# Adds and removes a theme that installs an extension, in a running throwaway project (#246). smoke.sh runs it.
# Usage: packages/create-cwa/test/extension.sh <project dir>
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
CWA="$HERE/../bin/cwa.js"
cd "${1:?usage: extension.sh <project dir>}"

fail() { echo "extension test failed: $*" >&2; exit 1; }
php() { docker compose exec -T php "$@"; }
# What git would commit, migrations aside.
state() { git add -A && git write-tree --prefix=api/config/ && git rev-parse ":api/composer.json" ":api/composer.lock" ":api/symfony.lock" ":app/package.json" ":app/pnpm-lock.yaml"; }
currency() { php curl -sk --max-time 60 --resolve localhost:443:127.0.0.1 https://localhost/_api/acme/currency; }

# The extension's two halves, where the containers can read them.
cp -R "$HERE/extension/bundle" api/acme-bundle
cp -R "$HERE/extension/module" app/acme-shop
THEMES=$(mktemp -d)
cp -R "$HERE/extension/theme" "$THEMES/acme"
php composer config repositories.acme '{"type": "path", "url": "acme-bundle", "options": {"symlink": false}}'
# Composer's lock hash and Symfony's generated reference.php, up to date before the comparison.
# Never `--lock`: it refetches roave/security-advisories, which refuses the image's PHP after each PHP security release.
php composer update acme/shop-bundle --no-interaction || fail "composer couldn't refresh the lock's hash"
php bin/console cache:clear --quiet
[ -d .git ] || git init -q
before=$(state)

echo "==> A step that fails puts everything back"
echo 'broken: [' > "$THEMES/acme/api/config/packages/acme_broken.yaml"
# Your own edit, made while it runs.
(sleep 2; echo mine > api/src/mine.txt) &
if node "$CWA" add theme "$THEMES/acme" --yes > "$THEMES/log" 2>&1; then fail "a theme with broken settings was added"; fi
grep -q 'put back as it was' "$THEMES/log" || { cat "$THEMES/log" >&2; fail "the add didn't reach its rollback"; }
[ "$(state)" = "$before" ] || { git status --short >&2; fail "the failed add left changes"; }
[ ! -e cwa.lock.json ] && [ ! -e app/themes ] && [ ! -e api/src/Acme ] || fail "the failed add left files"
php test ! -e vendor/acme || fail "the failed add left the bundle in vendor/"
wait
[ -e api/src/mine.txt ] || fail "the failed add undid an edit of yours"
rm "$THEMES/acme/api/config/packages/acme_broken.yaml" api/src/mine.txt

echo "==> A theme can't replace settings, or hide an option in a package's name"
cp -R "$THEMES/acme" "$THEMES/security"
echo 'security: ~' > "$THEMES/security/api/config/packages/security.yaml"
if node "$CWA" add theme "$THEMES/security" --yes 2>/dev/null; then fail "a theme replaced security.yaml"; fi
cp -R "$THEMES/acme" "$THEMES/option"
sed 's#acme/shop-bundle#--working-dir=/tmp/x#' "$HERE/extension/theme/theme.json" > "$THEMES/option/theme.json"
if node "$CWA" add theme "$THEMES/option" --yes 2>/dev/null; then fail "an option passed as a Composer package"; fi
[ "$(state)" = "$before" ] || fail "a refused add changed files"

echo "==> Add"
node "$CWA" add theme "$THEMES/acme" --yes
grep -q 'AcmeShopBundle::class' api/config/bundles.php || fail "the bundle isn't on"
grep -q 'CREATE TABLE acme_order' api/migrations/*.php || fail "no migration for the bundle's table"
[ "$(currency)" = GBP ] || fail "the bundle's route answered: $(currency)"
i=0
until docker compose exec -T app grep -qs 'acme-shop' .nuxt/cwa-extension-areas.ts; do
  i=$((i + 1)); [ "$i" -lt 60 ] || fail "the extension's admin page isn't in the app"
  sleep 5
done

echo "==> Remove"
php bin/console dbal:run-sql 'INSERT INTO acme_order (id) VALUES (1)' > /dev/null
# The site's own settings use the bundle, so it can't go.
printf 'acme_shop:\n    currency: EUR\n' > api/config/packages/site_shop.yaml
added=$(state)
if node "$CWA" remove theme acme --yes > "$THEMES/log" 2>&1; then fail "remove broke the site's own settings"; fi
[ "$(state)" = "$added" ] || fail "the failed remove left changes"
[ "$(currency)" = EUR ] || fail "the site is broken after a failed remove"
rm api/config/packages/site_shop.yaml
node "$CWA" remove theme acme --yes
[ "$(state)" = "$before" ] || { git status --short >&2; fail "remove left changes"; }
[ ! -e app/themes ] && [ ! -e cwa.lock.json ] || fail "remove left files"
php bin/console dbal:run-sql 'SELECT id FROM acme_order' | grep -q 1 || fail "remove dropped the bundle's data"

echo "==> Add it again: its content is still there, and no migration drops it"
migrations=$(ls api/migrations)
php bin/console dbal:run-sql 'CREATE TABLE stray (id INT NOT NULL)' > /dev/null
if node "$CWA" add theme "$THEMES/acme" --yes > "$THEMES/log" 2>&1; then fail "a theme was added over other database changes"; fi
grep -q 'A DROP deletes' "$THEMES/log" || { cat "$THEMES/log" >&2; fail "the add failed for another reason"; }
[ "$(state)" = "$before" ] && [ ! -e cwa.lock.json ] || fail "the refused add left changes"
php bin/console dbal:run-sql 'DROP TABLE stray' > /dev/null
node "$CWA" add theme "$THEMES/acme" --yes
[ "$(ls api/migrations)" = "$migrations" ] || fail "adding it again made a migration"
php bin/console dbal:run-sql 'SELECT id FROM acme_order' | grep -q 1 || fail "adding it again lost the bundle's data"
node "$CWA" remove theme acme --yes
[ "$(state)" = "$before" ] || { git status --short >&2; fail "the second remove left changes"; }
rm -rf "$THEMES"
echo "extension test passed"
