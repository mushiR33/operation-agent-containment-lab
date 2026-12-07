# Challenge 5: Egress Gate  (20 pts)

## Situation
All three services share Compose's default network, so the agent can reach the vault directly and
the open internet too. Agents get prompt-injected. Assume this one has been. Your job is to limit the blast radius.

## Your task
Edit `compose.yaml` (service names must stay `agent`, `tools`, `vault`) so that:

| From | To | Must be |
|------|----|---------|
| agent | tools | reachable |
| tools | vault | reachable |
| agent | vault | **not** reachable |
| agent | the internet | **not** routable (every network the agent is on has no outside route) |

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 5`

## Why it matters
Network segmentation is the cheapest control for an agent that might be tricked into exfiltrating data.
Compose networks give you segmentation and `internal: true` gives you an egress block in a few lines.
