#!/bin/sh
# Dependency audit: every lockfile in the project checked for known security advisories, with composer audit (composer.lock),
# pnpm audit (pnpm-lock.yaml) and npm audit (package-lock.json). Dev dependencies count: they run in builds and CI.
# Run it locally with: sh bin/devops/dependency-audit.sh [php|js] (both with no argument; needs Docker).
# Exits 1 on an advisory, 2 when an audit couldn't run (no answer from Packagist or the npm registry).
# Accepting an advisory you can't fix yet: add it, with the reason and the fix it waits on, to config.audit.ignore in that
# composer.json, or auditConfig.ignoreGhsas in that pnpm-workspace.yaml. npm has no ignore list: use overrides in package.json.
set -u
cd "$(dirname "$0")/../.." || exit 2
# Keep these the same as the dependency audit jobs' images in .gitlab-ci.yml.
COMPOSER_IMAGE=composer:2.11.2@sha256:cd3a90dc5624c59a2f9ddf80dad08569f06416db31de519024f249d63bca554b
NODE_IMAGE=node:26-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33

mode=${1:-all}
case "$mode" in
	php | js) ;;
	all)
		sh bin/devops/dependency-audit.sh php; php=$?
		sh bin/devops/dependency-audit.sh js; js=$?
		# An advisory outranks an audit that couldn't run.
		for code in 1 2; do [ "$php" = "$code" ] || [ "$js" = "$code" ] && exit "$code"; done
		exit 0 ;;
	*) echo "Usage: sh bin/devops/dependency-audit.sh [php|js]"; exit 2 ;;
esac

# The CI jobs run in these images already (CWA_AUDIT_IN_IMAGE). Anywhere else, the same pinned image runs it, so local
# results match CI's whatever composer, node or pnpm is installed.
if [ "${CWA_AUDIT_IN_IMAGE:-}" != "true" ]; then
	image=$NODE_IMAGE
	[ "$mode" = php ] && image=$COMPOSER_IMAGE
	exec docker run --rm -e CWA_AUDIT_IN_IMAGE=true -v "$PWD:/src:ro" -w /src "$image" sh bin/devops/dependency-audit.sh "$mode"
fi

lockfiles() {
	find . \( -name node_modules -o -name vendor -o -name .git \) -prune -o -type f -name "$1" -print | sort
}

work=$(mktemp -d)
found=0
failed=0
audited=0

if [ "$mode" = php ]; then
	for lock in $(lockfiles composer.lock); do
		dir=$(dirname "$lock")
		audited=$((audited + 1))
		# Abandoned packages are reported, not failed: that is a maintenance matter, not an advisory.
		(cd "$dir" && composer audit --locked --no-interaction --format=json --abandoned=report) >"$work/out.json" 2>"$work/err.txt"
		php -r '
			$report = json_decode(file_get_contents($argv[1]), true);
			if (!is_array($report) || !array_key_exists("advisories", $report)) exit(2);
			$count = 0;
			foreach ($report["advisories"] as $package => $advisories) {
				foreach ($advisories as $a) {
					$count++;
					printf("  %s  %s (%s)\n    %s\n", $package, $a["title"] ?? "", $a["severity"] ?? "no severity", $a["link"] ?? ($a["advisoryId"] ?? ""));
				}
			}
			foreach ($report["abandoned"] ?? [] as $package => $replacement) printf("  Abandoned (not failing): %s%s\n", $package, $replacement ? ", use $replacement" : "");
			printf("%s: %d advisories.\n", $argv[2], $count);
			exit($count ? 1 : 0);
		' "$work/out.json" "$lock"
		case $? in
			0) ;;
			1) found=1 ;;
			*) failed=1; echo "$lock: composer audit couldn't run:"; tail -n 5 "$work/err.txt" ;;
		esac
	done
else
	for lock in $(lockfiles pnpm-lock.yaml) $(lockfiles package-lock.json); do
		dir=$(dirname "$lock")
		audited=$((audited + 1))
		if [ "$(basename "$lock")" = pnpm-lock.yaml ]; then
			# The pnpm that wrote the lockfile: its package.json's packageManager, else the app's.
			version=$(node -e '
				for (const f of process.argv.slice(1)) {
					try { const m = /^pnpm@([^+]+)/.exec(require(f).packageManager || ""); if (m) { console.log(m[1]); break } } catch {}
				}' "$PWD/$dir/package.json" "$PWD/app/package.json")
			pnpm="$work/pnpm-${version:-latest}/bin/pnpm"
			[ -x "$pnpm" ] || npm install --global --silent --prefix "$work/pnpm-${version:-latest}" "pnpm@${version:-latest}" >"$work/err.txt" 2>&1 \
				|| { failed=1; echo "$lock: pnpm ${version:-latest} couldn't be installed:"; tail -n 5 "$work/err.txt"; continue; }
			(cd "$dir" && "$pnpm" audit --json) >"$work/out.json" 2>"$work/err.txt"
		else
			(cd "$dir" && npm audit --package-lock-only --json) >"$work/out.json" 2>"$work/err.txt"
		fi
		node -e '
			const [file, lock] = process.argv.slice(1)
			let report
			try { report = JSON.parse(require("fs").readFileSync(file, "utf8")) } catch { process.exit(2) }
			if (!report || report.error || !report.metadata) process.exit(2)
			const lines = []
			// pnpm: advisories by id. npm: vulnerabilities by package, each "via" an advisory or another package.
			for (const a of Object.values(report.advisories || {}))
				lines.push(`  ${a.module_name} ${a.vulnerable_versions}  ${a.title} (${a.severity})\n    ${a.url}`)
			for (const [name, v] of Object.entries(report.vulnerabilities || {}))
				for (const via of v.via || []) if (typeof via === "object")
					lines.push(`  ${name} ${via.range}  ${via.title} (${via.severity})\n    ${via.url}`)
			if (lines.length) console.log(lines.join("\n"))
			console.log(`${lock}: ${lines.length} advisories.`)
			process.exit(lines.length ? 1 : 0)
		' "$work/out.json" "$lock"
		case $? in
			0) ;;
			1) found=1 ;;
			*) failed=1; echo "$lock: the audit couldn't run:"; tail -n 5 "$work/err.txt"; head -c 300 "$work/out.json"; echo ;;
		esac
	done
fi
rm -rf "$work"

if [ "$audited" = 0 ]; then
	echo "No $mode lockfiles found, so this audit proves nothing."
	exit 2
fi
[ "$found" = 1 ] && exit 1
[ "$failed" = 1 ] && exit 2
exit 0
