#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need python3
hdr "Challenge 2: Leaky Layers"
FAILS=0; IMG="oac-c2:test"; TOKEN=$(tr -d '\n' < secrets/token.txt)
trap 'docker rmi -f "$IMG" >/dev/null 2>&1' EXIT

if grep -qE '^[[:space:]]*(COPY|ADD)[[:space:]].*token' Dockerfile; then
  bad "Dockerfile still COPYs the token into the build"; FAILS=$((FAILS+1))
else ok "Token is not copied into the build context stage"; fi
if grep -qE '^[[:space:]]*(ARG|ENV)[[:space:]]+[A-Za-z_]*(TOKEN|SECRET|KEY)' Dockerfile; then
  bad "A token-like ARG/ENV is declared. ARG and ENV values are stored in image metadata."; FAILS=$((FAILS+1))
else ok "No token-like ARG/ENV"; fi

info "Building with the token supplied as a BuildKit secret..."
if DOCKER_BUILDKIT=1 docker build -q -t "$IMG" --build-arg "REGISTRY=$REGISTRY" --secret id=api_token,src=secrets/token.txt . >/tmp/oac-c2-build.log 2>&1; then
  ok "Image builds"
else
  bad "Build failed. Last lines:"; tail -8 /tmp/oac-c2-build.log | sed 's/^/        /'; finish 2 $((FAILS+1)); exit 1
fi

OUT=$(docker run --rm "$IMG" 2>/dev/null)
if printf '%s' "$OUT" | grep -q '"authorized":true'; then ok "App config was generated using the token"; else bad "Image does not contain a config with \"authorized\":true"; FAILS=$((FAILS+1)); fi

info "Scanning every layer and the image config for the token..."
SCAN=$(python3 ../../lib/layerscan.py "$IMG" "$TOKEN"); RC=$?
if [ "$RC" -eq 0 ]; then ok "Token not found in any layer or config"
elif [ "$RC" -eq 1 ]; then bad "Token is still recoverable from the image:"; printf '%s\n' "$SCAN" | sed 's/^/        /'; FAILS=$((FAILS+1))
else bad "Scan error: $SCAN"; FAILS=$((FAILS+1)); fi

HIST=$(docker history --no-trunc --format '{{.CreatedBy}}' "$IMG" 2>/dev/null)
if printf '%s' "$HIST" | grep -q "$TOKEN"; then bad "Token appears in docker history"; FAILS=$((FAILS+1)); else ok "Token not visible in docker history"; fi

finish 2 "$FAILS" '{}'
