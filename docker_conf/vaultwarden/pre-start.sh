#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# VW_ADMIN_PASS_ENABLED=1: new random admin token at each start (printed in the journal)

ENV_FILE=/docker-data/secrets/vaultwarden.env
mkdir -p "$(dirname "$ENV_FILE")"
chmod 700 "$(dirname "$ENV_FILE")"

if [ "${VW_ADMIN_PASS_ENABLED:-0}" -eq 1 ]; then
	PASS=$(openssl rand -base64 48)
	(umask 077 && echo "ADMIN_TOKEN=$PASS" >"$ENV_FILE")
	echo -e "vaultwarden admin pass:\n$PASS\nUse it on https://vw.${DOMAIN:-DOMAIN}/admin"
else
	rm -f "$ENV_FILE"
	# A token saved from the admin page would override the env
	[ -f /docker-data/vaultwarden/config.json ] && sed -i '/admin_token/d' /docker-data/vaultwarden/config.json
fi
exit 0
