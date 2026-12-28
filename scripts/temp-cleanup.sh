#!/bin/bash
# Narrow cleanup: only one explicitly named vpscheck- interface and exact rule comment.
set -euo pipefail
[[ ${1:-} =~ ^vpscheck-[a-z0-9]{4,12}$ ]] || { echo 'supply exact vpscheck-xxxx interface' >&2; exit 2; }
name=$1
if ip link show "$name" >/dev/null 2>&1; then ip link del "$name"; fi
for cmd in iptables ip6tables; do
  command -v "$cmd" >/dev/null || continue
  while "$cmd" -S INPUT | grep -F -- "--comment $name" >/dev/null; do
    rule=$("$cmd" -S INPUT | grep -F -- "--comment $name" | head -1 | sed 's/^-A /-D /')
    # shellcheck disable=SC2086
    "$cmd" $rule
done
done
