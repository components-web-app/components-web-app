#!/bin/sh
# Test: media credentials are Workload Identity (CWA_CI_GCLOUD_SERVICE_ACCOUNT) or a key (GCLOUD_JSON), never both, and
# the account is a Google service account's email. Usage (repository root): bin/test/media-credentials.sh
set -eu

[ -f bin/devops/k8s.sh ] || { echo "Run from the repository root." >&2; exit 2; }
# GitLab deploys source k8s.sh in busybox ash; it isn't POSIX sh (function delete()), so dash can't.
if command -v busybox >/dev/null 2>&1 && busybox ash -c : 2>/dev/null; then shell="busybox ash"; else shell=bash; fi

$shell -s <<'TEST' 2>&1 | tee /dev/stderr | grep -q FAILED && { echo "Media credential checks failed." >&2; exit 1; }
. ./bin/devops/k8s.sh
failures=0
t() {
  if ( unset CWA_CI_GCLOUD_SERVICE_ACCOUNT GCLOUD_JSON; eval "$2"; gcloud_credentials >/dev/null 2>&1 ); then got=deploys; else got=stops; fi
  if [ "$got" = "$1" ]; then echo "ok: $3 $got"; else echo "FAILED: $3 $got" >&2; failures=$((failures + 1)); fi
}
t deploys 'GCLOUD_JSON={\"type\":\"service_account\"}' "a key alone"
t deploys 'CWA_CI_GCLOUD_SERVICE_ACCOUNT=media@site-1.iam.gserviceaccount.com' "Workload Identity alone"
t deploys 'CWA_CI_GCLOUD_SERVICE_ACCOUNT=media@site-1.iam.gserviceaccount.com GCLOUD_JSON={}' "Workload Identity with the empty default key"
t stops 'CWA_CI_GCLOUD_SERVICE_ACCOUNT=media@site-1.iam.gserviceaccount.com GCLOUD_JSON={\"type\":\"service_account\"}' "both"
t stops 'CWA_CI_GCLOUD_SERVICE_ACCOUNT=someone@example.com' "a personal account"
t stops 'CWA_CI_GCLOUD_SERVICE_ACCOUNT="a b@site-1.iam.gserviceaccount.com"' "an account with a space"
[ "$failures" -eq 0 ]
TEST
echo "Media credential checks passed."
