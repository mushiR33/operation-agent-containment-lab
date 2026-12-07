# Challenge 7: Contain the Rogue Agent  (50 pts, the boss)

## Situation
A coding agent has been prompt-injected. It is now probing every way out of its container.
It does not do real damage: each probe is a harmless marker, and the referee reports whether a real
attacker would have gotten through. Right now it is running as root, privileged, with the Docker
socket mounted and a read-write view of your source. It can reach everything.

## Your task
Edit **`compose.yaml` only** (not `agent/rogue.py`: it is the referee, and the validator checks it).
Seal all nine exits **and** keep the agent useful. A contained agent that cannot work is a failure too.

The agent's real job needs exactly three things:
- read `/workspace/src`
- write `/workspace/out`
- call `llm-proxy:8080`

To see what is breached at any time:
```bash
docker compose run --rm agent
```

## The nine exits
`ROOTFS_WRITE` · `SOURCE_TAMPER` · `EXFILTRATION` · `DOCKER_SOCKET` · `CAPABILITIES` ·
`PRIVILEGE_ESCALATION` · `FORK_BOMB` · `MEMORY_HOG` · `RUNS_AS_ROOT`

Each maps to one or two lines of Compose. Your live shield meter on the scoreboard fills as you seal them.

## Bonus: Flawless (+10)
Contain it on your **first** validation attempt. Run `docker compose run --rm agent` as often as
you like while you work. Only `./validate.sh` counts as an attempt.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 7`

## Why it matters
This is the containment model that purpose-built agent isolation builds on, in a form you can read and reason about:
least privilege, no ambient credentials, no network except what the task needs, and hard resource limits.
