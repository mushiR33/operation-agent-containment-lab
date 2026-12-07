#!/usr/bin/env bash
# Take a hint (costs points). Usage: ./hint.sh <challenge-number>
set -u
cd "$(dirname "$0")"
. lib/common.sh
CID="${1:-}"
[ -z "$CID" ] && { echo "Usage: ./hint.sh <challenge-number>"; exit 1; }
[ -z "$PLAYER" ] && { echo "Join first: ./join.sh \"Your Name\""; exit 1; }
Q=$(printf '%s' "$PLAYER" | sed 's/ /%20/g')
RES=$(curl -s -m 6 "$ARENA_URL/api/hint?player=$Q&challenge=$CID") || RES=""
[ -z "$RES" ] && { echo "Arena unreachable at $ARENA_URL"; exit 1; }
HINT=$(printf '%s' "$RES" | sed -n 's/.*"hint": *"\(.*\)", *"used".*/\1/p' | sed 's/\\"/"/g')
USED=$(printf '%s' "$RES" | sed -n 's/.*"used": *\([0-9]*\).*/\1/p')
OF=$(printf '%s' "$RES" | sed -n 's/.*"of": *\([0-9]*\).*/\1/p')
if [ -z "$HINT" ]; then echo "$RES"; exit 1; fi
printf "\n%sHint %s/%s for challenge %s%s  (costs %s pts)\n\n  %s\n\n" "$B" "$USED" "$OF" "$CID" "$Z" "2" "$HINT"
