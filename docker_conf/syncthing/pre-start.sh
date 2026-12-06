#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)

mkdir -p /docker-data/syncthing/config /docker-data-nobackup/syncthing/data
chown 1000:1000 -R /docker-data/syncthing/config /docker-data-nobackup/syncthing/data
