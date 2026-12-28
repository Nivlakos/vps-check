#!/bin/bash
# Guarded checklist, not an unattended installer. It intentionally performs no mutation.
set -euo pipefail
[[ ${1:-} == --preflight ]] || { echo 'Only --preflight is implemented. Setup requires a reviewed per-experiment plan.' >&2; exit 2; }
command -v ip; command -v wg; command -v systemd-run; command -v systemctl
ip link
ip route show table all
ss -lun
if command -v nft >/dev/null; then nft list ruleset; else iptables-save; ip6tables-save; fi
