#!/bin/bash
# Tests install.sh in one container per distribution, all in parallel.
# USAGE: docker-run.sh [image...]   basic install (-n) on the given images (default: all)
#        docker-run.sh --dev        Arch dev env (-y), as a sudoer user, with the whole repo

if [ "$(id -u)" -ne 0 ]; then
	echo "Must be run as root"
	exit 1
fi

LOCAL=$(dirname "$(readlink -f "$0")")
REPO=$(readlink -f "$LOCAL/../..")
imgs=("debian" "ubuntu" "fedora" "alpine" "archlinux" "opensuse/tumbleweed" "almalinux")
DEV=false
WORK=$(mktemp -d -p /dev/shm/)
# Random suffix per run, not $$: CI jobs have their own PID namespace but share
# the Docker daemon, so PIDs collide (lowercase hex: valid in image names)
RUN_ID=$(cut -c1-8 /proc/sys/kernel/random/uuid)

if [ "$1" = "--dev" ]; then
	DEV=true
	imgs=("archlinux")
	echo "Testing the dev env on ${imgs[*]}"
elif [ "$#" -eq 0 ]; then
	echo "No args given testing on ${imgs[*]}"
else
	imgs=("$@")
	echo "Testing on ${imgs[*]}"
fi

name_of() {
	echo "$1" | tr ":/" _
}

cleanup() {
	# After a Ctrl-C the containers keep running: remove them, and their images
	local img name
	for img in "${imgs[@]}"; do
		name=$(name_of "$img")
		docker rm -f "cont_${name}_$RUN_ID" >/dev/null 2>&1
		docker image rm -f "${name}_img_$RUN_ID" >/dev/null 2>&1
	done
	rm -rf "$WORK"
}
trap cleanup EXIT

run_test() {
	# $1 image: build, run, keep the output in $WORK/<name>.log, remove the image
	local img="$1" name ctx
	name=$(name_of "$img")
	ctx="$WORK/$name"
	mkdir -p "$ctx"
	if $DEV; then
		# Whole repo (user_conf, arch-package-list), without .git
		git -C "$REPO" archive HEAD | tar -x -C "$ctx" ||
			cp -r "$REPO"/. "$ctx"
		cp "$LOCAL/dockerfile.dev" "$ctx/dockerfile"
	else
		cp "$REPO/install.sh" "$ctx/install.sh"
		cp "$LOCAL/dockerfile" "$ctx/dockerfile"
		printf '#!/bin/sh\n/root/install.sh -n -l /dev/stdout\n' >"$ctx/test-engine.sh"
	fi
	if ! docker build -q --build-arg IMG="$img" -t "${name}_img_$RUN_ID" "$ctx" >"$WORK/$name.log" 2>&1; then
		echo "$img: build failed"
		return 1
	fi
	echo "$img started"
	docker run --rm --name="cont_${name}_$RUN_ID" "${name}_img_$RUN_ID" >"$WORK/$name.log" 2>&1
	docker image rm -f "${name}_img_$RUN_ID" >/dev/null 2>&1
	echo "$img done"
}

echo "* Running tests"
for img in "${imgs[@]}"; do
	run_test "$img" &
done
wait

echo "* Results"
status=0
for img in "${imgs[@]}"; do
	name=$(name_of "$img")
	if tail -n 1 "$WORK/$name.log" | grep -q "\[success\] Installation successful"; then
		echo "$name successful"
	else
		echo "$name failed"
		cat "$WORK/$name.log"
		status=1
	fi
done
exit $status
