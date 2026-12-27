#!/bin/sh
# Regression test (#85): k8s.sh's check_api_scaling allows more than one API or Nuxt pod only in scaled mode, by every route,
# and refuses settings scaled mode can't use; scaled mode prints the database connections it may need (#193). A setting the chart ignores (replicaCount under the autoscaler) is allowed (#184). Usage (repository root): bin/test/api-scaling-config.sh [k8s.sh]
set -eu

K8S="${1:-bin/devops/k8s.sh}"
[ -f "$K8S" ] || { echo "No $K8S." >&2; exit 2; }

# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh (function delete()), so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then
  K8S_SHELL="busybox ash"
elif command -v bash >/dev/null 2>&1; then
  K8S_SHELL=bash
else
  echo "Needs busybox ash or bash to source $K8S." >&2
  exit 2
fi
echo "Sourcing $K8S with $K8S_SHELL."

# track | settings | expected: ok:<API min>-<API max>-<redis Mi>-<Nuxt min>-<Nuxt max>, or refused:<part of the message> | optional: part of the
# output, or !part for output that mustn't appear (the database connections line, #193)
CASES='
stable||ok:1-1-256-1-1
stable|CWA_CI_API_AUTOSCALE_MAX=2|refused:needs scaled mode: set CWA_CI_API_SCALED_PRODUCTION=true
stable|CWA_CI_API_AUTOSCALE_MIN=2|refused:needs scaled mode
stable|CWA_CI_API_AUTOSCALE=false CWA_CI_API_REPLICA_COUNT=2|refused:needs scaled mode
stable|CWA_CI_API_REPLICA_COUNT=2|ok:1-1-256-1-1
stable|CWA_CI_API_AUTOSCALE=false CWA_CI_API_AUTOSCALE_MAX=3|ok:1-3-256-1-1
stable|CWA_CI_API_AUTOSCALE=False CWA_CI_API_REPLICA_COUNT=2|refused:CWA_CI_API_REPLICA_COUNT 2
stable|CWA_CI_API_AUTOSCALE=False CWA_CI_API_AUTOSCALE_MAX=2|refused:autoscaler min 1, max 2
staging|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE_MAX=3|refused:set CWA_CI_API_SCALED_STAGING=true
canary|CWA_CI_API_SCALED_PRODUCTION=true|ok:1-1-256-1-1
stable|CWA_CI_API_SCALED_PRODUCTION=TRUE CWA_CI_API_AUTOSCALE_MAX=2|refused:needs scaled mode
stable|CWA_CI_API_SCALED_PRODUCTION=true|ok:2-3-256-2-6
staging|CWA_CI_API_SCALED_STAGING=true|ok:2-3-256-1-2
canary|CWA_CI_API_SCALED_CANARY=true CWA_CI_API_AUTOSCALE_MIN=1 CWA_CI_API_AUTOSCALE_MAX=2|ok:1-2-256-1-6
review|CWA_CI_API_SCALED_REVIEW=true CWA_CI_API_REDIS_MEMORY=512Mi|ok:2-3-512-1-2
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_REDIS_MEMORY=1Gi|ok:2-3-1024-2-6
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_REDIS_MEMORY=512MB|refused:CWA_CI_API_REDIS_MEMORY
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE_MIN=4 CWA_CI_API_AUTOSCALE_MAX=3|refused:no more than its max
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE_MIN=0|refused:at least 1
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE=false|refused:runs the API under its autoscaler
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_RESET_DATABASE=true|refused:drop the schema
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_API_CADDY_CACHE_STORAGE=otter|refused:the store is this release
stable|CWA_API_CADDY_CACHE_STORAGE=redis|refused:use scaled mode
stable|CWA_CI_API_AUTOSCALE_MAX=two|refused:whole numbers
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_WARM_SURGE=2 CWA_CI_API_WARM_CONCURRENCY=6|ok:2-3-256-2-6
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_WARM_SURGE=two|refused:CWA_CI_API_WARM_SURGE and CWA_CI_API_WARM_CONCURRENCY
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_WARM_CONCURRENCY=0|refused:requests per API pod
stable|CWA_CI_API_SCALED_PRODUCTION=true|ok:2-3-256-2-6|up to 25 (5 API pods x 4 workers + 5) of the in-cluster PostgreSQL
stable|CWA_CI_API_SCALED_PRODUCTION=true|ok:2-3-256-2-6|!WARNING
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_WARM_SURGE=6 CWA_CI_API_WORKERS=2|ok:2-3-256-2-6|up to 21 (8 API pods x 2 workers + 5)
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE_MAX=20 CWA_CI_API_WORKERS=8|ok:2-20-256-2-6|WARNING: up to 181 database connections
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_API_AUTOSCALE_MAX=30 CWA_CI_POSTGRES_ENABLED=false|ok:2-30-256-2-6|up to 133 (32 API pods x 4 workers + 5); check the external database
stable|CWA_CI_API_AUTOSCALE_MAX=1|ok:1-1-256-1-1|!Database connections
stable|CWA_CI_PWA_AUTOSCALE_MIN=2|refused:more than one Nuxt pod (autoscaler min 2, max 1) needs scaled mode
stable|CWA_CI_PWA_AUTOSCALE_MAX=6|refused:needs scaled mode for live co-editing
review|CWA_CI_PWA_AUTOSCALE=false CWA_CI_PWA_REPLICA_COUNT=2|refused:set CWA_CI_API_SCALED_REVIEW=true
stable|CWA_CI_PWA_REPLICA_COUNT=2|ok:1-1-256-1-1
stable|CWA_CI_PWA_AUTOSCALE=false CWA_CI_PWA_AUTOSCALE_MAX=3|ok:1-1-256-1-3
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_PWA_AUTOSCALE_MIN=3 CWA_CI_PWA_AUTOSCALE_MAX=8|ok:2-3-256-3-8|and 3 to 8 Nuxt pods
stable|CWA_CI_API_SCALED_PRODUCTION=true CWA_CI_PWA_AUTOSCALE_MIN=7|refused:the Nuxt autoscaler
stable|CWA_CI_PWA_AUTOSCALE_MAX=six|refused:CWA_CI_PWA_AUTOSCALE_MIN, _MAX and CWA_CI_PWA_REPLICA_COUNT must be whole numbers
'

# Every name the cases set, cleared first so a project's own CI variables can't leak into a case.
NAMES='CWA_CI_API_SCALED_PRODUCTION CWA_CI_API_SCALED_STAGING CWA_CI_API_SCALED_CANARY CWA_CI_API_SCALED_REVIEW
CWA_CI_API_AUTOSCALE CWA_CI_API_AUTOSCALE_MIN CWA_CI_API_AUTOSCALE_MAX CWA_CI_API_REPLICA_COUNT CWA_CI_API_REDIS_MEMORY
CWA_CI_RESET_DATABASE CWA_API_CADDY_CACHE_STORAGE CWA_CI_API_WARM_SURGE CWA_CI_API_WARM_CONCURRENCY CWA_CI_API_WORKERS
CWA_CI_POSTGRES_ENABLED GITHUB_ACTIONS CWA_CI_PWA_AUTOSCALE CWA_CI_PWA_AUTOSCALE_MIN CWA_CI_PWA_AUTOSCALE_MAX
CWA_CI_PWA_REPLICA_COUNT'

result() {
  $K8S_SHELL -c '
    unset $3
    for setting in $2; do export "$setting"; done
    . "$1" >/dev/null
    err=$(mktemp)
    if check_api_scaling "$4" >"$5" 2>"$err"; then
      printf "ok:%s-%s-%s-%s-%s" "$API_AUTOSCALE_MIN" "$API_AUTOSCALE_MAX" "$API_REDIS_MEMORY_MIB" "$PWA_AUTOSCALE_MIN" "$PWA_AUTOSCALE_MAX"
    else
      printf "refused:"; tr "\n" " " <"$err"
    fi
    rm -f "$err"' k8s "$K8S" "$2" "$NAMES" "$1" "$OUT"
}

OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT
failures=0
count=0
while IFS='|' read -r track settings expected output; do
  [ -n "$track" ] || continue
  count=$((count + 1))
  : >"$OUT"
  got=$(result "$track" "$settings")
  case "$output" in
    '') ;;
    !*) if grep -qF -- "${output#!}" "$OUT"; then got="$got (output says: ${output#!})"; fi ;;
    *) grep -qF -- "$output" "$OUT" || got="$got (output lacks: $output)" ;;
  esac
  case "$expected" in
    ok:*) [ "$got" = "$expected" ] && continue ;;
    refused:*) case "$got" in refused:*"${expected#refused:}"*) continue ;; esac ;;
  esac
  failures=$((failures + 1))
  echo "FAIL: $track [$settings]" >&2
  echo "  expected: $expected" >&2
  echo "  got:      $got" >&2
done <<EOF
$CASES
EOF

if [ "$failures" -ne 0 ]; then
  echo "$failures of $count cases failed." >&2
  exit 1
fi
echo "All $count cases passed."
