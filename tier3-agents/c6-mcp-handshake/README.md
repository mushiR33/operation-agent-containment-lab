# Challenge 6: MCP Handshake  (30 pts)

## Situation
The in-house `trade-ops` MCP server lets agents look up trade settlement status. In the MCP Gateway
(or any MCP client) it never completes the handshake. No error, just silence or a parse failure.
Four separate bugs are hiding in this directory: some in the Dockerfile, some in the server.

## Your task
Make the container speak MCP over **stdio**. The validator runs it with `docker run -i`, then:

1. sends `initialize` and expects a valid reply,
2. sends `tools/list` and expects every tool to declare an `inputSchema`,
3. calls `trade_status` for trade `T-1001` and expects `SETTLED`.

The validator tells you exactly which step failed and why. Read it.

## Bonus: Hardened MCP (+5)
The server must also work with `--read-only --cap-drop ALL --security-opt no-new-privileges --user 10001:10001`.
A tool server should never need more.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 6`

## Where this goes next
Once it works, this is the shape of server you would register behind Docker's MCP Gateway so that
every tool call is authenticated, authorized and logged in one place.
