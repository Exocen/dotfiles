#!/bin/bash
# Run by docker-manager before `docker compose up` (cwd: this directory)

if [ -z "$DOMAIN" ]; then
	echo "nginx_certbot: DOMAIN is not set."
	exit 1
fi

# Static pages with [DOMAIN] replaced, never overwriting existing files
tmpD=$(mktemp -d)
cp -r static-html/* "$tmpD"/
find "$tmpD" -type f -print0 | xargs -0 sed -i 's/\[DOMAIN\]/'"$DOMAIN"'/g'
mkdir -p /docker-data/nginx/static
cp -n -r "$tmpD"/* /docker-data/nginx/static
rm -rf "$tmpD"

touch /docker-data/nginx/htpasswd
