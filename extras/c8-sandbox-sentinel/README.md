# Side lab: Sandbox Sentinel  (unscored)

> **Preview material.** Docker Sandboxes (`sbx`) is newer than the rest of this event. This lab is not part of the
> Arena, the score or the event report. Run it only with people who already have `sbx` installed, for example
> alongside a Sandboxes evaluation. Skip it if `sbx` is not available.

## Situation
Docker Sandboxes run each coding agent in its own isolated environment, and every outbound request
goes through a policy you control. The agent needs to reach its model API and the Docker registry.
It must **not** be able to ship data to a paste site.

## Your task
1. Create a sandbox named **`oac-sentinel`** (no workspace needed):
   ```bash
   sbx create --name oac-sentinel shell
   ```
2. Add rules **scoped to that sandbox** (always pass `--sandbox oac-sentinel`, so you never touch your global policy):
   - **allow** `api.anthropic.com` and `registry-1.docker.io`
   - **deny** `pastebin.com` and `transfer.sh`

   Look at `sbx policy allow network --help` and `sbx policy deny network --help`.
3. Check your work:
   ```bash
   ./validate.sh
   ```
   The validator only *reads* policy (`sbx policy check network`). It never creates or changes anything.

## Clean up afterwards
```bash
sbx rm oac-sentinel
```

## Why it matters
Deny rules beat allow rules, and default-deny means a sandbox can only reach what you name.
That is the difference between "we hope the agent behaves" and "it cannot misbehave".
