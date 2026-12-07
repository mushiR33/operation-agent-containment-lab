#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need python3
hdr "Challenge 6: MCP Handshake"
FAILS=0; IMG="oac-c6:test"; HARD=false
trap 'docker rmi -f "$IMG" >/dev/null 2>&1' EXIT
info "Building..."
if docker build -q -t "$IMG" --build-arg "REGISTRY=$REGISTRY" . >/tmp/oac-c6-build.log 2>&1; then ok "Image builds"; else bad "Build failed:"; tail -6 /tmp/oac-c6-build.log | sed 's/^/        /'; finish 6 1; exit 1; fi
info "Speaking MCP to the container over stdio..."
RES=$(python3 ../../lib/mcp_probe.py "$IMG"); RC=$?
if [ "$RC" -eq 0 ]; then
  ok "initialize, tools/list and tools/call all succeeded"
else
  STEP=$(printf '%s' "$RES" | python3 -c 'import json,sys;print(json.load(sys.stdin).get("step"))' 2>/dev/null)
  ERR=$(printf '%s' "$RES" | python3 -c 'import json,sys;print(json.load(sys.stdin).get("error"))' 2>/dev/null)
  bad "Handshake failed at step '${STEP:-?}'"; printf '        %s\n' "${ERR:-$RES}"; FAILS=$((FAILS+1))
fi
if [ "$FAILS" -eq 0 ]; then
  if python3 ../../lib/mcp_probe.py "$IMG" --read-only --cap-drop ALL --security-opt no-new-privileges --user 10001:10001 >/dev/null 2>&1; then
    HARD=true; ok "Bonus: also works read-only, no capabilities, non-root"
  else info "Not hardened yet (needs to run read-only, cap-drop ALL, non-root). Bonus skipped."; fi
fi
finish 6 "$FAILS" "{\"bonus_hardened_mcp\":$HARD}"
