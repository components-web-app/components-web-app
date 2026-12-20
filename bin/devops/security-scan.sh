#!/bin/sh
# Static security scan of the project's code with Semgrep (#269): Semgrep's free PHP, secrets and GitHub Actions rules, plus .semgrep/.
# Run it locally with: sh bin/devops/security-scan.sh (needs Docker). Exits 1 on a finding, 2 when the scan itself couldn't run.
# Not a problem? Put a comment with "nosemgrep: <rule>" and the reason on that line or the one above.
set -u
cd "$(dirname "$0")/../.." || exit 2

# Keep the version and digest the same as the security scan job's image in .gitlab-ci.yml.
IMAGE=semgrep/semgrep:1.189.0@sha256:2408c330d17e5454690bb878ecbe48161ca20dca131c763128f0dc4b01e27d40

if ! command -v semgrep >/dev/null 2>&1; then
	exec docker run --rm -v "$PWD:/src:ro" -w /src "$IMAGE" sh bin/devops/security-scan.sh
fi

report=$(mktemp -d)
# The checkout can belong to another user than the container's.
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0="$PWD"
# With no answer from semgrep.dev, Semgrep retries for minutes. macOS has no timeout command.
limit=
command -v timeout >/dev/null 2>&1 && limit="timeout -k 10 300"
$limit semgrep scan --metrics=off --disable-version-check --quiet --severity ERROR \
	--config p/php --config p/secrets --config p/github-actions --config .semgrep \
	--json --output "$report/semgrep.json" . || { echo "Semgrep couldn't run (are its rules on semgrep.dev reachable?)"; exit 2; }

# Never prints the matched code: for a secret, that would put it in the job log.
python3 - "$report/semgrep.json" <<'PY'
import json, sys
report = json.load(open(sys.argv[1]))
scanned = report['paths']['scanned']
for error in report['errors']:
    if error.get('level') == 'error':
        print('Semgrep error:', error.get('type'))
# A missing rule set or a wrong folder otherwise passes as "0 findings".
if not any(path.endswith('.php') for path in scanned):
    print(f'Semgrep read no PHP files ({len(scanned)} files in all), so this scan proves nothing.')
    sys.exit(2)
for finding in report['results']:
    rule = finding['check_id'].split('.')[-1]
    print(f"{finding['path']}:{finding['start']['line']}  {rule}")
    print('    ' + (finding['extra']['message'] if rule.startswith('cwa-') else finding['extra'].get('metadata', {}).get('source', '')))
print(f"{len(report['results'])} serious findings in {len(scanned)} files.")
sys.exit(1 if report['results'] else 0)
PY
