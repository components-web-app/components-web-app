#!/bin/sh
# Regression test: a deploy never gives the admin user or the in-cluster PostgreSQL a public default password. A CI
# variable wins, else the live Secret's value is kept, else a new one is generated; a live database whose password can't
# be read stops the deploy rather than getting a new one. Usage (repository root): bin/test/deploy-passwords.sh
set -eu

[ -f bin/devops/k8s.sh ] || { echo "Run from the repository root." >&2; exit 2; }
# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh (function delete()), so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then shell="busybox ash"; else shell=bash; fi

$shell -c '
  . ./bin/devops/k8s.sh
  failures=0
  ok() { echo "ok: $1"; }
  bad() { echo "FAILED: $1" >&2; failures=$((failures + 1)); }
  # The live cluster: LIVE_ADMIN and LIVE_PG are the Secrets'"'"' values (unset: no Secret); STS is the StatefulSet.
  kubectl() {
    case "$*" in
      "get secret rel-cwa "*) [ -n "${LIVE_ADMIN:-}" ] || return 1; printf "%s" "$LIVE_ADMIN" | base64 ;;
      "get secret rel-postgresql "*) [ -n "${LIVE_PG:-}" ] || return 1; printf "%s" "$LIVE_PG" | base64 ;;
      "get statefulset rel-postgresql "*)
        case "${STS:-notfound}" in
          exists) echo statefulset.apps/rel-postgresql ;;
          notfound) echo "Error from server (NotFound): statefulsets.apps \"rel-postgresql\" not found" >&2; return 1 ;;
          *) echo "Error from server (Forbidden): cannot get statefulsets" >&2; return 1 ;;
        esac ;;
      *) return 1 ;;
    esac
  }
  cwa_fullname() { echo "$1-cwa"; }
  KUBE_NAMESPACE=ns
  run() { ( unset ADMIN_PASSWORD POSTGRES_PASSWORD LIVE_ADMIN LIVE_PG STS CWA_CI_POSTGRES_ENABLED; eval "$1"; deploy_passwords rel >/dev/null 2>&1 && echo "status=0 admin=$ADMIN_PASSWORD pg=${POSTGRES_PASSWORD:-}" || echo "status=1" ); }

  out=$(run "ADMIN_PASSWORD=from-ci POSTGRES_PASSWORD=pg-ci")
  [ "$out" = "status=0 admin=from-ci pg=pg-ci" ] && ok "CI values win" || bad "CI values: $out"
  out=$(run "LIVE_ADMIN=live-admin LIVE_PG=live-pg")
  [ "$out" = "status=0 admin=live-admin pg=live-pg" ] && ok "live values are kept" || bad "live values: $out"
  out=$(run "LIVE_ADMIN=admin LIVE_PG=live-pg")
  case "$out" in "status=0 admin=admin "*) bad "the old admin default was kept: $out" ;; "status=0 admin="????????????????????????????????" pg=live-pg") ok "the old admin default is replaced" ;; *) bad "old admin default: $out" ;; esac
  out=$(run "STS=notfound")
  case "$out" in "status=0 admin="????????????????????????????????" pg="????????????????????????????????) ok "a new site gets new passwords" ;; *) bad "new site: $out" ;; esac
  out=$(run "LIVE_ADMIN=a STS=exists")
  [ "$out" = "status=1" ] && ok "an existing database whose password can'"'"'t be read stops the deploy" || bad "unreadable live database: $out"
  out=$(run "LIVE_ADMIN=a STS=forbidden")
  [ "$out" = "status=1" ] && ok "a failed StatefulSet check stops the deploy" || bad "forbidden check: $out"
  out=$(run "LIVE_ADMIN=a CWA_CI_POSTGRES_ENABLED=false")
  [ "$out" = "status=0 admin=a pg=" ] && ok "an external database needs no PostgreSQL password" || bad "external database: $out"
  out=$(run "LIVE_ADMIN=a LIVE_PG=!ChangeMe!")
  [ "$out" = "status=0 admin=a pg=!ChangeMe!" ] && ok "a live default database password is kept (changing it would restart the database)" || bad "live default: $out"
  warn=$( ( LIVE_ADMIN=a LIVE_PG="!ChangeMe!"; unset ADMIN_PASSWORD POSTGRES_PASSWORD; deploy_passwords rel 2>&1 >/dev/null ) )
  case "$warn" in *"public default password"*) ok "...with a warning" ;; *) bad "no warning for the default database password" ;; esac
  printed=$( ( LIVE_ADMIN=live-admin LIVE_PG=live-pg; unset ADMIN_PASSWORD POSTGRES_PASSWORD; deploy_passwords rel 2>&1 ) )
  case "$printed" in *live-admin*|*live-pg*) bad "a password was printed" ;; *) ok "no password is printed" ;; esac
  [ "$failures" -eq 0 ]
' 2>&1 | tee /dev/stderr | grep -q FAILED && { echo "Deploy password checks failed." >&2; exit 1; }
echo "Deploy password checks passed."
