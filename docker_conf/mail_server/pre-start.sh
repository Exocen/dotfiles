#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)

if [ -z "$MAIL_DOMAIN" ] && [ -z "$DOMAIN" ]; then
	echo "mail_server: MAIL_DOMAIN or DOMAIN must be set."
	exit 1
fi
