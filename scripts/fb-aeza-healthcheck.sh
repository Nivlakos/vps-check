#!/bin/bash
# AEZA-side route/transport reconcile. It never restarts fbwan.
set -Eeuo pipefail
for net in 10.214.10.0/24 10.214.11.0/24; do
  ip route show exact "$net" | grep -q 'dev fbwan' || ip route replace "$net" dev fbwan
done
/usr/bin/wg show fbwan >/dev/null
