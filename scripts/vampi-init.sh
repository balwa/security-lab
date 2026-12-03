#!/usr/bin/env bash
# Populate VAmPI's database once per container. /createdb drops all data, so it
# must not run again on an ordinary restart.
set -euo pipefail

COMPOSE_FILE="${COMPOSE_FILE:-/opt/lab/docker-compose.yml}"
STATE_DIR="${STATE_DIR:-/var/lib/lab}"
BASE_URL="${BASE_URL:-http://127.0.0.1:5000}"
marker="$STATE_DIR/vampi-container-id"

container_id="$(docker compose -f "$COMPOSE_FILE" ps -q vampi)"
if [ -z "$container_id" ]; then
  echo "vampi container is not running" >&2
  exit 1
fi

if [ -f "$marker" ] && [ "$(cat "$marker")" = "$container_id" ]; then
  echo "VAmPI database already initialised"
  exit 0
fi

# VAmPI seeds book titles with a random number under a unique constraint, so
# /createdb occasionally fails. Allow three attempts against the local app.
populated=no
for _ in 1 2 3; do
  if curl -fsS --max-time 30 "$BASE_URL/createdb"; then
    populated=yes
    break
  fi
  sleep 2
done
echo
if [ "$populated" != yes ]; then
  echo "VAmPI /createdb failed three times" >&2
  exit 1
fi
mkdir -p "$STATE_DIR"
printf '%s' "$container_id" >"$marker"
