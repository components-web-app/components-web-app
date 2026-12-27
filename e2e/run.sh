#!/bin/sh
# Runs the browser tests (#157) against the E2E_PHP_IMAGE and E2E_APP_IMAGE production images.
# Options (E2E_ARGS, E2E_KEEP_STACK) are in e2e/README.md.
set -eu

cd "$(dirname "$0")"
: "${E2E_PHP_IMAGE:?set E2E_PHP_IMAGE to the php image (frankenphp_prod)}"
: "${E2E_APP_IMAGE:?set E2E_APP_IMAGE to the app image (prod)}"

# The stack is compose.yaml + compose.prod.yaml, the single-server production config, plus the CI stand-ins (#207).
files="-f ../compose.yaml -f ../compose.prod.yaml -f compose.yaml"
# E2E_SCALED=true: two php and two app replicas on one Redis cache and one Mercure hub (#85).
[ "${E2E_SCALED:-}" = "true" ] && files="$files -f compose.scaled.yaml"

# Nothing from the caller's environment reaches the stack (a CI job holds the deploy's TRUSTED_HOSTS, GCLOUD_JSON...):
# every name the files read is unset, and --env-file /dev/null keeps out a local .env.
for name in $(cat ../compose.yaml ../compose.prod.yaml compose.yaml compose.scaled.yaml \
  | grep -o '[$][{][A-Z_][A-Z0-9_]*\|^ *[A-Z_][A-Z0-9_]*: *$' | tr -d '${: ' | sort -u); do
  case "$name" in E2E_*|CI) ;; *) unset "$name" ;; esac
done

# Throwaway secrets: this stack only lives for one run.
rand() { openssl rand -hex 24; }
APP_SECRET=$(rand)
NUXT_APP_SECRET=$(rand)
NUXT_CWA_COLLABORATION_SECRET=$(rand)
CADDY_MERCURE_JWT_SECRET=$(rand)
JWT_PASSPHRASE=$(rand)
ADMIN_PASSWORD=$(rand)
POSTGRES_PASSWORD=$(rand)
keydir=$(mktemp -d)
# Derive both keys from a plain one, so nothing has to read the passphrase back.
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$keydir/plain.pem"
openssl pkey -in "$keydir/plain.pem" -pubout -out "$keydir/public.pem"
openssl pkey -in "$keydir/plain.pem" -aes256 -passout "pass:$JWT_PASSPHRASE" -out "$keydir/private.pem"
JWT_SECRET_KEY=$(cat "$keydir/private.pem")
JWT_PUBLIC_KEY=$(cat "$keydir/public.pem")
rm -rf "$keydir"
# The site values compose.prod.yaml requires. https://localhost: the Secure login cookie and the __Secure- Mercure
# cookie need HTTPS, and localhost gets Caddy's internal certificate.
SITE_HOST=localhost
MAILER_DSN=smtp://mailpit:1025
GCLOUD_BUCKET=cwa-e2e
export APP_SECRET NUXT_APP_SECRET NUXT_CWA_COLLABORATION_SECRET CADDY_MERCURE_JWT_SECRET JWT_PASSPHRASE ADMIN_PASSWORD POSTGRES_PASSWORD \
  JWT_SECRET_KEY JWT_PUBLIC_KEY SITE_HOST MAILER_DSN GCLOUD_BUCKET

# One stack per checkout, so two projects' local runs never share or tear down each other's (#178).
project=$(printf '%s' "${COMPOSE_PROJECT_NAME:-cwa-e2e-$(basename "$(cd .. && pwd)")}" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9_-' '-')
tests_container="$project-tests"
# shellcheck disable=SC2086
compose() { docker compose -p "$project" --env-file /dev/null $files "$@"; }
cleanup() {
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "---- php and app logs (last 80 lines each) ----"
    compose logs --tail 80 php app 2>&1 || true
  fi
  if [ "${E2E_KEEP_STACK:-}" = "true" ]; then
    echo "Stack $project left running; admin password: $ADMIN_PASSWORD"
    echo "Stop it with (from the repository root): docker compose -p $project down -v"
  else
    compose --profile tests down -v --remove-orphans >/dev/null 2>&1 || true
  fi
  exit "$status"
}
trap cleanup EXIT

compose pull --quiet --ignore-pull-failures
# The images' healthchecks: php and its database, then Node (#205). Never the tests service, which exits by design.
echo "Starting the stack and waiting for it to be healthy (migrations run on boot)..."
compose up -d --no-build --wait --wait-timeout 300 database gcs mailpit php app

compose exec -T php curl -fs -o /dev/null -X POST -H 'Content-Type: application/json' -d '{"name":"cwa-e2e"}' http://gcs:8000/storage/v1/b
compose exec -T -e SKIP_MERCURE_PUBLISH=true php bin/console doctrine:fixtures:load --no-interaction
compose exec -T php bin/console cwa:api:purge-http-cache --all --quiet

echo "Waiting for the site..."
tries=0
until compose exec -T php curl -fsk -o /dev/null -H 'Accept: text/html' https://localhost/; do
  tries=$((tries + 1))
  if [ "$tries" -gt 60 ]; then echo "The site never answered." >&2; exit 1; fi
  sleep 2
done

# Pages stored then hit, a tag purge drops only its pages, purge-rendered-html drops every page (#207).
if [ -f cache-checks.sh ]; then compose exec -T php sh -s < cache-checks.sh; fi
# Caddy's admin API answers on php's loopback only, so no other container reaches it.
if compose exec -T app wget -q -T 3 -O /dev/null http://php:2019/config/ 2>/dev/null; then
  echo "Caddy's admin API (port 2019) answered from the app container." >&2
  exit 1
fi
echo "  ok: port 2019 unreachable from the app container"
# Admins need two-factor sign-in (#251): the admin sets up an authenticator; the tests get its key and the step it used.
totp=$(compose exec -T -e ADMIN_PASSWORD="$ADMIN_PASSWORD" php sh -s < admin-two-factor.sh)
E2E_ADMIN_TOTP_SECRET=${totp% *} E2E_ADMIN_TOTP_STEP=${totp#* }
export E2E_ADMIN_TOTP_SECRET E2E_ADMIN_TOTP_STEP
# An upload and its WebP variants are served, and still are after php is recreated (#211); skipped without an Image component.
if [ -f media-checks.sh ] && compose exec -T php test -f src/Entity/Image.php; then
  media=$(compose exec -T php sh -s upload < media-checks.sh)
  compose up -d --no-build --no-deps --force-recreate --wait --wait-timeout 300 php
  # shellcheck disable=SC2086
  compose exec -T php sh -s served $media < media-checks.sh
else
  echo "  skipped: media checks (no Image component or no media-checks.sh)"
fi
# The browser tests start cold, as they did before the checks.
compose exec -T php bin/console cwa:api:purge-http-cache --all --quiet

rm -rf playwright-report test-results
compose --profile tests build --quiet tests
set +e
if [ -n "${E2E_ARGS:-}" ]; then
  compose --profile tests run --name "$tests_container" tests node forward.mjs "npx playwright test $E2E_ARGS"
else
  compose --profile tests run --name "$tests_container" tests
fi
tests_status=$?
set -e
docker cp "$tests_container":/e2e/playwright-report ./playwright-report >/dev/null 2>&1 || true
docker cp "$tests_container":/e2e/test-results ./test-results >/dev/null 2>&1 || true
docker rm -f "$tests_container" >/dev/null 2>&1 || true

# A 5xx the UI hid still sends the production error mail (#162).
error_mails=$(compose exec -T php curl -fs 'http://mailpit:8025/api/v1/search?query=to:errors@cwa.test' | sed -n 's/.*"messages_count":\([0-9]*\).*/\1/p')
if [ "${error_mails:-0}" != "0" ]; then
  echo "The API answered with a server error during the run: $error_mails error mail(s). See the php log above or in the stack." >&2
  tests_status=1
fi

# Every stored file stays under GCLOUD_PATH_PREFIX, and the stop-review delete empties it (#166), in either storage.
if [ "${E2E_STORAGE:-local}" = "gcloud" ]; then
  objects() { compose exec -T php curl -fs "http://gcs:8000/storage/v1/b/cwa-e2e/o${1:+?prefix=$1}" | grep -o '"name": *"[^"]*"' | wc -l | tr -d ' '; }
else
  objects() { compose exec -T php sh -c 'find "/app/public/uploads/$1" -type f 2>/dev/null | wc -l' sh "$1" | tr -d ' '; }
fi
outside=$(( $(objects '') - $(objects 'review/e2e/') ))
compose exec -T php sh -c 'exec php bin/console cwa:api:delete-stored-files gcloud --all --only-if-value="$GCLOUD_PATH_PREFIX" --matching="~(^|/)review/[^/]+/\$~"'
left=$(objects '')
if [ "$outside" != "0" ] || [ "$left" != "0" ]; then
  echo "Storage prefix: $outside file(s) outside review/e2e/, $left left after delete-stored-files." >&2
  tests_status=1
fi
exit "$tests_status"
