#!/bin/bash
# DOMAIN comes from the container environment (compose.yaml)

if [ -z "$DOMAIN" ]; then
    echo "DOMAIN is not set, exiting..."
    exit 1
fi

# Render a conf: [DOMAIN] placeholder, IPv6 listens dropped when the container has no IPv6
render() {
    # $1 source / $2 destination
    if [ -s /proc/net/if_inet6 ]; then
        sed 's/\[DOMAIN\]/'"$DOMAIN"'/g' "$1" >"$2"
    else
        sed -e 's/\[DOMAIN\]/'"$DOMAIN"'/g' -e '/listen \[::\]/d' "$1" >"$2"
    fi
}

mkdir -p /var/log/nginx /var/log/letsencrypt
render /root/nginx-confs/fifo-nginx.conf /etc/nginx/nginx.conf

if ! /usr/bin/certbot certificates 2>&1 | grep -F "$DOMAIN" &>/dev/null; then
    echo "No valids certificates detected, creating..."
    /usr/bin/certbot --nginx --keep-until-expiring --expand --register-unsafely-without-email --agree-tos -q -d "$DOMAIN" -d "git.$DOMAIN" -d "mail.$DOMAIN" -d "fb.$DOMAIN" -d "www.$DOMAIN" -d "vw.$DOMAIN" -d "stream.$DOMAIN"
    if ! /usr/bin/certbot certificates 2>&1 | grep -F "$DOMAIN" &>/dev/null; then
        echo "certbot failed exiting..."
        exit 1
    fi
fi

[ ! -f "/etc/letsencrypt/live/$DOMAIN/dhparam.pem" ] && openssl dhparam -out "/etc/letsencrypt/live/$DOMAIN/dhparam.pem" 4096

for conf in /root/nginx-confs/*.conf; do
    render "$conf" "/etc/nginx/$(basename "$conf")"
done
pkill 'nginx'
nginx -g 'daemon off;'
