#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# Web UI login (user admin), generated once: the password is in $ENV_FILE

ENV_FILE=/docker-data/secrets/transmission.env
mkdir -p "$(dirname "$ENV_FILE")"
chmod 700 "$(dirname "$ENV_FILE")"
# Stable value: updates don't recreate the container
[ -f "$ENV_FILE" ] || (umask 077 && printf 'USER=admin\nPASS=%s\n' "$(openssl rand -base64 24)" >"$ENV_FILE")
