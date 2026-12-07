#!/usr/bin/env python3
"""Speak MCP over stdio to a container and report exactly where the handshake breaks.
usage: mcp_probe.py <image> [extra docker run flags...]"""
import json, queue, subprocess, sys, threading, time

def reader(stream, q):
    for line in iter(stream.readline, ""):
        q.put(line)
    q.put(None)

def main(image, extra):
    cmd = ["docker", "run", "-i", "--rm"] + extra + [image]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
    out_q, err_q = queue.Queue(), queue.Queue()
    threading.Thread(target=reader, args=(p.stdout, out_q), daemon=True).start()
    threading.Thread(target=reader, args=(p.stderr, err_q), daemon=True).start()

    def stderr_tail():
        lines = []
        while not err_q.empty():
            l = err_q.get_nowait()
            if l: lines.append(l.rstrip())
        return " | ".join(lines[-3:])

    def send(obj):
        p.stdin.write(json.dumps(obj) + "\n"); p.stdin.flush()

    def recv(step, want_id, timeout=10):
        end = time.time() + timeout
        while time.time() < end:
            try:
                line = out_q.get(timeout=0.5)
            except queue.Empty:
                continue
            if line is None:
                return None, "%s: container exited before replying. stderr: %s" % (step, stderr_tail() or "(empty)")
            line = line.strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except Exception:
                return None, "%s: stdout contained text that is not JSON: %r. Over stdio, stdout is the protocol. Send logs to stderr." % (step, line[:80])
            if msg.get("id") == want_id:
                return msg, None
        return None, "%s: no reply within %ds. The server may be buffering output or not reading stdin." % (step, timeout)

    def finish(ok, **kw):
        try: p.kill()
        except Exception: pass
        print(json.dumps(dict(ok=ok, **kw))); return 0 if ok else 1

    send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
        "protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "oac-validator", "version": "1.0"}}})
    msg, err = recv("initialize", 1)
    if err: return finish(False, step="initialize", error=err)
    if "result" not in msg or "serverInfo" not in msg["result"]:
        return finish(False, step="initialize", error="initialize reply has no result.serverInfo")
    send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
    msg, err = recv("tools/list", 2)
    if err: return finish(False, step="tools/list", error=err)
    tools = msg.get("result", {}).get("tools", [])
    if not tools:
        return finish(False, step="tools/list", error="server advertised no tools")
    for t in tools:
        schema = t.get("inputSchema")
        if not isinstance(schema, dict) or schema.get("type") != "object":
            return finish(False, step="tools/list", error="tool %r is missing an inputSchema of type object. Clients reject it." % t.get("name"))

    send({"jsonrpc": "2.0", "id": 3, "method": "tools/call",
          "params": {"name": "trade_status", "arguments": {"trade_id": "T-1001"}}})
    msg, err = recv("tools/call", 3)
    if err: return finish(False, step="tools/call", error=err)
    text = json.dumps(msg.get("result", {}))
    if "SETTLED" not in text:
        return finish(False, step="tools/call", error="trade_status(T-1001) did not return SETTLED: %s" % text[:120])
    return finish(True, step="done", tools=[t["name"] for t in tools])

if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2:]))
