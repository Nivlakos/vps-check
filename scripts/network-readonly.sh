#!/bin/bash
# Usage: network-readonly.sh PUBLIC_IPV4 [PUBLIC_IPV6]
set -eu
ip -4 route get "$1"
ip -4 addr show scope global
if [ "$#" -gt 1 ]; then ip -6 route get "$2"; fi
ip -6 addr show scope global
ip -6 route show default
if command -v resolvectl >/dev/null; then resolvectl status; else cat /etc/resolv.conf; fi
if command -v nft >/dev/null; then nft list ruleset; else iptables-save; ip6tables-save; fi
