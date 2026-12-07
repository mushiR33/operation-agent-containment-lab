#!/bin/sh
# Simulates an authenticated fetch at build time. Reads a token file, writes a config.
# The token itself must never end up in the finished image.
set -e
[ -r "$1" ] || { echo "fetch.sh: token file '$1' not readable" >&2; exit 1; }
FP=$(sha256sum "$1" | cut -c1-8)
echo "{\"feed\":\"premium-market-data\",\"authorized\":true,\"token_fingerprint\":\"$FP\"}"
