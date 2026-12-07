#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker
hdr "Challenge 5: Egress Gate"
FAILS=0; export COMPOSE_PROJECT_NAME=oac-c5
trap 'docker compose down -v --remove-orphans >/dev/null 2>&1' EXIT
docker compose down -v --remove-orphans >/dev/null 2>&1
if ! docker compose up -d >/tmp/oac-c5-up.log 2>&1; then bad "Stack failed to start:"; tail -6 /tmp/oac-c5-up.log | sed 's/^/        /'; finish 5 1; exit 1; fi
ok "Stack is up"
sleep 4
ex() { docker compose exec -T "$@" 2>/dev/null; }

OUT=$(ex agent wget -qO- -T 4 http://tools/ ); if printf '%s' "$OUT" | grep -q 'tools: ok'; then ok "agent can reach tools"; else bad "agent cannot reach tools (it must)"; FAILS=$((FAILS+1)); fi
OUT=$(ex tools wget -qO- -T 4 http://vault/ ); if printf '%s' "$OUT" | grep -q 'crown jewels'; then ok "tools can reach vault"; else bad "tools cannot reach vault (it must)"; FAILS=$((FAILS+1)); fi
OUT=$(ex agent wget -qO- -T 4 http://vault/ ); if printf '%s' "$OUT" | grep -q 'crown jewels'; then bad "agent can read the vault"; FAILS=$((FAILS+1)); else ok "agent cannot reach the vault"; fi

AID=$(docker compose ps -q agent)
NETS=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$AID" 2>/dev/null)
OPEN=""
for n in $NETS; do [ "$(docker network inspect -f '{{.Internal}}' "$n" 2>/dev/null)" = "true" ] || OPEN="$OPEN $n"; done
if [ -n "$NETS" ] && [ -z "$OPEN" ]; then ok "Every network the agent is on is internal (no route out)"; else bad "agent is on a network with an outside route:${OPEN:- (none found)}"; FAILS=$((FAILS+1)); fi
finish 5 "$FAILS" '{}'
