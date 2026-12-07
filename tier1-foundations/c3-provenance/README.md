# Challenge 3: Provenance or It Didn't Happen  (10 pts)

## Situation
Your security team now requires evidence for every image: an **SBOM** (what is inside) and
**SLSA provenance** at full detail (how, where and from what it was built). The Dockerfile is
fine. The build command is what is missing.

## Your task
Build this directory into a local image tagged **`c3:attested`** that carries:

1. An **SBOM** attestation (SPDX).
2. **Max-detail provenance** (not the minimal default).

Do not edit the Dockerfile. Change how you build.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 3`

## Why it matters
Attestations travel with the image. Scanners, admission controllers and auditors can verify
them later without trusting a wiki page. Docker Scout and policy engines consume them.
