#!/bin/sh
# Regression test (#224, #225), on the real Caddyfile: SSR's API responses carry no Surrogate-Key yet stay purgeable by
# tag, php gets the visitor Caddy resolves (CWA_VISITOR_IP), never one a request header sets, and only internal hosts
# (dotless, .local, IPs) are rewritten to BROWSER_SERVER_NAME. Security headers (#249): defaults, php's own value wins,
# no HSTS for localhost, none doubled on a cache hit, and the variables change or remove them. The access log keeps no
# email link account or token and no secret query value. No database needed.
# Usage: bin/test/caddy-php-headers.sh [path-to-frankenphp] [Caddyfile]
set -eu

BIN="${1:-frankenphp}"
CONFIG="${2:-/etc/caddy/Caddyfile}"
PORT=18088
DIR=$(mktemp -d)
PID=
# Wait for Caddy to exit: it holds Mercure's bolt file, which the next test's Caddy opens.
trap 'kill "$PID" 2>/dev/null || true; wait $PID 2>/dev/null || true; rm -rf "$DIR"' EXIT

# php's stand-in: a cacheable collection tagged with 2,500 members (~35 KB of Surrogate-Key), and /_api/me (never
# cached) echoing the visitor.
mkdir "$DIR/public"
cat > "$DIR/public/index.php" <<'PHP'
<?php
if (str_starts_with($_SERVER['REQUEST_URI'], '/_api/host')) {
    header('Cache-Control: no-store, private');
    echo $_SERVER['HTTP_HOST'];
    return;
}
if (str_starts_with($_SERVER['REQUEST_URI'], '/_api/own')) {
    header('Cache-Control: no-store, private');
    header('Referrer-Policy: no-referrer');
    header('X-Frame-Options: DENY');
    echo 'own';
    return;
}
if (str_starts_with($_SERVER['REQUEST_URI'], '/_api/me')) {
    header('Cache-Control: no-store, private');
    echo $_SERVER['CWA_VISITOR_IP'] ?? '(unset)';
    return;
}
file_put_contents(__DIR__ . '/../calls', "x\n", FILE_APPEND);
header('Content-Type: application/ld+json');
header('Cache-Control: public, s-maxage=3600');
header('Surrogate-Key: ' . implode(', ', [...array_map(static fn (int $i): string => "/_api/c/$i", range(1, 2500)), '/_api/c']));
echo '{}';
PHP

# A copy with php's root in the test directory, beside an empty worker.Caddyfile and the hub settings it imports.
sed "s#root \* /app/public#root * $DIR/public#" "$CONFIG" >"$DIR/Caddyfile"
cp "$(dirname "$CONFIG")/mercure-hub.caddy" "$DIR/"
: >"$DIR/worker.Caddyfile"

# start [NAME=value ...]: (re)starts Caddy with the Caddyfile's defaults plus the given settings.
start() {
	[ -z "$PID" ] || { kill "$PID"; wait "$PID" 2>/dev/null || true; }
	env \
		SERVER_NAME=":$PORT" \
		BROWSER_SERVER_NAME=localhost \
		APP_UPSTREAM=127.0.0.1:1 \
		MERCURE_PUBLISHER_JWT_KEY='!ChangeThisMercureHubJWTSecretKey!-test-only' \
		MERCURE_SUBSCRIBER_JWT_KEY='!ChangeThisMercureHubJWTSecretKey!-test-only' \
		MERCURE_PUBLIC_URL=https://localhost/.well-known/mercure \
		"$@" \
		"$BIN" run --config "$DIR/Caddyfile" --adapter caddyfile >"$DIR/log" 2>&1 &
	PID=$!
	i=0
	until [ "$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT/_api/me")" = 200 ]; do
		i=$((i + 1))
		if [ "$i" -gt 50 ]; then tail -n 5 "$DIR/log"; echo "FAIL: server did not start"; exit 1; fi
		sleep 0.2
	done
}
start

FAILED=0
fail() { echo "FAIL: $*"; FAILED=1; }
# api <host> <want hit|stored>: GET the collection; leaves its headers in $DIR/h
api() {
	curl -s -o /dev/null -D "$DIR/h" -H "Host: $1" -H 'Accept: application/ld+json' "http://127.0.0.1:$PORT/_api/c"
	status=$(grep -i '^cache-status:' "$DIR/h" | grep -o -E 'hit|stored' || true)
	[ "$status" = "$2" ] || fail "[$1] cache '$status', want '$2'"
}
has() { grep -qi "^$1:" "$DIR/h"; }

api php.local stored
! has surrogate-key || fail "SSR's miss still carries Surrogate-Key"
api php.local hit
! has surrogate-key || fail "SSR's hit still carries Surrogate-Key"
api example.com stored
has surrogate-key || fail "a public host lost Surrogate-Key"
has cache-tag || fail "a public host lost Cache-Tag"

# Souin still holds every tag: purging one member drops SSR's entry.
curl -s -o /dev/null -X PURGE -H 'Surrogate-Key: /_api/c/2499' http://localhost:2019/souin-api/souin
sleep 0.5
api php.local stored

# An upload's download address is never cached (Souin holds the whole file in memory); a page's route that looks like one is.
curl -s -o /dev/null -D "$DIR/h" -H 'Host: example.com' "http://127.0.0.1:$PORT/_api/component/images/1/download/file"
! has cache-status || fail "a download went through the cache"
curl -s -o /dev/null -D "$DIR/h" -H 'Host: example.com' "http://127.0.0.1:$PORT/_api/_/routes//files/download/guide"
has cache-status || fail "a page's route under /download/ skipped the cache"

# visitor <want> [curl header args...]: from 127.0.0.1, a trusted proxy, so X-Forwarded-For gives {client_ip}.
visitor() {
	want=$1; shift
	got=$(curl -s "$@" "http://127.0.0.1:$PORT/_api/me")
	[ "$got" = "$want" ] || fail "visitor '$got', want '$want' ($*)"
}
visitor 127.0.0.1
visitor 198.51.100.7 -H 'X-Forwarded-For: 198.51.100.7'
visitor 203.0.113.9 -H 'X-Forwarded-For: 162.158.1.1' -H 'CF-Connecting-IP: 203.0.113.9'
visitor 198.51.100.7 -H 'X-Forwarded-For: 198.51.100.7' -H 'CF-Connecting-IP: 203.0.113.9'
visitor 198.51.100.7 -H 'X-Forwarded-For: 198.51.100.7' -H 'CWA-Visitor-IP: 6.6.6.6' -H 'CWA_VISITOR_IP: 6.6.6.6'
# An untrusted peer is counted by its own address: rotating X-Forwarded-For or a fake CF-Connecting-IP gets no new bucket.
start CADDY_TRUSTED_PROXIES=192.0.2.0/24
visitor 127.0.0.1 -H 'X-Forwarded-For: 198.51.100.7'
visitor 127.0.0.1 -H 'X-Forwarded-For: 198.51.100.8' -H 'CF-Connecting-IP: 203.0.113.9'
start

# host <sent> <want>: php sees BROWSER_SERVER_NAME for an internal host (SSR, kube probes), a public host as sent.
host() {
	got=$(curl -s -H "Host: $1" "http://127.0.0.1:$PORT/_api/host")
	[ "$got" = "$2" ] || fail "Host '$1' reached php as '$got', want '$2'"
}
host php.local localhost
host cwa-production:80 localhost
host 10.4.2.17:80 localhost
host '[fd00::1]:80' localhost
host alias.example.org alias.example.org
host 10.4.2.17.example.org 10.4.2.17.example.org

# Security headers (#249). headers <host> [path]: leaves the response headers in $DIR/h.
headers() { curl -s -o /dev/null -D "$DIR/h" -H "Host: $1" -H 'Accept: application/ld+json' "http://127.0.0.1:$PORT${2:-/_api/c}"; }
# one <header> <value>: exactly one such header, with exactly that value.
one() {
	n=$(grep -ci "^$1:" "$DIR/h" || true)
	got=$(grep -i "^$1:" "$DIR/h" | head -n 1 | cut -d: -f2- | sed 's/^ //' | tr -d '\r')
	[ "$n" = 1 ] && [ "$got" = "$2" ] || fail "$1: $n header(s), '$got', want one '$2'"
}
none() { ! has "$1" || fail "$1 sent, want none"; }
for host in example.com example.com; do # a miss, then the same response as a cache hit
	headers $host
	one x-content-type-options nosniff
	one referrer-policy strict-origin-when-cross-origin
	one strict-transport-security max-age=31536000
	one content-security-policy "frame-ancestors 'self'"
	one x-frame-options SAMEORIGIN
	none content-security-policy-report-only
done
headers localhost
none strict-transport-security
one x-content-type-options nosniff
headers example.com /_api/own
one referrer-policy no-referrer
one x-frame-options DENY

start CADDY_HSTS= CADDY_REFERRER_POLICY= CADDY_FRAME_ANCESTORS="'none'" \
	CADDY_CSP="default-src 'self'" CADDY_CSP_REPORT_ONLY="img-src 'self'"
headers example.com /_api/me
none strict-transport-security
none referrer-policy
one x-frame-options DENY
[ "$(grep -ci '^content-security-policy:' "$DIR/h")" = 2 ] || fail "want two CSP headers (frame-ancestors and CADDY_CSP)"
grep -qi "^content-security-policy: frame-ancestors 'none'" "$DIR/h" || fail "frame-ancestors 'none' missing"
grep -qi "^content-security-policy: default-src 'self'" "$DIR/h" || fail "CADDY_CSP missing"
one content-security-policy-report-only "img-src 'self'"
start CADDY_FRAME_ANCESTORS= CADDY_HSTS='max-age=63072000; includeSubDomains'
headers example.com /_api/me
none content-security-policy
none x-frame-options
one strict-transport-security 'max-age=63072000; includeSubDomains'
start CADDY_FRAME_ANCESTORS="'self' https://partner.example"
headers example.com /_api/me
one content-security-policy "frame-ancestors 'self' https://partner.example"
none x-frame-options

# Uploads: a raster image is shown, anything else downloads; every file is sandboxed and never sniffed, and a stored .php is sent, not run.
mkdir -p "$DIR/public/uploads"
printf 'png' >"$DIR/public/uploads/a.png"
printf '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>' >"$DIR/public/uploads/a.svg"
printf '<script>alert(1)</script>' >"$DIR/public/uploads/a.html"
printf '<?php echo "ran";' >"$DIR/public/uploads/a.php"
start
headers example.com /uploads/a.png
none content-disposition
one x-content-type-options nosniff
grep -qi '^content-security-policy: sandbox' "$DIR/h" || fail "/uploads/a.png: no CSP sandbox"
for f in a.svg a.html a.php; do
	headers example.com "/uploads/$f"
	one content-disposition attachment
	one x-content-type-options nosniff
	grep -qi '^content-security-policy: sandbox' "$DIR/h" || fail "/uploads/$f: no CSP sandbox"
done
[ "$(curl -s -H 'Host: example.com' "http://127.0.0.1:$PORT/uploads/a.php")" = '<?php echo "ran";' ] || fail "/uploads/a.php was run, not sent"

# The access log never holds an email link's account or token, or a secret query value, in the URI or the Referer.
curl -s -o /dev/null -H 'Host: example.com' -H 'Referer: https://example.com/reset-password/rp-user/rp-secret?x=1' \
	"http://127.0.0.1:$PORT/_api/verify-email/ve-user/ve-secret"
curl -s -o /dev/null -H 'Host: example.com' "http://127.0.0.1:$PORT/_api/confirm-email/ce-user/ce%40example.com/ce-secret"
curl -s -o /dev/null -H 'Host: example.com' "http://127.0.0.1:$PORT/_api/c?page=2&token=qt-secret&authorization=qa-secret"
sleep 0.5
for secret in rp-user rp-secret ve-user ve-secret ce-user ce%40example.com ce-secret qt-secret qa-secret; do
	! grep -q -- "$secret" "$DIR/log" || fail "the access log holds $secret"
done
grep -q '/_api/verify-email/REDACTED' "$DIR/log" || fail "no redacted email link in the access log"
grep -q 'page=2&token=REDACTED&authorization=REDACTED' "$DIR/log" || fail "query not redacted as expected (other values kept)"

if [ "$FAILED" -ne 0 ]; then tail -n 5 "$DIR/log"; exit 1; fi
echo "OK: SSR's API responses carry no Surrogate-Key and stay purgeable; php gets Caddy's visitor and only internal hosts are rewritten; security headers as set; uploads sandboxed; no secrets in the access log"
