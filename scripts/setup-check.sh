#!/usr/bin/env bash
# Run this before the clock starts. Required items must pass; optional items unlock bonuses.
cd "$(dirname "$0")/.." || exit 1
. lib/common.sh
hdr "Operation Agent Containment: setup check"
REQ_FAIL=0
req()  { if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1"; REQ_FAIL=$((REQ_FAIL+1)); fi; }
opt()  { if eval "$2" >/dev/null 2>&1; then ok "$1"; else warn "$1  (optional: $3)"; fi; }

info "Required"
req "Docker CLI installed"                 "docker --version"
req "Docker daemon running"                "docker info"
req "Docker Compose v2 available"          "docker compose version"
req "Docker Buildx available"              "docker buildx version"
req "python3 available (validators)"       "python3 --version"
req "curl available"                       "curl --version"
req "Can pull/run images (alpine:3.21)"    "docker run --rm ${REGISTRY}/alpine:3.21 true"
if [ -n "$PLAYER" ]; then
  req "Joined the Arena as '$PLAYER'"      "curl -sf -m 4 $ARENA_URL/api/health"
else
  warn "You have not joined yet: ./join.sh \"Your Name\" http://<host>:9000"
fi
echo
info "Optional (bonuses)"
opt "containerd image store (best attestation support)" "docker info --format '{{.DriverStatus}}' | grep -q containerd" "enable in Docker Desktop settings"
opt "Docker Scout CLI  (Challenge 1 bonus)"          "docker scout version"         "bundled with Docker Desktop"
opt "Docker Model Runner (Challenge 4 bonus)"        "docker model status"          "docker desktop enable model-runner"
opt "kind + kubectl (optional KinD side lab)"          "kind version && kubectl version --client" "brew install kind kubectl"
opt "Docker MCP Toolkit (Challenge 6 extension)"     "docker mcp --version"         "Docker Desktop > Beta features"
echo
if [ "$REQ_FAIL" -eq 0 ]; then printf "  %sReady. Good luck, operator.%s\n\n" "$B$G" "$Z"; else printf "  %s%d required check(s) failed. Ask the host.%s\n\n" "$R" "$REQ_FAIL" "$Z"; fi
exit "$REQ_FAIL"
