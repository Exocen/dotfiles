#!/bin/bash
# Purge des anciens mails.
# Usage : mail_purge.sh [-n]    -n : simulation, liste les mails sans rien supprimer
set -uo pipefail

CONTAINER=mail_server
MAIL_USER=user@domain

dry_run=0
case "$*" in
    "") ;;
    -n) dry_run=1 ;;
    *) echo "Usage : $0 [-n]" >&2; exit 2 ;;
esac

status=0

# purge <ancienneté> <dossier>...
purge() {
    local age=$1 box
    shift
    local query=()
    for box in "$@"; do
        query+=(${query[@]+OR} mailbox "$box")
    done
    query=('(' "${query[@]}" ')' savedbefore "$age")

    local cmd=(expunge -u "$MAIL_USER")
    if ((dry_run)); then
        cmd=(fetch -u "$MAIL_USER" "mailbox uid date.saved hdr.subject")
        echo "== $* (plus de $age)"
    fi

    # Un échec n'empêche pas les purges suivantes, mais il est signalé.
    if ! docker exec "$CONTAINER" doveadm "${cmd[@]}" "${query[@]}"; then
        echo "mail_purge : échec pour $* ($age)" >&2
        status=1
    fi
}

purge 7d 'WebScrap*' Trash
purge 30d Logwatch Gcheck

exit "$status"
