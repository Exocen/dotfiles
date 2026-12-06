#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# ydl runs as 1000:1000: give it its data, and files left by the former root container

MUSIC_PATH="${YDL_MUSIC_PATH:-/docker-data/ydl/music}"
mkdir -p /docker-data/ydl "$MUSIC_PATH"
find /docker-data/ydl "$MUSIC_PATH" \( ! -uid 1000 -o ! -gid 1000 \) -exec chown -h 1000:1000 {} +
