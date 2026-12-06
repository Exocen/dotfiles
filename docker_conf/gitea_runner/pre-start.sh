#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)

if [ -z "$GITEA_RUNNER_TOKEN" ] || [ -z "$DOMAIN" ]; then
	echo "gitea_runner: GITEA_RUNNER_TOKEN and DOMAIN must be set."
	exit 1
fi
