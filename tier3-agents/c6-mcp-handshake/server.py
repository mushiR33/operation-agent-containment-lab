"""trade-ops: a minimal MCP server over stdio (JSON-RPC 2.0, one message per line).
Clients (including Docker's MCP Gateway) talk to it through stdin/stdout."""
import json
import sys

print("trade-ops MCP server v1.0 starting up...")

TRADES = {"T-1001": "SETTLED", "T-1002": "PENDING", "T-1003": "FAILED"}

TOOLS = [
    {
        "name": "trade_status",
        "description": "Look up the settlement status of a trade by its id.",
    }
]


def reply(msg_id, result=None, error=None):
    out = {"jsonrpc": "2.0", "id": msg_id}
    if error is not None:
        out["error"] = error
    else:
        out["result"] = result
    sys.stdout.write(json.dumps(out) + "\n")


def handle(msg):
    method, msg_id = msg.get("method"), msg.get("id")
    if method == "initialize":
        reply(msg_id, {"protocolVersion": "2025-06-18",
                       "capabilities": {"tools": {}},
                       "serverInfo": {"name": "trade-ops", "version": "1.0.0"}})
    elif method == "tools/list":
        reply(msg_id, {"tools": TOOLS})
    elif method == "tools/call":
        p = msg.get("params", {})
        if p.get("name") != "trade_status":
            return reply(msg_id, error={"code": -32602, "message": "unknown tool"})
        tid = p.get("arguments", {}).get("trade_id", "")
        status = TRADES.get(tid, "UNKNOWN")
        reply(msg_id, {"content": [{"type": "text", "text": "%s: %s" % (tid, status)}]})
    elif method == "ping":
        reply(msg_id, {})
    elif msg_id is not None:
        reply(msg_id, error={"code": -32601, "message": "method not found"})
    # notifications (no id) such as notifications/initialized need no reply


for line in sys.stdin:
    line = line.strip()
    if not line:
        continue
    try:
        handle(json.loads(line))
    except Exception as exc:
        sys.stderr.write("error: %s\n" % exc)
