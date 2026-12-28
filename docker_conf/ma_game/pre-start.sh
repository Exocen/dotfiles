#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# Optional service: its image comes from gitea's registry, unreachable at boot
# (gitea starts in the same `compose up`) or before `docker login git.DOMAIN`.
# A missing image would make `compose up` pull it and fail for every service, so
# without a local image ma_game is deferred (exit 2: no failure mail).
# docker-manager pulls it once gitea is up, then starts and monitors it.

# Saved world, written by the image's unprivileged user
mkdir -p /docker-data/ma_game
chown -R 10001:10001 /docker-data/ma_game

image="git.${DOMAIN:-localhost}/${MA_GAME_IMAGE_OWNER:-user}/ma_game:latest"
if ! docker image inspect "$image" &>/dev/null; then
	echo "ma_game: image $image not pulled yet (needs gitea up + docker login)."
	exit 2
fi
