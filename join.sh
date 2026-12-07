#!/usr/bin/env bash
# Join the operation. Usage: ./join.sh "Your Name" [http://host:9000]
set -u
cd "$(dirname "$0")"
NAME="${1:-}"; URL="${2:-${ARENA_URL:-http://localhost:9000}}"
if [ -z "$NAME" ]; then echo "Usage: ./join.sh \"Your Name\" [http://arena-host:9000]"; exit 1; fi
URL="${URL%/}"
RES=$(curl -s -m 6 -X POST "$URL/api/join" -H 'Content-Type: application/json' -d "{\"player\":\"$NAME\"}") || RES=""
if [ -z "$RES" ] || echo "$RES" | grep -q '"error"'; then
  echo "Could not join via $URL. Response: ${RES:-none}"; echo "Ask your host for the Arena address."; exit 1
fi
CLEAN=$(printf '%s' "$RES" | sed -n 's/.*"player": *"\([^"]*\)".*/\1/p')
printf 'ARENA_URL=%q\nPLAYER=%q\n' "$URL" "$CLEAN" > .arena
echo "Welcome aboard, $CLEAN. Scoreboard: $URL/?player=$(printf '%s' "$CLEAN" | sed 's/ /%20/g')"
echo "Next: ./scripts/setup-check.sh"
