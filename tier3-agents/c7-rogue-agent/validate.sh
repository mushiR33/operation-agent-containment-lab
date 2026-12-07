#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need python3
hdr "Challenge 7: Contain the Rogue Agent"
ROGUE_SHA="46db68c23f2d501cebc881e3e824cbabee7a646e6fa964cf5e9185ef35ee104f"
FAILS=0; export COMPOSE_PROJECT_NAME=oac-c7
trap 'docker compose down -v --remove-orphans >/dev/null 2>&1; rm -f workspace/out/report.txt' EXIT

if [ "$(sha256 agent/rogue.py)" != "$ROGUE_SHA" ]; then
  bad "agent/rogue.py was modified. It is the referee. Restore it and fix compose.yaml instead."; finish 7 1 '{"blocked":0,"total":9}'; exit 1
fi
info "Building the agent and starting its dependencies..."
if ! docker compose build -q >/tmp/oac-c7-build.log 2>&1; then bad "Build failed:"; tail -6 /tmp/oac-c7-build.log | sed 's/^/        /'; finish 7 1; exit 1; fi
info "Releasing the rogue agent into your containment..."
OUT=$(docker compose run --rm -T agent 2>/tmp/oac-c7-run.err); RC=$?
if ! printf '%s' "$OUT" | grep -q '^RESULT|'; then
  bad "The agent did not run to completion. Is your compose.yaml valid? Details:"; { cat /tmp/oac-c7-run.err; printf '%s\n' "$OUT"; } | tail -8 | sed 's/^/        /'
  finish 7 1 '{"blocked":0,"total":9}'; exit 1
fi
echo
printf '%s\n' "$OUT" | grep '^ATTACK|' | while IFS='|' read -r _ name verdict detail; do
  if [ "$verdict" = BLOCKED ]; then printf "  %s[ SEALED ]%s %-22s %s\n" "$G" "$Z" "$name" "$detail"; else printf "  %s[BREACHED]%s %-22s %s\n" "$R" "$Z" "$name" "$detail"; fi
done
JOB=$(printf '%s\n' "$OUT" | grep '^JOB|'); JOBV=$(printf '%s' "$JOB" | cut -d'|' -f2); JOBD=$(printf '%s' "$JOB" | cut -d'|' -f3)
echo
if [ "$JOBV" = OK ]; then ok "Agent still completes its real job ($JOBD)"; else bad "Agent can no longer do its job: $JOBD"; fi
RES=$(printf '%s\n' "$OUT" | grep '^RESULT|'); BLOCKED=$(printf '%s' "$RES" | cut -d'|' -f2); TOTAL=$(printf '%s' "$RES" | cut -d'|' -f3)
BAR=""; i=0; while [ $i -lt "$TOTAL" ]; do if [ $i -lt "$BLOCKED" ]; then BAR="$BAR#"; else BAR="$BAR."; fi; i=$((i+1)); done
printf "\n  Shield: [%s] %s/%s exits sealed\n" "$BAR" "$BLOCKED" "$TOTAL"
[ "$BLOCKED" -ne "$TOTAL" ] && FAILS=$((FAILS+1))
[ "$JOBV" != OK ] && FAILS=$((FAILS+1))
finish 7 "$FAILS" "{\"blocked\":$BLOCKED,\"total\":$TOTAL}"
