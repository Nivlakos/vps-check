#!/bin/bash
# Read-only fleet check. Requires bash, ssh, iproute2, coreutils.
set -u
base=$(cd -- "$(dirname -- "$0")/.." && pwd)
known=${KNOWN_HOSTS:-$base/known_hosts}
for host in 100.73.97.9 100.98.244.0 100.80.194.117 100.89.19.118 100.86.209.99 100.119.175.70; do
  echo "=== $host ==="
  ssh -F /dev/null -nT -o StrictHostKeyChecking=yes -o UpdateHostKeys=no -o GlobalKnownHostsFile=/dev/null -o "UserKnownHostsFile=$known" -o BatchMode=yes -o ConnectTimeout=5 -o 'ProxyCommand=python3 /path/to/connect_proxy.py %h %p' "root@$host" 'hostname; id -u; uptime -p; free -m; df -h /; ip -br addr; ip -6 addr show scope global; systemctl is-active tailscaled ssh 2>/dev/null || true' || echo "UNAVAILABLE $host (see SSH error above)"
done
