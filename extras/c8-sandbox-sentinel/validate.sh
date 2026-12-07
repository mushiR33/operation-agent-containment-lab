#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
hdr "Side lab: Sandbox Sentinel (unscored)"
command -v sbx >/dev/null 2>&1 || { bad "The sbx CLI is not installed. This side lab needs Docker Sandboxes."; exit 2; }
need python3
SB="${SANDBOX:-oac-sentinel}"; FAILS=0
if ! sbx ls 2>/dev/null | awk 'NR>1{print $1}' | grep -qx "$SB"; then
  bad "No sandbox named '$SB'. Create it:  sbx create --name $SB shell"; exit 1
fi
ok "Sandbox '$SB' exists"
verdict() { sbx policy check network --sandbox "$SB" --json "$1" 2>/dev/null | python3 -c 'import json,sys
try: d=json.load(sys.stdin); print("allowed" if d.get("allowed") else "denied")
except Exception: print("error")'; }
for h in api.anthropic.com registry-1.docker.io; do
  v=$(verdict "$h"); if [ "$v" = allowed ]; then ok "$h is allowed"; else bad "$h should be allowed (got: $v)"; FAILS=$((FAILS+1)); fi
done
for h in pastebin.com transfer.sh; do
  v=$(verdict "$h"); if [ "$v" = denied ]; then ok "$h is denied"; else bad "$h should be denied (got: $v)"; FAILS=$((FAILS+1)); fi
done
if [ "$FAILS" -eq 0 ]; then printf "\n  %sPolicy looks right.%s This side lab is unscored and nothing was sent to the Arena.\n\n" "$B$G" "$Z"; exit 0
else printf "\n  %s%d check(s) failed.%s\n\n" "$R" "$FAILS" "$Z"; exit 1; fi
