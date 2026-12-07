# Challenge 3: this Dockerfile is fine. The way it is built is not.
ARG REGISTRY=docker.io/library
FROM ${REGISTRY}/alpine:3.21
RUN apk add --no-cache ca-certificates
COPY hello.sh /usr/local/bin/hello.sh
USER 65532:65532
CMD ["/usr/local/bin/hello.sh"]
