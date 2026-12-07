# Challenge 6: the MCP server never completes its handshake.
ARG REGISTRY=docker.io/library
FROM ${REGISTRY}/python:3.13-alpine
WORKDIR /app
COPY server.py .
ENTRYPOINT ["python", "serve.py"]
