#!/bin/sh
# Usage: ssh-admin.sh HOST_ALIAS COMMAND...
set -eu
[ "$#" -ge 2 ] || { echo "usage: $0 trusted-host-alias command..." >&2; exit 2; }
host=$1; shift
exec ssh -F /dev/null -o StrictHostKeyChecking=yes -o UpdateHostKeys=no -o GlobalKnownHostsFile=/dev/null -o UserKnownHostsFile="${KNOWN_HOSTS:-$(dirname "$0")/../known_hosts}" -o BatchMode=yes -o ConnectTimeout=8 -o 'ProxyCommand=python3 /path/to/connect_proxy.py %h %p' "root@$host" "$@"
