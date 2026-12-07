# Challenge 2: the agent's API token is in this image. Get it out.
ARG REGISTRY=docker.io/library
FROM ${REGISTRY}/alpine:3.21

COPY secrets/token.txt /tmp/token.txt
COPY fetch.sh /usr/local/bin/fetch.sh

# "We delete it afterwards, so it is fine." (It is not.)
RUN /usr/local/bin/fetch.sh /tmp/token.txt > /etc/app-config && rm /tmp/token.txt

CMD ["cat", "/etc/app-config"]
