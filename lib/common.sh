#!/usr/bin/env bash
# Shared helpers for every validate.sh. Source this file; do not run it.
# Validators check your work locally, then ask the Arena to issue the flag.

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$LIB_DIR/.." && pwd)"
# shellcheck disable=SC1091
[ -f "$ROOT/.arena" ] && . "$ROOT/.arena"
ARENA_URL="${ARENA_URL:-http://localhost:9000}"
PLAYER="${PLAYER:-}"
REGISTRY="${REGISTRY:-docker.io/library}"
export REGISTRY

if [ -t 1 ]; then
  B=$'\033[1m'; D=$'\033[2m'; R=$'\033[31m'; G=$'\033[32m'; Y=$'\033[33m'; C=$'\033[36m'; Z=$'\033[0m'
else
  B=""; D=""; R=""; G=""; Y=""; C=""; Z=""
fi

hdr()  { printf "\n%s== %s ==%s\n\n" "$B$C" "$1" "$Z"; }
info() { printf "  %s%s%s\n" "$D" "$1" "$Z"; }
ok()   { printf "  %s[ OK ]%s %s\n" "$G" "$Z" "$1"; }
bad()  { printf "  %s[FAIL]%s %s\n" "$R" "$Z" "$1"; }
warn() { printf "  %s[WARN]%s %s\n" "$Y" "$Z" "$1"; }

need() {
  command -v "$1" >/dev/null 2>&1 || { bad "Missing required tool: $1"; exit 2; }
}

# json_escape: minimal escaping for values we put in metrics.
json_escape() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\n\r'; }

# submit <challenge-id> <passed:true|false> [metrics-json]
# On pass, prints the flag the Arena issues. Honest about being offline.
submit() {
  local cid="$1" passed="$2" metrics="${3:-}"
  [ -z "$metrics" ] && metrics='{}'
  if [ "${OAC_DRY_RUN:-0}" = "1" ]; then
    info "(dry run: not submitted to the Arena)"
    LAST_RESPONSE='{"flag":"FLAG{DRY-RUN}","awarded":0}'
    return 0
  fi
  if [ -z "$PLAYER" ]; then
    warn "You have not joined yet. Run ./join.sh \"Your Name\" so the Arena can credit you."
    return 0
  fi
  local body
  body=$(printf '{"player":"%s","challenge":"%s","passed":%s,"metrics":%s}' \
        "$(json_escape "$PLAYER")" "$cid" "$passed" "$metrics")
  LAST_RESPONSE=$(curl -s -m 8 -X POST "$ARENA_URL/api/submit" -H 'Content-Type: application/json' -d "$body" 2>/dev/null) || LAST_RESPONSE=""
  if [ -z "$LAST_RESPONSE" ]; then
    warn "Could not reach the Arena at $ARENA_URL. Your result is NOT recorded. Check ./join.sh and the network."
    return 1
  fi
  case "$LAST_RESPONSE" in *'"error"'*) bad "Arena says: $LAST_RESPONSE"; return 1;; esac
  return 0
}

# celebrate: show the flag after a passing submit
celebrate() {
  local flag awarded
  flag=$(printf '%s' "$LAST_RESPONSE" | grep -o 'FLAG{[A-Za-z0-9_-]*}' | head -1)
  awarded=$(printf '%s' "$LAST_RESPONSE" | sed -n 's/.*"awarded": *\([0-9-]*\).*/\1/p')
  printf "\n  %s>>> CHALLENGE COMPLETE <<<%s\n" "$B$G" "$Z"
  [ -n "$flag" ] && printf "  Flag: %s%s%s\n" "$B" "$flag" "$Z"
  [ -n "$awarded" ] && [ "$awarded" != "0" ] && printf "  Points awarded: %s%s%s\n" "$B" "$awarded" "$Z"
  case "$LAST_RESPONSE" in *'"first_blood": true'*) printf "  %sFIRST BLOOD! You were the first operator to solve this.%s\n" "$Y" "$Z";; esac
  printf "  %s\n\n" "$(date '+%Y-%m-%d %H:%M:%S')"
}

# finish <cid> <failures> [metrics-json]: one place to report and submit
finish() {
  local cid="$1" fails="$2" metrics="${3:-}"
  if [ "$fails" -eq 0 ]; then
    submit "$cid" true "$metrics" && celebrate
    return 0
  fi
  printf "\n  %s%d check(s) failed.%s Keep going. Need a nudge? ./hint.sh %s (costs points)\n\n" "$R" "$fails" "$Z" "$cid"
  submit "$cid" false "$metrics" >/dev/null 2>&1
  return 1
}

# build_args: pass REGISTRY through to any Dockerfile that declares ARG REGISTRY
build_args() { printf -- '--build-arg\nREGISTRY=%s\n' "$REGISTRY"; }

# free_port: ask the OS for an unused TCP port
free_port() { python3 -c 'import socket;s=socket.socket();s.bind(("",0));print(s.getsockname()[1])'; }

# wait_http <url> <seconds>
wait_http() {
  local url="$1" n="${2:-15}" i=0
  while [ "$i" -lt "$n" ]; do
    curl -fs -m 2 "$url" >/dev/null 2>&1 && return 0
    sleep 1; i=$((i+1))
  done
  return 1
}

# sha256 of a file, on macOS, Linux and WSL
sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
