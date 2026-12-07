# Challenge 4: Local Brain  (20 pts)

## Situation
The assistant sends every prompt, and an API key, to an external provider. For regulated
data that is a non-starter. Docker Model Runner can serve models locally, and Compose can
wire a model to a service declaratively.

## Your task
Edit `compose.yaml` so that:

1. A top-level **`models:`** entry defines a local model from the `ai/` namespace (or `hf.co/`).
2. The `assistant` service **binds** to it and receives the endpoint as `LLM_URL` and the model name as
   `LLM_MODEL` (use `endpoint_var` and `model_var`).
3. **No external endpoint and no API key** remain in the service environment.

Keep `build:` and `ports:` as they are.

## Bonus: Ran Locally (+5)
If Docker Model Runner is enabled and your model is already pulled, the validator also starts the
stack and asks the model a question. (`docker desktop enable model-runner`, then `docker model pull ai/smollm2`.)
No model on the machine? You still earn the flag from the static checks.

## Check your work
```bash
./validate.sh
```
Need a nudge? `../../hint.sh 4`
