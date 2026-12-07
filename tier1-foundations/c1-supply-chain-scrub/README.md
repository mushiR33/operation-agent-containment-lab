# Challenge 1: Supply Chain Scrub  (10 pts)

## Situation
`trade-recon` is about to ship. The image is huge, it runs as root, it carries a compiler,
git and an editor into production, and its base tag floats. Every one of those is a finding
in a security review.

## Your task
Rewrite the `Dockerfile` so that the image:

1. Uses **multi-stage** build (at least two `FROM` lines).
2. Pins every base image to a **specific version tag** (no untagged or floating tags such as `alpine`).
3. Runs as a **non-root user**.
4. Is **under 50 MB**.
5. Still answers `GET /` with `"status":"healthy"` on port 8080.

Keep the `ARG REGISTRY` line at the top.

## Bonuses
- **Featherweight**: image under 20 MB (+5).
- **Scout Clean**: zero critical or high CVEs according to `docker scout` (+5, only if Scout is available to you). Remember: a Go binary carries its standard library with it.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 1`
