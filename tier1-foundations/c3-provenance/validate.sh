#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need python3
hdr "Challenge 3: Provenance or It Didn't Happen"
FAILS=0
if ! docker image inspect c3:attested >/dev/null 2>&1; then
  bad "Image c3:attested not found. Build it first (see README)."; finish 3 1; exit 1
fi
ok "Image c3:attested exists"
RES=$(python3 ../../lib/attscan.py c3:attested)
echo "$RES" | grep -q '"error"' && { bad "Could not inspect: $RES"; finish 3 1; exit 1; }
if echo "$RES" | grep -q '"sbom": true'; then ok "SBOM (SPDX) attestation present"; else bad "No SBOM attestation found"; FAILS=$((FAILS+1)); fi
if echo "$RES" | grep -q '"provenance_max": true'; then ok "Max-detail provenance present"
elif echo "$RES" | grep -q '"provenance": true'; then bad "Provenance is present but minimal. You need mode=max."; FAILS=$((FAILS+1))
else bad "No provenance attestation found"; FAILS=$((FAILS+1)); fi
finish 3 "$FAILS" '{}'
