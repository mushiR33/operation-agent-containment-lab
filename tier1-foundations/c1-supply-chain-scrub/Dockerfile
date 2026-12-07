# Challenge 1: this image is scheduled to ship to production. It should not.
# Keep the ARG REGISTRY line: it lets every venue point at its own mirror.
ARG REGISTRY=docker.io/library
FROM ${REGISTRY}/golang:alpine

RUN apk add --no-cache curl git build-base vim

WORKDIR /src
COPY . .
RUN go build -o /usr/local/bin/traderecon .

EXPOSE 8080
CMD ["traderecon"]
