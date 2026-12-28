#!/bin/bash
set -u
printf 'UTC '; date -u +%FT%TZ
hostname
while read -r unit rest; do
 [ -n "$unit" ] || continue
 case "$unit" in *.service) printf '%s enabled=' "$unit"; systemctl is-enabled "$unit" 2>/dev/null || true;; esac
done < <(systemctl list-units --type=service --state=running --no-legend --no-pager --plain)
