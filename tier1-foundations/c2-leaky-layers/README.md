# Challenge 2: Leaky Layers  (10 pts)

## Situation
An AI agent's feed token (`secrets/token.txt`) is needed at build time to download
config. Someone copies it in, uses it, then `rm`s it. Security scans the image and finds the
token anyway. Deleting a file in a later layer does not remove it from the image.

## Your task
Fix the `Dockerfile` so that:

1. The build still produces `/etc/app-config` containing `"authorized":true`.
2. The token **does not exist in any layer, in the image config, or in the build history**.

The validator builds your Dockerfile with the token supplied as a BuildKit secret
named `api_token` (`--secret id=api_token,src=secrets/token.txt`) and then scans every layer.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 2`

## Why it matters
Secrets in layers are the most common way credentials leak from container registries.
The same pattern applies to npm tokens, pip index credentials and cloud keys.
