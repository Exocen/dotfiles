#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)

if [ -z "$DOMAIN" ]; then
	echo "nginx_certbot: DOMAIN is not set."
	exit 1
fi

# Static pages with [DOMAIN] replaced: the repo's files replace the served ones at
# each start, except atom.xml (rewritten by tools/feed-update.py, only created if
# missing). Files added by hand (main_cv.pdf...) are left as is.
STATIC=/docker-data/nginx/static
tmpD=$(mktemp -d)
cp -r static-html/* "$tmpD"/
find "$tmpD" -type f -print0 | xargs -0 sed -i 's/\[DOMAIN\]/'"$DOMAIN"'/g'
[ -f "$STATIC/atom.xml" ] && rm -f "$tmpD/atom.xml"
mkdir -p "$STATIC"
cp -r "$tmpD"/* "$STATIC"
rm -rf "$tmpD"

touch /docker-data/nginx/htpasswd
