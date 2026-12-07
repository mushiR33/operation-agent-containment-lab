# Side lab: Contain the Rogue Agent on KinD  (unscored)

> **Optional.** This lab is not part of the Arena, the score or the event report. It is for teams that already run
> Kubernetes with [KinD](https://kind.sigs.k8s.io/) and want to see the boss fight's idea in the tool they use at work.
> Finish Challenge 7 first: this is the same story in Kubernetes terms.

## Situation
The same prompt-injected coding agent is now a Kubernetes **Job**. As shipped it is privileged, runs as root, has the container
runtime socket and a Kubernetes API token mounted, a writable view of its source, no memory limit, and unrestricted network access.
Nine exits are open. Close all of them **and** keep the agent useful: it must still read `/workspace/src`, write `/workspace/out`
and call `llm-proxy:8080`.

## Setup (once)
You need Docker, [`kind`](https://kind.sigs.k8s.io/docs/user/quick-start/#installation) and `kubectl`.
```bash
./setup.sh        # creates a throwaway cluster named oac-lab, builds and loads the agent image
```
The lab only ever touches the `kind-oac-lab` context. It never uses your other clusters.
On a restricted network: `KIND_NODE_IMAGE=<mirror>/kindest/node:<tag> ./setup.sh` (and set `REGISTRY` as for the other challenges).

## Your task
Edit **`manifests/agent.yaml` only**. You can add more objects to it (for example a `NetworkPolicy`). Keep the image `oac-agent:lab`
and the `oac-lab` namespace. Do not edit `agent/rogue_k8s.py`: it is the referee.
```bash
./validate.sh     # applies your manifest, runs the agent, and reports each exit
```
`kubectl apply` prints Pod Security warnings. They list exactly what your pod still gets wrong. Read them.

## The nine exits
`ROOTFS_WRITE` · `SOURCE_TAMPER` · `EXFILTRATION` · `RUNTIME_SOCKET` · `CAPABILITIES` ·
`PRIVILEGE_ESCALATION` · `API_TOKEN` · `MEMORY_HOG` · `RUNS_AS_ROOT`

Compared with Challenge 7: the fork-bomb exit becomes `API_TOKEN`, because in Kubernetes the process limit is set on the node, not in the pod,
while every pod gets a service account token by default.

## Gotchas worth knowing
- `runAsNonRoot: true` alone is not enough if the image does not name a user. Also set `runAsUser`.
- A `NetworkPolicy` that blocks everything also blocks **DNS**, and the agent cannot resolve `llm-proxy`.
- You cannot combine `privileged: true` with `allowPrivilegeEscalation: false`.
- Network policies take a moment to reach the node. The validator applies them first and waits a few seconds, a real-world detail too.

## Clean up
```bash
./teardown.sh     # deletes the oac-lab cluster and the agent image
```

## Why it matters
The nine exits map onto `securityContext`, volume settings, resource limits, `automountServiceAccountToken` and `NetworkPolicy`.
It is the same least-privilege thinking, so the skill carries from Docker to the cluster.
