#!/usr/bin/env bash
# Starts the image, checks node, listener, user and that no Debian upgrades are pending.
# Usage: test/smoke.sh <image>
set -euo pipefail

image=${1:?usage: $0 <image>}
name=vernemq-smoke-$$

cleanup() { docker rm -f "$name" >/dev/null 2>&1 || true; }
trap cleanup EXIT
fail() { echo "FAIL: $*" >&2; docker logs "$name" 2>&1 | tail -20 >&2 || true; exit 1; }

docker run -d --name "$name" -e DOCKER_VERNEMQ_ALLOW_ANONYMOUS=on "$image" >/dev/null
for _ in $(seq 60); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' "$name")" = healthy ] && break
  sleep 2
done
[ "$(docker inspect -f '{{.State.Health.Status}}' "$name")" = healthy ] || fail "node did not become healthy"
echo "ok   node healthy"

docker exec "$name" vmq-admin listener show | grep -q 1883 || fail "mqtt listener missing"
echo "ok   mqtt listener"

[ "$(docker exec "$name" id -un)" = vernemq ] || fail "not running as vernemq"
echo "ok   user vernemq"

pending=$(docker run --rm --user 0 --entrypoint bash "$image" \
  -c 'apt-get -qq --error-on=any update >/dev/null && apt-get -s upgrade' | grep -c '^Inst ' || true)
[ "$pending" -eq 0 ] || fail "$pending upgrades pending"
echo "ok   no pending upgrades"
