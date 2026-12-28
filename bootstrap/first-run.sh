#!/bin/bash
# Invoke after runtime is running and managed proxy/VPN is ready.
set -euo pipefail
: "${VPS_CHECK_KNOWN_HOSTS_B64:?set to base64 of bootstrap/known_hosts}"
primary=${VPS_CHECK_PRIMARY:-100.80.194.117}
backup=${VPS_CHECK_BACKUP:-100.89.19.118}
base=${VPS_CHECK_WORKDIR:-/workspace/vps-check}
[ ! -e "$base" ] || { echo "refusing to overwrite existing path: $base" >&2; exit 2; }
parent=$(dirname "$base"); mkdir -p "$parent"
tmp=$(mktemp -d "$parent/.vps-check-bootstrap.XXXXXX")
keyfile="$tmp/known_hosts"
printf '%s' "$VPS_CHECK_KNOWN_HOSTS_B64" | base64 -d >"$keyfile"
chmod 600 "$keyfile"
helper=${VPS_CHECK_PROXY_HELPER:-$(dirname "$0")/connect_proxy.py}
[ -r "$helper" ] || { echo "proxy helper unavailable: $helper" >&2; exit 1; }
sshcmd="ssh -F /dev/null -o StrictHostKeyChecking=yes -o UpdateHostKeys=no -o GlobalKnownHostsFile=/dev/null -o UserKnownHostsFile=$keyfile -o BatchMode=yes -o ConnectTimeout=8 -o ProxyCommand=python3\\ $helper\\ %h\\ %p"
if git -c core.sshCommand="$sshcmd" clone "ssh://root@$primary/srv/vps-check.git" "$tmp/checkout"; then
  echo "cloned primary $primary"
else
  rm -rf "$tmp/checkout"
  git -c core.sshCommand="$sshcmd" clone "ssh://root@$backup/srv/vps-check.git" "$tmp/checkout"
  echo "cloned backup $backup"
fi
mv "$tmp/checkout" "$base"
rm -rf "$tmp"
git -C "$base" log -1 --format='%H %s'
echo 'Read AGENTS.md, README.md, tasks/STATUS.md, and KNOWN_ISSUES.md before starting work.'
