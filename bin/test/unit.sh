#!/bin/sh
# Runs the unit-tests job's checks of the deploy scripts, the Caddyfile and the patched Souin build, in the built php image.
# Usage (repository root): sh bin/test/unit.sh   Needs a Redis at REDIS_ADDR (default redis:6379). New projects don't get bin/test (cwa-manifest.json).
set -u
failed=
for check in souin-purge-isolation souin-flush-storage souin-coalesced-5xx souin-php-flush souin-redis-shared-purge \
  caddy-validate cache-encoding caddy-php-headers storage-prefix-parity api-scaling-config api-warm-surge console-job \
  souin-backend-timeout database-guard deploy-promotion backup-bucket php-base-version site-hosts-parity site-lib \
  tls-secret-name deploy-passwords collaboration-secret patch-run postgres-major media-credentials app-forwarded; do
  echo "==> bin/test/$check.sh"
  sh "bin/test/$check.sh" || failed="$failed $check"
done
if [ -f cwa-manifest.json ]; then
  echo "==> bin/test/manifest-features.php"
  php bin/test/manifest-features.php || failed="$failed manifest-features"
fi
[ -z "$failed" ] || { echo "Failed:$failed" >&2; exit 1; }
