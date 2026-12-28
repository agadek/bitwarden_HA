#!/bin/sh
# Starts the app image the way Supervisor does, with made-up options, and checks that it serves.
# The cases run side by side. Usage: tests/smoke.sh [image]
set -eu

IMAGE="${1:-local/bitwarden-lite}"
RUN="bitwarden-lite-smoke-$$"
WORK="$(mktemp -d)"

cleanup() {
  for name in https http invalid; do
    docker rm -f "$RUN-$name" >/dev/null 2>&1 || true
    docker volume rm "$RUN-$name" "$RUN-$name-ssl" >/dev/null 2>&1 || true
  done
  rm -rf "$WORK"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

# write_options <case> <extra JSON fields>
write_options() {
  docker run --rm -i -v "$RUN-$1:/data" --entrypoint sh "$IMAGE" \
    -c 'cat > /data/options.json' <<JSON
{
  "domain": "localhost:8443",
  "installation_id": "5e1f7a52-3c0b-4a7e-9d51-0b8f5a3c2d14",
  "installation_key": "smoke-test",
  "disable_user_registration": true,
  "admin_emails": ["admin@example.com"],
  "env_vars": [{"name": "SMOKE_TEST", "value": "it's \$HOME"}],
  $2
}
JSON
}

# start <case> <extra JSON fields>
start() {
  docker rm -f "$RUN-$1" >/dev/null 2>&1 || true
  write_options "$1" "$2"
  docker run -d --init --name "$RUN-$1" -p 127.0.0.1::8080 \
    -v "$RUN-$1:/etc/bitwarden" -v "$RUN-$1-ssl:/ssl:ro" "$IMAGE" >/dev/null
  address="$(docker port "$RUN-$1" 8080/tcp | head -n 1)"
}

# expect <case> <url> <text>: waits up to a minute for the URL to answer with the text
expect() {
  tries=0
  until curl -ksSf --max-time 5 "$2" 2>/dev/null | grep -q "$3"; do
    tries=$((tries + 1))
    if [ "$tries" -ge 60 ] || docker logs "$RUN-$1" 2>&1 | grep -q "FATAL state"; then
      echo "FAIL ($1): $2 did not answer with '$3'" >&2
      docker logs "$RUN-$1" 2>&1 | tail -n 40 >&2
      return 1
    fi
    sleep 1
  done
  echo "ok ($1): $2"
}

# check <case> <base URL>
check() {
  expect "$1" "$2/alive" UTC
  expect "$1" "$2/" "<html"
  expect "$1" "$2/api/config" '"vault":"https://localhost:8443"'
  expect "$1" "$2/identity/.well-known/openid-configuration" jwks_uri
  docker exec "$RUN-$1" sqlite3 /etc/bitwarden/vault.db 'select count(*) from User' >/dev/null
  echo "ok ($1): the SQLite database has its schema"
}

http_case() {
  start http '"ssl": false'
  check http "http://$address"
  docker exec -u 911:911 "$RUN-http" sh -c 'tr "\0" "\n" < "/proc/$(pgrep -o supervisord)/environ"' |
    grep -qxF "SMOKE_TEST=it's \$HOME"
  echo "ok (http): extra settings are passed through unchanged"
  docker logs "$RUN-http" 2>&1 | grep -q '^\[identity\] '
  echo "ok (http): service logs reach the app log"
}

https_case() {
  start https '"ssl": true'
  check https "https://$address"
  key="$(docker exec "$RUN-https" sha256sum /etc/bitwarden/identity.pfx)"

  # Restart on the same data, now with a certificate from /ssl.
  docker run --rm -v "$RUN-https-ssl:/ssl" --entrypoint openssl "$IMAGE" req -x509 -nodes \
    -newkey rsa:2048 -subj "/CN=smoke-own-cert" -days 2 \
    -keyout /ssl/privkey.pem -out /ssl/fullchain.pem 2>/dev/null
  start https '"ssl": true, "certfile": "fullchain.pem", "keyfile": "privkey.pem"'
  check https "https://$address"
  curl -kv --max-time 5 "https://$address/alive" 2>&1 | grep -q "smoke-own-cert"
  echo "ok (https): serves the certificate from /ssl"
  [ "$key" = "$(docker exec "$RUN-https" sha256sum /etc/bitwarden/identity.pfx)" ]
  echo "ok (https): data survives a restart"
}

invalid_case() {
  write_options invalid '"ssl": true, "certfile": "missing.pem", "keyfile": "missing.key"'
  if output="$(docker run --rm --name "$RUN-invalid" \
    -v "$RUN-invalid:/etc/bitwarden" "$IMAGE" 2>&1)"; then
    return 1
  fi
  echo "$output" | grep -q "Certificate /ssl/missing.pem not found"
  echo "ok (invalid): a missing certificate stops the app with a clear message"
}

# Each case gets its own shell so that set -e applies inside it.
for name in http https invalid; do
  (set -e; "${name}_case"; touch "$WORK/$name.passed") &
done
wait

for name in http https invalid; do
  [ -e "$WORK/$name.passed" ] || { echo "FAILED: $name" >&2; exit 1; }
done
echo "PASS"
