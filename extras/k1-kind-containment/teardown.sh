#!/usr/bin/env bash
# Removes the lab cluster and image. Only ever touches the cluster named oac-lab.
cd "$(dirname "$0")" || exit 1
CLUSTER="${OAC_KIND_CLUSTER:-oac-lab}"
kind delete cluster --name "$CLUSTER"
docker rmi oac-agent:lab >/dev/null 2>&1 || true
