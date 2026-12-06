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

# Names the certificate must cover: a subdomain added here expands the existing
# certificate at the next start (nginx-confs/nginx.conf needs its server block too)
SUBDOMAINS="git mail fb www vw stream game"

cert_domains() {
    # Names covered by the certificates holding DOMAIN, space-separated
    /usr/bin/certbot certificates -d "$DOMAIN" 2>/dev/null | sed -n 's/^ *Domains: //p' | tr '\n' ' '
}

missing_domains() {
    local d covered=" $(cert_domains) "
    for d in "$DOMAIN" $SUBDOMAINS; do
        [ "$d" != "$DOMAIN" ] && d="$d.$DOMAIN"
        [[ "$covered" == *" $d "* ]] || echo "$d"
    done
}

missing=$(missing_domains)
if [ -n "$missing" ]; then
    echo "Certificate missing: $(echo $missing), requesting it..."
    args=(-d "$DOMAIN")
    for sub in $SUBDOMAINS; do args+=(-d "$sub.$DOMAIN"); done
    /usr/bin/certbot --nginx --keep-until-expiring --expand --register-unsafely-without-email --agree-tos -n -q "${args[@]}"
    if [ -z "$(cert_domains)" ]; then
        echo "certbot failed exiting..."
        exit 1
    fi
    # Expansion refused (e.g. DNS record not created yet): the existing certificate
    # stays in use, only the missing names won't have HTTPS
    missing=$(missing_domains)
    [ -n "$missing" ] && echo "Warning: certificate still missing $(echo $missing) (DNS record?), starting without them."
fi

[ ! -f "/etc/letsencrypt/live/$DOMAIN/dhparam.pem" ] && openssl dhparam -out "/etc/letsencrypt/live/$DOMAIN/dhparam.pem" 4096

for conf in /root/nginx-confs/*.conf; do
    render "$conf" "/etc/nginx/$(basename "$conf")"
done
pkill 'nginx'
nginx -g 'daemon off;'
