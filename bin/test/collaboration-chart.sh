#!/bin/sh
# Chart check (live co-editing): the PWA pods get their own noeviction Redis only in scaled mode, a
# 45s grace, one PWA pod unless scaled mode is on, and /_cwa/collaboration its own Ingress with long timeouts but no certificate or alias annotations.
# Needs helm (not in CI's php image), so it is run by hand.
# Usage (repository root): bin/test/collaboration-chart.sh
set -eu

command -v helm >/dev/null 2>&1 || { echo "Needs helm." >&2; exit 2; }
render() { helm template rel helm/cwa --set mercure.publicUrl=https://x/.well-known/mercure "$@" 2>&1 || echo "RENDER FAILED"; }
failures=0
fail() { failures=$((failures + 1)); echo "FAIL ($1): $2" >&2; }
ing='--set ingress.enabled=true --set ingress.hosts[0].host=example.com --set ingress.hosts[0].paths[0].path=/ --set-string ingress.annotations.cert-manager\.io/cluster-issuer=le --set-string ingress.annotations.nginx\.ingress\.kubernetes\.io/server-alias=www.example.com --set-string ingress.annotations.nginx\.ingress\.kubernetes\.io/limit-rps=50'

# shellcheck disable=SC2086
single=$(render $ing)
case "$single" in *"RENDER FAILED"*) fail single "did not render: $single" ;; esac
case "$single" in *NUXT_CWA_REDIS*) fail single "a single-pod site got the Redis settings" ;; esac
printf '%s\n' "$single" | grep -q 'terminationGracePeriodSeconds: 45' || fail single "the PWA pods have no 45s grace"

# shellcheck disable=SC2086
collab=$(render $ing --show-only templates/ingress.yaml | awk '/name: rel-cwa-collaboration/{f=1} f')
[ -n "$collab" ] || fail ingress "no collaboration Ingress"
printf '%s\n' "$collab" | grep -q 'path: /_cwa/collaboration' || fail ingress "not on /_cwa/collaboration"
printf '%s\n' "$collab" | grep -q 'proxy-read-timeout: "3600"' || fail ingress "no long read timeout"
printf '%s\n' "$collab" | grep -q 'limit-rps: "50"' || fail ingress "lost the main ingress's rate limit"
case "$collab" in *cert-manager*|*server-alias*|*tls:*) fail ingress "carries a certificate or alias setting: a second Certificate would fight the main one" ;; esac
# shellcheck disable=SC2086
off=$(render $ing --set ingress.collaboration.enabled=false --show-only templates/ingress.yaml)
case "$off" in *collaboration*) fail ingress-off "rendered with ingress.collaboration.enabled=false" ;; esac

scaled=$(render --set scaled.enabled=true --set scaled.redis.password=pw)
printf '%s\n' "$scaled" | grep -q 'value: "redis://rel-cwa-collaboration-redis:6379/0"' || fail scaled "NUXT_CWA_REDIS_URL isn't co-editing's own Redis"
credis=$(render --set scaled.enabled=true --set scaled.redis.password=pw --show-only templates/collaboration-redis.yaml)
printf '%s\n' "$credis" | grep -A1 -- '- --maxmemory-policy' | grep -q noeviction || fail scaled "co-editing's Redis isn't noeviction"
printf '%s\n' "$credis" | grep -A1 -- '- --maxmemory$' | grep -q '"64mb"' || fail scaled "co-editing's Redis hasn't the 64mb default"
printf '%s\n' "$credis" | awk '/kind: NetworkPolicy/{f=1} f' | grep -q 'app.kubernetes.io/name: cwa-pwa' || fail scaled "co-editing's Redis NetworkPolicy doesn't let the PWA pods in"
printf '%s\n' "$credis" | awk '/kind: NetworkPolicy/{f=1} f' | grep -q 'app.kubernetes.io/name: cwa$' && fail scaled "co-editing's Redis NetworkPolicy lets the API pods in"
cache=$(render --set scaled.enabled=true --set scaled.redis.password=pw --show-only templates/redis.yaml)
printf '%s\n' "$cache" | awk '/kind: NetworkPolicy/{f=1} f' | grep -q 'app.kubernetes.io/name: cwa-pwa' && fail scaled "the cache Redis still lets the PWA pods in"
case "$single" in *collaboration-redis*) fail single "a single-pod site got co-editing's Redis" ;; esac
printf '%s\n' "$scaled" | grep -A4 'name: NUXT_CWA_REDIS_PASSWORD' | grep -q 'key: redis-password' || fail scaled "no password from the redis-password secret"

# One PWA pod without scaled mode: no HPA at the default max of 1, and more than one is refused.
printf '%s\n' "$single" | awk '/kind: HorizontalPodAutoscaler/{f=1} f' | grep -q 'name: rel-cwa-pwa' && fail single "a PWA HPA without scaled mode"
printf '%s\n' "$single" | awk '/name: rel-cwa-pwa$/{f=1} f && /replicas:/{print; exit}' | grep -q 'replicas: 1' || fail single "the PWA deployment doesn't run one pod"
printf '%s\n' "$single" | awk '/name: rel-cwa-pwa$/{f=1} f' | grep -q 'safe-to-evict: "false"' || fail single "the single PWA pod can be evicted by the cluster autoscaler"
scaledpods=$(render --set scaled.enabled=true --set scaled.redis.password=pw --show-only templates/pwa-deployment.yaml)
case "$scaledpods" in *safe-to-evict*) fail scaled "scaled mode's PWA pods are pinned against the cluster autoscaler" ;; esac
for many in "--set pwa.autoscaling.maxReplicas=2" "--set pwa.autoscaling.minReplicas=2" "--set pwa.autoscaling.enabled=false --set pwa.replicaCount=2"; do
  # shellcheck disable=SC2086
  case "$(render $many)" in *"More than one PWA pod needs scaled.enabled"*) ;; *) fail many "rendered $many without scaled mode" ;; esac
done
scaledpwa=$(render --set scaled.enabled=true --set scaled.redis.password=pw --set pwa.autoscaling.minReplicas=2 --set pwa.autoscaling.maxReplicas=6 --show-only templates/pwa-hpa.yaml)
printf '%s\n' "$scaledpwa" | grep -q 'maxReplicas: 6' || fail scaled "no PWA HPA up to 6 pods in scaled mode"

[ "$failures" -eq 0 ] && echo "OK: live co-editing's chart settings"
exit "$failures"
