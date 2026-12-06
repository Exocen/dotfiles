#!/bin/bash
# Run by docker-manager after `docker compose up` (cwd: this directory)
# Sets the GUI login from pre-start.sh's file (Syncthing stores the password hashed)

# shellcheck source=/dev/null
. /docker-data/secrets/syncthing.env || exit 1
st() {
	docker exec syncthing syncthing cli "$@"
}
# Wait for the API (syncthing starts once gluetun is healthy)
for _ in $(seq 30); do
	st config gui user get &>/dev/null && break
	sleep 2
done
st config gui user set "$GUI_USER" && st config gui password set "$GUI_PASSWORD" &&
	echo "syncthing GUI login set."
