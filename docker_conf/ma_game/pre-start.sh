#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)
# Optional service: its image comes from gitea's registry, unreachable at boot
# (gitea starts in the same `compose up`) or before `docker login git.DOMAIN`.
# A missing image would make `compose up` pull it and fail for every service, so
# without a local image ma_game is skipped (exit 2: not monitored, no failure mail).
# `docker-manager update` pulls it once gitea is up, then starts it.

image="git.${DOMAIN:-localhost}/${MA_GAME_IMAGE_OWNER:-user}/ma_game:latest"
if ! docker image inspect "$image" &>/dev/null; then
	echo "ma_game: image $image not pulled yet (gitea up + docker login, then update)."
	exit 2
fi
