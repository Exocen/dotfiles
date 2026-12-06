#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# Behind nginx_certbot: authenticated config. Otherwise: no-auth config
# (exposure set by FILEBROWSER_PORT, default 127.0.0.1:8085).

mkdir -p /docker-data/filebrowser "${FILEBROWSER_PATH:-/docker-data/filebrowser/folder}"
if echo "$CONTAINERS" | grep -qw "nginx_certbot"; then
	cp -f config.yaml /docker-data/filebrowser/config.yaml
	ENV_FILE=/docker-data/secrets/filebrowser.env
	mkdir -p "$(dirname "$ENV_FILE")"
	chmod 700 "$(dirname "$ENV_FILE")"
	# Only used at first init: keep it stable so updates don't recreate the container
	[ -f "$ENV_FILE" ] || (umask 077 && echo "FILEBROWSER_ADMIN_PASSWORD=$(openssl rand -base64 48)" >"$ENV_FILE")
else
	cp -f no-auth-config.yaml /docker-data/filebrowser/config.yaml
	rm -f /docker-data/secrets/filebrowser.env
fi
chown -R 1000:1000 /docker-data/filebrowser
