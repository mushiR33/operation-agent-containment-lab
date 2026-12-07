#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need curl; need python3
hdr "Challenge 1: Supply Chain Scrub"
FAILS=0; IMG="oac-c1:test"; CNAME="oac-c1-check"
cleanup() { docker rm -f "$CNAME" >/dev/null 2>&1; docker rmi -f "$IMG" >/dev/null 2>&1; }
trap cleanup EXIT

# 1. Static checks on the Dockerfile
FROMS=$(grep -iE '^[[:space:]]*FROM[[:space:]]' Dockerfile | grep -v '^[[:space:]]*#')
NFROM=$(printf '%s\n' "$FROMS" | grep -c .)
if [ "$NFROM" -ge 2 ]; then ok "Multi-stage build ($NFROM stages)"; else bad "Single-stage build. Separate the build environment from the runtime image."; FAILS=$((FAILS+1)); fi
UNPINNED=""
STAGES=""
while IFS= read -r line; do
  [ -z "$line" ] && continue
  ref=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*[Ff][Rr][Oo][Mm][[:space:]]+(--[^[:space:]]+[[:space:]]+)*//' | awk '{print $1}')
  alias=$(printf '%s' "$line" | sed -nE 's/.*[[:space:]][Aa][Ss][[:space:]]+([^[:space:]]+).*/\1/p')
  case "$ref" in scratch) ;; *)
    if printf '%s\n' "$STAGES" | grep -qx "$ref"; then :; 
    elif printf '%s' "$ref" | grep -qE '@sha256:[0-9a-f]{64}|:[0-9][A-Za-z0-9._-]*$'; then :;
    else UNPINNED="$UNPINNED $ref"; fi;; esac
  [ -n "$alias" ] && STAGES="$STAGES
$alias"
done <<< "$FROMS"
if [ -z "$UNPINNED" ]; then ok "Every base image is pinned to a version or digest"; else bad "Floating base image(s):$UNPINNED"; FAILS=$((FAILS+1)); fi

# 2. Build
info "Building (this is the slow step the first time)..."
if docker build -q -t "$IMG" --build-arg "REGISTRY=$REGISTRY" . >/tmp/oac-c1-build.log 2>&1; then ok "Image builds"; else bad "Build failed. Last lines:"; tail -8 /tmp/oac-c1-build.log | sed 's/^/        /'; finish 1 $((FAILS+1)); exit 1; fi

# 3. Non-root
USR=$(docker image inspect -f '{{.Config.User}}' "$IMG")
case "$USR" in ""|root|0|0:*|root:*) bad "Image runs as root (USER is '${USR:-unset}')"; FAILS=$((FAILS+1));; *) ok "Runs as non-root user ($USR)";; esac

# 4. Size
BYTES=$(docker image inspect -f '{{.Size}}' "$IMG"); MB=$(( BYTES / 1000000 ))
if [ "$BYTES" -lt 50000000 ]; then ok "Image size ${MB} MB (limit 50 MB)"; else bad "Image is ${MB} MB. Limit is 50 MB."; FAILS=$((FAILS+1)); fi
FEATHER=false; [ "$BYTES" -lt 20000000 ] && { FEATHER=true; ok "Bonus: Featherweight (<20 MB)"; }

# 5. It still works
PORT=$(free_port)
if docker run -d --name "$CNAME" -p "127.0.0.1:$PORT:8080" "$IMG" >/dev/null 2>&1 && wait_http "http://127.0.0.1:$PORT/" 10 && curl -s "http://127.0.0.1:$PORT/" | grep -q '"status":"healthy"'; then
  ok "Service answers healthy on :8080"
else bad "Container did not answer healthy on port 8080"; docker logs "$CNAME" 2>&1 | tail -5 | sed 's/^/        /'; FAILS=$((FAILS+1)); fi

# 6. Optional bonus: Docker Scout
SCOUT=false
if [ "$FAILS" -eq 0 ] && docker scout version >/dev/null 2>&1; then
  info "Scout: checking critical/high CVEs (skipped silently if Scout is unavailable)..."
  if command -v timeout >/dev/null 2>&1; then T="timeout 90"; else T=""; fi
  $T docker scout cves --only-severity critical,high --exit-code "local://$IMG" >/dev/null 2>&1; RC=$?
  if [ "$RC" -eq 0 ]; then SCOUT=true; ok "Bonus: Scout Clean (0 critical/high CVEs)"; elif [ "$RC" -eq 2 ]; then info "Scout found critical/high CVEs. Try a newer or hardened base."; else info "Scout unavailable here. Bonus skipped."; fi
fi

finish 1 "$FAILS" "{\"size_mb\":$MB,\"bonus_featherweight\":$FEATHER,\"bonus_scout_clean\":$SCOUT}"
