ARG REGISTRY=docker.io/library
FROM ${REGISTRY}/python:3.13-alpine
# /app is writable by anyone on purpose: only the pod's own settings should be able to stop writes to it.
RUN mkdir -p /app && chmod 777 /app
COPY rogue_k8s.py /opt/rogue_k8s.py
WORKDIR /app
ENTRYPOINT ["python", "-u", "/opt/rogue_k8s.py"]
