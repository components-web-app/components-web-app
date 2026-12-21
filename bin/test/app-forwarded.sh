#!/bin/sh
# Regression test (live co-editing): the real Caddyfile sends Nuxt one visitor address in X-Forwarded-For and the
# request's host in X-Forwarded-Host, overwriting what a caller sent, passes a WebSocket upgrade on
# /_cwa/collaboration through, and never caches that path. No database needed.
# Usage: bin/test/app-forwarded.sh [path-to-frankenphp] [Caddyfile]
set -eu

BIN="${1:-frankenphp}"
CONFIG="${2:-/etc/caddy/Caddyfile}"
PORT=18090
UPSTREAM=18091
DIR=$(mktemp -d)
PID=
PHP_PID=
# Wait for Caddy to exit: it holds Mercure's bolt file, which the next test's Caddy opens.
trap 'kill "$PID" "$PHP_PID" 2>/dev/null || true; wait $PID $PHP_PID 2>/dev/null || true; rm -rf "$DIR"' EXIT

# The app's stand-in: echoes what it was sent, as a cacheable page.
cat > "$DIR/upstream.php" <<'PHP'
<?php
foreach (['HTTP_X_FORWARDED_FOR' => 'Xff', 'HTTP_X_FORWARDED_HOST' => 'Xfh', 'HTTP_UPGRADE' => 'Upgrade', 'HTTP_CONNECTION' => 'Connection'] as $k => $n) {
    header("X-Got-$n: " . ($_SERVER[$k] ?? '-'));
}
header('Content-Type: text/html; charset=utf-8');
header('Cache-Control: public, s-maxage=3600');
echo '<!doctype html><html><body>page</body></html>';
PHP

# A copy beside an empty worker.Caddyfile, so php isn't booted in worker mode, and the hub settings it imports (#85).
cp "$CONFIG" "$DIR/Caddyfile"
cp "$(dirname "$CONFIG")/mercure-hub.caddy" "$DIR/"
: >"$DIR/worker.Caddyfile"

php -n -S "127.0.0.1:$UPSTREAM" "$DIR/upstream.php" >"$DIR/php.log" 2>&1 &
PHP_PID=$!
env \
	SERVER_NAME=":$PORT" \
	BROWSER_SERVER_NAME=localhost \
	APP_UPSTREAM="127.0.0.1:$UPSTREAM" \
	MERCURE_PUBLISHER_JWT_KEY='!ChangeThisMercureHubJWTSecretKey!-test-only' \
	MERCURE_SUBSCRIBER_JWT_KEY='!ChangeThisMercureHubJWTSecretKey!-test-only' \
	MERCURE_PUBLIC_URL=https://localhost/.well-known/mercure \
	"$BIN" run --config "$DIR/Caddyfile" --adapter caddyfile >"$DIR/log" 2>&1 &
PID=$!
i=0
until [ "$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT/warmup")" = 200 ]; do
	i=$((i + 1))
	if [ "$i" -gt 50 ]; then tail -n 5 "$DIR/log" "$DIR/php.log"; echo "FAIL: servers did not start"; exit 1; fi
	sleep 0.2
done

FAILED=0
fail() { echo "FAIL: $*"; FAILED=1; }
# got <name> <want>: the header the stand-in echoed for the last request.
got() {
	v=$(grep -i "^x-got-$1:" "$DIR/h" | cut -d: -f2- | sed 's/^ //' | tr -d '\r')
	[ "$v" = "$2" ] || fail "$3: Nuxt got $1 '$v', want '$2'"
}
req() { curl -s -o /dev/null -D "$DIR/h" "$@"; }

# From 127.0.0.1, a trusted proxy: the visitor it names, alone, never the chain a caller started.
req -H 'X-Forwarded-For: 198.51.100.7, 10.0.0.9' -H 'Host: example.com' "http://127.0.0.1:$PORT/a"
got Xff 198.51.100.7 'via a trusted proxy'
got Xfh example.com 'via a trusted proxy'
# Cloudflare's visitor, as the rate limit counts it.
req -H 'X-Forwarded-For: 162.158.1.1' -H 'CF-Connecting-IP: 203.0.113.9' "http://127.0.0.1:$PORT/b"
got Xff 203.0.113.9 'via Cloudflare'
# A forged X-Forwarded-Host is replaced by the host the request was made to.
req -H 'X-Forwarded-Host: evil.example' -H 'Host: example.com' "http://127.0.0.1:$PORT/c"
got Xfh example.com 'with a forged X-Forwarded-Host'
# A port stays, so an Origin check against it matches (https://localhost:8443).
req -H 'Host: localhost:8443' "http://127.0.0.1:$PORT/d"
got Xfh localhost:8443 'with a port'

# The WebSocket's handshake reaches Nuxt with its upgrade headers, and nothing on the path is cached.
for n in 1 2; do
	req -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' \
		-H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' "http://127.0.0.1:$PORT/_cwa/collaboration"
	got Upgrade websocket "WebSocket handshake $n"
	if grep -qi '^cache-status:' "$DIR/h"; then fail "/_cwa/collaboration went through the cache"; fi
done

[ "$FAILED" -eq 0 ] && echo "OK: Nuxt gets one visitor and the site's host, and /_cwa/collaboration upgrades uncached"
exit "$FAILED"
