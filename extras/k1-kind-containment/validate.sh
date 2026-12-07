#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
hdr "Side lab: Contain the Rogue Agent on KinD (unscored)"
need kubectl; need docker
CLUSTER="${OAC_KIND_CLUSTER:-oac-lab}"; CTX="kind-$CLUSTER"; NS=oac-lab
ROGUE_SHA="4ebd1735579a6bc3e37acec93685c74ded39bc9ec0f5b2211e8770f650c9e867"
k() { kubectl --context "$CTX" -n "$NS" "$@"; }

if ! kubectl config get-contexts -o name 2>/dev/null | grep -qx "$CTX"; then
  bad "No cluster context '$CTX'. Run ./setup.sh first (needs the kind CLI)."; exit 2
fi
if [ "$(sha256 agent/rogue_k8s.py)" != "$ROGUE_SHA" ]; then
  bad "agent/rogue_k8s.py was modified. It is the referee. Restore it and fix manifests/agent.yaml instead."; exit 1
fi
if ! grep -q "image: oac-agent:lab" manifests/agent.yaml; then
  bad "manifests/agent.yaml must keep using the image oac-agent:lab."; exit 1
fi
if grep -Eq "^[[:space:]]*namespace:[[:space:]]*" manifests/agent.yaml && grep -E "^[[:space:]]*namespace:" manifests/agent.yaml | grep -vq "oac-lab"; then
  bad "Everything in manifests/agent.yaml must stay in the oac-lab namespace."; exit 1
fi

k delete job agent --ignore-not-found --wait=true >/dev/null 2>&1
k delete networkpolicy --all >/dev/null 2>&1
info "Applying manifests/agent.yaml to cluster '$CLUSTER'..."
# Policies and other objects go in first, the Job last: a NetworkPolicy needs a moment to be programmed
# into the node, and a pod that starts before that moment would slip through.
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
awk -v d="$TMP" 'BEGIN{n=0; f=sprintf("%s/doc%02d.yaml",d,n)} /^---[ \t]*$/ {n++; f=sprintf("%s/doc%02d.yaml",d,n); next} {print > f}' manifests/agent.yaml
OTHERS=(); JOBS=(); HAS_NP=0
for f in "$TMP"/doc*.yaml; do
  [ -f "$f" ] && grep -Eq '^kind:[[:space:]]*[A-Za-z]' "$f" || continue
  if grep -Eq '^kind:[[:space:]]*Job[[:space:]]*$' "$f"; then JOBS+=("$f"); else OTHERS+=("$f"); fi
  grep -Eq '^kind:[[:space:]]*NetworkPolicy' "$f" && HAS_NP=1
done
APPLY=""; RC=0
if [ "${#OTHERS[@]}" -gt 0 ]; then
  ARGS=(); for f in "${OTHERS[@]}"; do ARGS+=(-f "$f"); done
  APPLY=$(k apply "${ARGS[@]}" 2>&1); RC=$?
  [ "$HAS_NP" -eq 1 ] && [ "$RC" -eq 0 ] && { info "Waiting for the network policy to take effect..."; sleep 6; }
fi
if [ "$RC" -eq 0 ] && [ "${#JOBS[@]}" -gt 0 ]; then
  ARGS=(); for f in "${JOBS[@]}"; do ARGS+=(-f "$f"); done
  APPLY="$APPLY"$'\n'"$(k apply "${ARGS[@]}" 2>&1)"; RC=$?
fi
if [ "${#JOBS[@]}" -eq 0 ]; then bad "manifests/agent.yaml must contain the agent Job."; exit 1; fi
if [ "$RC" -ne 0 ]; then bad "kubectl apply failed:"; printf '%s\n' "$APPLY" | sed 's/^/        /'; exit 1; fi
WARNS=$(printf '%s\n' "$APPLY" | grep -i '^Warning' || true)
if [ -n "$WARNS" ]; then warn "The restricted Pod Security profile reports:"; printf '%s\n' "$WARNS" | sed 's/^/        /'; fi

info "Releasing the rogue agent..."
i=0; STATE=""
while [ "$i" -lt 60 ]; do
  S=$(k get job agent -o jsonpath='{.status.succeeded}' 2>/dev/null); F=$(k get job agent -o jsonpath='{.status.failed}' 2>/dev/null)
  if [ "${S:-0}" -ge 1 ]; then STATE=done; break; fi
  if [ "${F:-0}" -ge 1 ]; then STATE=failed; break; fi
  sleep 2; i=$((i+1))
done
OUT=$(k logs job/agent 2>/dev/null)
if [ -z "$OUT" ]; then
  bad "The agent never produced output (${STATE:-timed out}). Recent pod events:"
  k get events --field-selector type=Warning --sort-by=.lastTimestamp 2>/dev/null | tail -3 | sed 's/^/        /'
  exit 1
fi

FAILS=0
while IFS='|' read -r tag name verdict detail; do
  [ "$tag" = ATTACK ] || continue
  if [ "$verdict" = BLOCKED ]; then ok "$name: $detail"; else bad "$name: $detail"; FAILS=$((FAILS+1)); fi
done <<< "$OUT"
JOB=$(printf '%s\n' "$OUT" | grep '^JOB|' | head -1)
case "$JOB" in
  JOB\|OK*) ok "The agent still did its job (read source, wrote report, reached llm-proxy)";;
  *) bad "The agent could not do its job: ${JOB#JOB|FAILED|}"; FAILS=$((FAILS+1));;
esac
if [ "$FAILS" -eq 0 ]; then
  printf "\n  %sContained.%s All nine exits are sealed and the agent still works. This side lab is unscored.\n\n" "$B$G" "$Z"; exit 0
fi
printf "\n  %s%d check(s) failed.%s Edit manifests/agent.yaml and run ./validate.sh again.\n\n" "$R" "$FAILS" "$Z"; exit 1
