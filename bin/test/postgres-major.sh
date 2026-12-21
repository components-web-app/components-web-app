#!/bin/sh
# Test: check_postgres_major stops a deploy that would start another PostgreSQL major on the live in-cluster database,
# and nothing else. Usage (repository root): bin/test/postgres-major.sh
set -eu

[ -f bin/devops/k8s.sh ] || { echo "Run from the repository root." >&2; exit 2; }
# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh (function delete()), so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then shell="busybox ash"; else shell=bash; fi

$shell -s <<'EOF'
. ./bin/devops/k8s.sh
KUBE_NAMESPACE=ns
failures=0
# LIVE: the live StatefulSet's image and volume names; DENIED: kubectl fails.
kubectl() {
  [ -z "${DENIED:-}" ] || { echo "Forbidden"; return 1; }
  case "$*" in "get statefulset rel-postgresql -n ns "*) printf '%s' "${LIVE:-}" ;; *) return 1 ;; esac
}
# check <name> <want pass|stop> <settings> [text the message must hold]
check() {
  out=$( (unset LIVE DENIED CWA_CI_POSTGRES_IMAGE_TAG CWA_CI_POSTGRES_ENABLED; eval "$3"; check_postgres_major rel) 2>&1) && got=pass || got=stop
  case "$out" in *"${4:-}"*) ;; *) got="$got, without '$4'" ;; esac
  if [ "$got" = "$2" ]; then echo "ok: $1"; else echo "FAILED: $1: $got: $out" >&2; failures=$((failures + 1)); fi
}
check "a first deploy passes" pass "CWA_CI_POSTGRES_IMAGE_TAG=17-alpine"
check "the same major passes" pass "LIVE='postgres:18-alpine data'"
check "a minor update passes" pass "CWA_CI_POSTGRES_IMAGE_TAG=18.2-alpine LIVE='postgres:18.1-alpine@sha256:aa data'"
check "a newer major on a volume stops" stop "CWA_CI_POSTGRES_IMAGE_TAG=19-alpine LIVE='postgres:18-alpine@sha256:aa data'" "delete pvc data-rel-postgresql-0"
check "an older major on a volume stops" stop "CWA_CI_POSTGRES_IMAGE_TAG=17-alpine LIVE='postgres:18-alpine data'"
check "the default tag over an older live major stops" stop "LIVE='postgres:17-alpine data'"
check "another major without a volume stops" stop "CWA_CI_POSTGRES_IMAGE_TAG=19-alpine LIVE='postgres:18-alpine '" "would start empty"
check "a registry port isn't a version" pass "LIVE='registry.example:5000/postgres:18-alpine data'"
check "a tag without a version isn't judged" pass "CWA_CI_POSTGRES_IMAGE_TAG=alpine LIVE='postgres:18-alpine data'"
check "an external database passes" pass "CWA_CI_POSTGRES_ENABLED=false CWA_CI_POSTGRES_IMAGE_TAG=19-alpine LIVE='postgres:18-alpine data'"
check "an unreadable StatefulSet only warns" pass "DENIED=1" "Warning"
[ "$failures" -eq 0 ]
EOF
echo "PostgreSQL major version checks passed."
