#!/bin/sh
# Test: patch runs (CWA_CI_PATCH_RUN). Only production's own commit runs; builds pull fresh bases with no cache and php's
# base from source; PostgreSQL and Redis move to their tag's current digest only in a patch run (never a volume-less
# database), and Docker Hub never gets the CI registry's login. Usage (repository root): bin/test/patch-run.sh
set -eu

[ -f bin/devops/k8s.sh ] || { echo "Run from the repository root." >&2; exit 2; }
# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh (function delete()), so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then shell="busybox ash"; else shell=bash; fi
log=$(mktemp)
trap 'rm -f "$log"' EXIT

CURL_LOG="$log" $shell -s <<'EOF' 2>&1 | tee /dev/stderr | grep -q FAILED && { echo "Patch run checks failed." >&2; exit 1; }
failures=0
ok() { echo "ok: $1"; }
bad() { echo "FAILED: $1" >&2; failures=$((failures + 1)); }

# setup.sh's guard, in a shell of its own as each job is.
guard() { ( unset CWA_CI_PATCH_RUN CWA_CI_PATCH_EXPECTED_SHA; eval "$1"; CI_COMMIT_SHA=abc123; . ./bin/devops/setup.sh >/dev/null 2>&1 ) && echo pass || echo stop; }
[ "$(guard 'CWA_CI_PATCH_RUN=true CWA_CI_PATCH_EXPECTED_SHA=abc123')" = pass ] && ok "production's commit runs" || bad "the expected commit was stopped"
[ "$(guard 'CWA_CI_PATCH_RUN=true CWA_CI_PATCH_EXPECTED_SHA=def456')" = stop ] && ok "another commit stops" || bad "another commit ran"
[ "$(guard 'CWA_CI_PATCH_RUN=true')" = stop ] && ok "no expected commit stops" || bad "a patch run without an expected commit ran"
[ "$(guard 'CWA_CI_PATCH_EXPECTED_SHA=def456')" = pass ] && ok "not a patch run: no check" || bad "a normal pipeline was stopped"

. ./bin/devops/k8s.sh
KUBE_NAMESPACE=ns
cwa_fullname() { echo "$1-cwa"; }
api_scaled() { [ "${SCALED:-false}" = true ]; }
# Docker Hub: an anonymous challenge, a token, and the tag's digest. Every call is logged.
curl() {
  echo "curl $*" >> "$CURL_LOG"
  case "$*" in
    *"/v2/ "*|*"/v2/") printf 'HTTP/1.1 401\r\nWww-Authenticate: Bearer realm="https://auth.test/token",service="registry.test"\r\n\r\n' ;;
    *auth.test/token*) echo '{"token":"anon"}' ;;
    *manifests/18-alpine*) printf 'HTTP/1.1 200\r\nDocker-Content-Digest: sha256:00000000000000000000000000000000000000000000000000000000000000aa\r\n\r\n' ;;
    *manifests/8.10.2*) printf 'HTTP/1.1 200\r\nDocker-Content-Digest: sha256:00000000000000000000000000000000000000000000000000000000000000bb\r\n\r\n' ;;
    *) return 22 ;;
  esac
}
# LIVE_PG: the live StatefulSet's image and volume names; LIVE_REDIS: the live Redis image.
kubectl() {
  case "$*" in
    "get statefulset rel-postgresql "*) [ -n "${LIVE_PG:-}" ] || return 1; printf '%s' "$LIVE_PG" ;;
    "get deployment rel-cwa-redis "*) [ -n "${LIVE_REDIS:-}" ] || return 1; printf '%s' "$LIVE_REDIS" ;;
    *) return 1 ;;
  esac
}
NEW_PG=sha256:00000000000000000000000000000000000000000000000000000000000000aa
OLD_PG=sha256:0000000000000000000000000000000000000000000000000000000000000011
run() { ( unset CWA_CI_PATCH_RUN LIVE_PG LIVE_REDIS SCALED CWA_CI_POSTGRES_ENABLED; eval "$1"; service_images rel stable >/dev/null 2>&1; echo "pg=$POSTGRES_IMAGE_DIGEST redis=$REDIS_IMAGE" ); }

[ "$(run "LIVE_PG='postgres:18-alpine@$OLD_PG data'")" = "pg=$OLD_PG redis=" ] && ok "a normal deploy keeps the live digest" || bad "normal deploy, live digest: $(run "LIVE_PG='postgres:18-alpine@$OLD_PG data'")"
[ "$(run "LIVE_PG='postgres:18-alpine data'")" = "pg= redis=" ] && ok "a normal deploy keeps a plain tag" || bad "normal deploy, plain tag"
[ "$(run "LIVE_PG='postgres:17-alpine@$OLD_PG data'")" = "pg= redis=" ] && ok "another tag's live digest isn't kept" || bad "another tag's digest was kept"
[ "$(run "CWA_CI_PATCH_RUN=true LIVE_PG='postgres:18-alpine@$OLD_PG data'")" = "pg=$NEW_PG redis=" ] && ok "a patch run pins the current digest" || bad "patch run, persisted database"
[ "$(run "CWA_CI_PATCH_RUN=true")" = "pg=$NEW_PG redis=" ] && ok "a patch run's first deploy pins it" || bad "patch run, first deploy"
[ "$(run "CWA_CI_PATCH_RUN=true LIVE_PG='postgres:18-alpine@$OLD_PG '")" = "pg=$OLD_PG redis=" ] && ok "a database without a volume keeps its image" || bad "patch run restarted a volume-less database"
[ "$(run "CWA_CI_PATCH_RUN=true CWA_CI_POSTGRES_ENABLED=false")" = "pg= redis=" ] && ok "an external database is left alone" || bad "external database"
[ "$(run "CWA_CI_PATCH_RUN=true CWA_CI_POSTGRES_ENABLED=false SCALED=true")" = "pg= redis=redis:8.10.2@sha256:00000000000000000000000000000000000000000000000000000000000000bb" ] && ok "a patch run pins Redis in scaled mode" || bad "patch run, Redis"
[ "$(run "CWA_CI_POSTGRES_ENABLED=false SCALED=true LIVE_REDIS=redis:8.10.2@$OLD_PG")" = "pg= redis=redis:8.10.2@$OLD_PG" ] && ok "a normal deploy keeps Redis's live digest" || bad "normal deploy, Redis"

: > "$CURL_LOG"
( CI_REGISTRY_USER=ci-user CI_REGISTRY_PASSWORD=ci-secret; public_image_digest postgres 18-alpine >/dev/null )
if grep -q "ci-secret\|ci-user" "$CURL_LOG"; then bad "the CI registry login was sent to Docker Hub"; else ok "Docker Hub is asked anonymously"; fi
grep -q "library/postgres" "$CURL_LOG" && ok "official images are under library/" || bad "no library/ path"

[ "$( (CWA_CI_PATCH_RUN=true; patch_build_args) )" = "--pull --no-cache" ] && ok "patch builds pull and skip the cache" || bad "patch build args"
[ -z "$( (unset CWA_CI_PATCH_RUN; patch_build_args) )" ] && ok "normal builds keep the cache" || bad "normal build args"
[ "$( (CWA_CI_PATCH_RUN=true; unset CWA_CI_PHP_BASE_IMAGE CWA_CI_PHP_IMAGE_FROM_SOURCE; CI_PROJECT_PATH=site/x; php_base_build_args) )" = "--build-arg CWA_PHP_BASE=cwa_php_base" ] && ok "a patch run builds php's base from source" || bad "patch php base"
[ "$( (CWA_CI_PATCH_RUN=true CWA_CI_PHP_BASE_IMAGE=ghcr.io/x/base:1-r20261214; CI_PROJECT_PATH=site/x; php_base_build_args) )" = "--build-arg CWA_PHP_BASE=ghcr.io/x/base:1-r20261214" ] && ok "...unless CWA_CI_PHP_BASE_IMAGE names one" || bad "patch php base image"
[ -z "$( (unset CWA_CI_PATCH_RUN CWA_CI_PHP_BASE_IMAGE CWA_CI_PHP_IMAGE_FROM_SOURCE; CI_PROJECT_PATH=site/x; php_base_build_args) )" ] && ok "a normal downstream build pulls the release's base" || bad "normal php base"
( CWA_CI_PATCH_RUN=true; reuse_image PHP repo inputs >/dev/null ) && bad "a patch run reused an image" || ok "a patch run always builds"
[ "$failures" -eq 0 ]
EOF
echo "Patch run checks passed."
