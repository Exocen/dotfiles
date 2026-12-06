#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# GUI login (user admin), generated once: the password is in $ENV_FILE, set by post-start.sh

mkdir -p /docker-data/syncthing/config /docker-data-nobackup/syncthing/data
chown 1000:1000 -R /docker-data/syncthing/config /docker-data-nobackup/syncthing/data
ENV_FILE=/docker-data/secrets/syncthing.env
mkdir -p "$(dirname "$ENV_FILE")"
chmod 700 "$(dirname "$ENV_FILE")"
[ -f "$ENV_FILE" ] || (umask 077 && printf 'GUI_USER=admin\nGUI_PASSWORD=%s\n' "$(openssl rand -base64 24)" >"$ENV_FILE")
