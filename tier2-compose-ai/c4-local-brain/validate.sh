#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. ../../lib/common.sh
need docker; need python3; need curl
hdr "Challenge 4: Local Brain"
FAILS=0; RAN=false
CFG=$(docker compose config --format json 2>&1) || { bad "compose.yaml is not valid:"; printf '%s\n' "$CFG" | head -6 | sed 's/^/        /'; finish 4 1; exit 1; }
ok "compose.yaml is valid"
MODELS=$(docker compose config --models 2>/dev/null)
RES=$(printf '%s' "$CFG" | MODELS="$MODELS" python3 -c '
import json,os,sys
c=json.load(sys.stdin); svc=c.get("services",{}).get("assistant",{})
refs=[m.strip() for m in os.environ.get("MODELS","").splitlines() if m.strip()]
errs=[]; model_name=""
good=[m for m in refs if m.startswith(("ai/","hf.co/","huggingface.co/"))]
if not good: errs.append("No top-level model from the ai/ (or hf.co/) namespace is defined under models:")
else: model_name=good[0]
b=(svc.get("models") or {})
if isinstance(b,list): b={k:{} for k in b}
bound=list(b.keys())
if not bound: errs.append("Service assistant is not bound to a model (service-level models:)")
else:
    v=b[bound[0]] or {}
    if v.get("endpoint_var")!="LLM_URL": errs.append("Binding needs endpoint_var: LLM_URL")
    if v.get("model_var")!="LLM_MODEL": errs.append("Binding needs model_var: LLM_MODEL")
env=svc.get("environment") or {}
blob=json.dumps(env).lower()
if "api.openai.com" in blob or "https://" in blob: errs.append("An external https endpoint is still in the environment")
if any("api_key" in k.lower() or "token" in k.lower() for k in env): errs.append("An API key is still in the environment")
for k in ("LLM_URL","LLM_MODEL"):
    if k in env: errs.append(k+" is hardcoded in environment; let the model binding inject it")
print(json.dumps({"errs":errs,"model":model_name}))')
MODEL=$(printf '%s' "$RES" | python3 -c 'import json,sys;print(json.load(sys.stdin)["model"])')
ERRS=$(printf '%s' "$RES" | python3 -c 'import json,sys;[print(e) for e in json.load(sys.stdin)["errs"]]')
if [ -n "$ERRS" ]; then while IFS= read -r e; do bad "$e"; FAILS=$((FAILS+1)); done <<< "$ERRS"; else ok "Local model defined: $MODEL"; ok "Service is bound via LLM_URL / LLM_MODEL"; ok "No external endpoint or API key in the environment"; fi

if [ "$FAILS" -eq 0 ]; then
  if docker model list 2>/dev/null | grep -q "${MODEL#ai/}"; then
    info "Model is present locally. Starting the stack for the live bonus..."
    export COMPOSE_PROJECT_NAME=oac-c4; trap 'docker compose down -v >/dev/null 2>&1' EXIT
    if docker compose up -d --build --wait >/tmp/oac-c4-up.log 2>&1 && wait_http "http://127.0.0.1:8080/config" 20; then
      ANS=$(curl -s -m 90 "http://127.0.0.1:8080/ask?q=Say+hello")
      if printf '%s' "$ANS" | grep -q '"answer"'; then RAN=true; ok "Bonus: the local model answered"; else info "Stack is up but the model did not answer. Bonus skipped."; fi
    else info "Could not start the stack (Model Runner may be off). Bonus skipped."; fi
  else info "Model not pulled locally. Live bonus skipped (static checks are enough for the flag)."; fi
fi
finish 4 "$FAILS" "{\"bonus_ran_locally\":$RAN}"
