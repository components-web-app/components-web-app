#!/bin/sh
# Sets up the admin's authenticator (#251): e2e/run.sh runs it in the php container (`sh -s`), with ADMIN_PASSWORD.
# Keeps the admin's session in /tmp/cwa-e2e-admin.jar (media-checks.sh) and prints the key and the 30 s step its code used.
set -eu

jar=/tmp/cwa-e2e-admin.jar
body=$(mktemp)
api() { path=$1; shift; curl -sk -b "$jar" -c "$jar" -o "$body" -w '%{http_code}' -H 'Content-Type: application/json' "$@" "https://localhost/_api$path"; }
refuse() { echo "  FAILED: $1 answered $2: $(cat "$body")" >&2; exit 1; }

rm -f "$jar"
code=$(api /login -d "{\"username\":\"admin\",\"password\":\"$ADMIN_PASSWORD\"}")
[ "$code" = 403 ] && grep -q two_factor_enrolment_required "$body" || refuse "the admin's sign-in, expected to ask for two-factor set-up," "$code"
code=$(api /2fa/totp -d '{}')
[ "$code" = 200 ] || refuse "starting the authenticator set-up" "$code"
secret=$(sed -n 's/.*secret=\([A-Z2-7]*\).*/\1/p' "$body")
[ -n "$secret" ] || refuse "the set-up's otpauth URI (no secret)" "$code"
# shellcheck disable=SC2016
now=$(php -r 'require "vendor/autoload.php"; $s = intdiv(time(), 30); echo $s, " ", OTPHP\TOTP::createFromSecret($argv[1])->at($s * 30);' "$secret")
step=${now% *}
code=$(api /2fa/totp/confirm -d "{\"code\":\"${now#* }\"}")
[ "$code" = 200 ] && grep -q recoveryCodes "$body" || refuse "confirming the authenticator code" "$code"
code=$(api /me)
[ "$code" = 200 ] || refuse "/me after the set-up" "$code"
rm -f "$body"
echo "  ok: the admin set up an authenticator and is signed in" >&2
echo "$secret $step"
