# Operation Agent Containment

**A Docker hackathon for the age of AI agents.**

An AI coding agent inside your pipeline has been prompt-injected. It is leaking secrets, probing for a way out,
and your supply chain has no paperwork. You have 90 minutes to harden the foundations, bring the model home,
fix the tooling and contain the agent, without breaking the work it is there to do.

Welcome, operator. Each fix you make earns a **flag** (a secret code) and points. Capture as many as you can in 90 minutes.

Each challenge is a broken project plus a `validate.sh`. Fix it, run the validator, and the **Arena** (a live
scoreboard) issues your flag and your points. Flags are not in the files. You have to earn them.

## What you will touch

| Tier | # | Challenge | Docker capability | Points |
|------|---|-----------|-------------------|--------|
| 1 · Trusted Foundations | 1 | Supply Chain Scrub | Multi-stage, non-root, minimal images, Scout | 10 |
| | 2 | Leaky Layers | BuildKit secrets | 10 |
| | 3 | Provenance or It Didn't Happen | SBOM and SLSA provenance attestations | 10 |
| 2 · Compose & Local AI | 4 | Local Brain | Docker Model Runner, Compose `models:` | 20 |
| | 5 | Egress Gate | Compose network segmentation | 20 |
| 3 · Agent Governance | 6 | MCP Handshake | MCP servers over stdio | 30 |
| | 7 | **Contain the Rogue Agent** (boss) | cgroups, capabilities, mounts, least privilege | 50 |
| | | **Total from flags** | | **150** |

## Scoring

| Source | Points |
|--------|--------|
| Flags (challenges 1 to 7) | 150 |
| Bonuses: Featherweight +5, Scout Clean +5, Ran Locally +5, Hardened MCP +5, Flawless boss +10 | 30 |
| **Maximum for any operator** | **180** |
| First blood: +5 on each challenge you solve before anyone else (7 challenges) | up to 35 |
| Clear bonus: first three to finish every challenge get +25 / +15 / +10 | up to 25 |
| **Theoretical ceiling** (fastest operator, every bonus, no hints) | **240** |

Hints cost 2 points each (never more than 60% of a challenge's points). The scoreboard shows the maximum so you always know how far you are from it.
Some bonuses depend on your machine: Scout Clean needs Docker Scout and Ran Locally needs Docker Model Runner. If you do not have them, 150 plus the bonuses you can reach is a full score.

## Getting started

Each challenge folder contains a `README.md` (the problem), the broken files to fix, and a `validate.sh` that checks your work and reveals your flag.

```bash
# 1. Join (your host gives you the Arena address)
./join.sh "Your Name" http://<arena-host>:9000

# 2. Check your machine
./scripts/setup-check.sh

# 3. Pick a challenge, read its README, fix it, then:
cd tier1-foundations/c1-supply-chain-scrub
./validate.sh
```

**Track your progress:** the Arena scoreboard updates every time you run a `validate.sh`. `./join.sh` prints your personal link (`/?player=Your%20Name`); open it to see your row highlighted.

Windows: run everything from a WSL terminal with Docker Desktop's WSL integration on.

If your network uses an internal registry mirror, set it once and every Dockerfile and compose file honours it:

```bash
export REGISTRY=registry.internal.example.com/dockerhub-mirror/library
```

## Rules

1. Work solo or in pairs.
2. If your network blocks Docker Hub, use your internal registry mirror by setting `REGISTRY` (see above). Do not pull from unapproved sources.
3. Edit the files the challenge tells you to. Do not edit the validators or the referee (`agent/rogue.py`). The boss checks.
4. `./hint.sh <n>` reveals the next hint for challenge *n* and costs points.
5. Ask the host if you are blocked by your environment (not by the puzzle).
6. Have fun. The goal is to leave knowing how to do this in your own repos on Monday.

## When time is called

1. Stop where you are. Nothing is lost: the Arena has recorded every flag and timestamp.
2. Keep the scoreboard open. The host will announce the winners, then walk through the boss fight and the solutions.
3. Leave your containers and images as they are until the host says the debrief is over.

**Good luck, operator. The agent is already probing.**

## Layout

```
operation-agent-containment/
├── tier1-foundations/   c1-supply-chain-scrub  c2-leaky-layers  c3-provenance
├── tier2-compose-ai/    c4-local-brain  c5-egress-gate
├── tier3-agents/        c6-mcp-handshake  c7-rogue-agent
├── extras/              optional, unscored side labs: k1-kind-containment (the boss on KinD), c8-sandbox-sentinel (Sandboxes preview)
├── lib/                 shared validator helpers (layer scanner, attestation reader, MCP probe)
├── scripts/             setup-check.sh  (selftest.sh is host-only)
├── join.sh  hint.sh     participant commands
└── arena/               host-only: scoreboard, flag authority, event report (do not give to participants)
```
