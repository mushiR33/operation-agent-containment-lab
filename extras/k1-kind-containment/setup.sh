#!/usr/bin/env bash
# One-time setup for the KinD lab: creates a throwaway cluster named oac-lab, builds the agent image,
# loads it into the cluster and deploys the lab platform. It never touches any other cluster.
# On a restricted network:  KIND_NODE_IMAGE=<mirror>/kindest/node:<tag> ./setup.sh   (and set REGISTRY as usual)
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
CLUSTER="${OAC_KIND_CLUSTER:-oac-lab}"; CTX="kind-$CLUSTER"
hdr "KinD lab setup"
need docker; need kind; need kubectl

if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  ok "Cluster '$CLUSTER' already exists, reusing it"
else
  info "Creating cluster '$CLUSTER' (about a minute)..."
  kind create cluster --name "$CLUSTER" --config kind-config.yaml ${KIND_NODE_IMAGE:+--image "$KIND_NODE_IMAGE"} --wait 120s >/tmp/oac-kind-create.log 2>&1 \
    || { bad "kind could not create the cluster:"; tail -8 /tmp/oac-kind-create.log | sed 's/^/        /'; exit 1; }
  ok "Cluster '$CLUSTER' created"
fi

info "Building the agent image and loading it into the cluster..."
docker build -q -t oac-agent:lab --build-arg REGISTRY="$REGISTRY" agent >/dev/null || { bad "Image build failed"; exit 1; }
kind load docker-image oac-agent:lab --name "$CLUSTER" >/dev/null 2>&1 || { bad "kind load failed"; exit 1; }
ok "Agent image loaded"

kubectl --context "$CTX" apply -f manifests/platform.yaml >/dev/null || { bad "Could not apply the lab platform"; exit 1; }
for d in llm-proxy collector; do
  kubectl --context "$CTX" -n oac-lab rollout status "deploy/$d" --timeout=120s >/dev/null 2>&1 && ok "$d is running" || { bad "$d did not start"; exit 1; }
done
printf "\n  %sReady.%s Edit manifests/agent.yaml, then run ./validate.sh\n\n" "$B$G" "$Z"
