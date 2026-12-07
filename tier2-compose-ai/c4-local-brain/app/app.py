"""A tiny assistant API. It talks to whatever OpenAI-compatible endpoint it is given."""
import json, os, urllib.parse, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LLM_URL = os.environ.get("LLM_URL", "").rstrip("/")
LLM_MODEL = os.environ.get("LLM_MODEL", "")

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _json(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        if u.path == "/config":
            return self._json(200, {"llm_url": LLM_URL, "model": LLM_MODEL})
        if u.path == "/ask":
            q = urllib.parse.parse_qs(u.query).get("q", ["Say hello in five words."])[0]
            req = urllib.request.Request(LLM_URL + "/chat/completions", method="POST",
                headers={"Content-Type": "application/json"},
                data=json.dumps({"model": LLM_MODEL, "max_tokens": 48,
                                 "messages": [{"role": "user", "content": q}]}).encode())
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    d = json.load(r)
                return self._json(200, {"answer": d["choices"][0]["message"]["content"]})
            except Exception as e:
                return self._json(502, {"error": str(e)})
        self._json(200, {"service": "assistant", "try": "/config or /ask?q=..."})

ThreadingHTTPServer(("0.0.0.0", 8080), H).serve_forever()
