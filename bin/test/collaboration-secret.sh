#!/bin/sh
# Regression test: k8s.sh's deploy_collaboration_secret keeps NUXT_CWA_COLLABORATION_SECRET across deploys (a CI variable,
# else the release's deployed one, else a new one of at least 32 characters) and refuses one shorter than 32.
# Usage (repository root): bin/test/collaboration-secret.sh [k8s.sh]
set -eu

K8S="${1:-bin/devops/k8s.sh}"
[ -f "$K8S" ] || { echo "No $K8S." >&2; exit 2; }
# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh, so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then K8S_SHELL="busybox ash"
elif command -v bash >/dev/null 2>&1; then K8S_SHELL=bash
else echo "Needs busybox ash or bash to source $K8S." >&2; exit 2; fi

# $1: the CI variable ("<unset>" for none), $2: the deployed value (empty for none). Prints ok:<value> or refused.
run() {
  DEPLOYED="$2" $K8S_SHELL -c '
    . "$1" >/dev/null
    # The live Secret, as kubectl would read it: only rel-cwa-pwa-env holds the value.
    deployed_value() { [ "$1" = rel-cwa-pwa-env ] && [ "$2" = NUXT_CWA_COLLABORATION_SECRET ] && printf "%s" "$DEPLOYED"; return 0; }
    unset NUXT_CWA_COLLABORATION_SECRET
    [ "$2" = "<unset>" ] || export NUXT_CWA_COLLABORATION_SECRET="$2"
    if deploy_collaboration_secret rel-cwa >/dev/null 2>&1; then printf "ok:%s" "$NUXT_CWA_COLLABORATION_SECRET"; else printf refused; fi
  ' k8s "$K8S" "$1"
}

failures=0
check() { [ "$2" = "$3" ] || { failures=$((failures + 1)); echo "FAIL ($1): expected $3, got $2" >&2; }; }
long=0123456789abcdef0123456789abcdef-ci
kept=0123456789abcdef0123456789abcdef-deployed

check ci-variable "$(run "$long" "$kept")" "ok:$long"
check deployed "$(run '<unset>' "$kept")" "ok:$kept"
check empty-ci-uses-deployed "$(run '' "$kept")" "ok:$kept"
check short-ci "$(run short "$kept")" refused
check short-deployed "$(run '<unset>' short)" refused
new=$(run '<unset>' '')
case "$new" in
  ok:*) [ "${#new}" -ge 67 ] || check generated "$new" "ok:<64 characters>" ;;
  *) check generated "$new" "ok:<64 characters>" ;;
esac
second=$(run '<unset>' '')
[ "$new" != "$second" ] || check generated-twice same different

[ "$failures" -eq 0 ] && echo "OK: the collaboration secret is kept across deploys, and generated only when unset"
exit "$failures"
