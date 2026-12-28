#!/bin/bash
# Client-path probe; temporary source rules are always removed.
set -Eeuo pipefail
ns=fbcascade
a=0
b=0
cleanup(){
  [[ $a == 1 ]] && ip netns exec "$ns" ip rule del from 10.214.10.1 lookup 146 priority 109 2>/dev/null || true
  [[ $b == 1 ]] && ip netns exec "$ns" ip rule del from 10.214.11.1 lookup 146 priority 108 2>/dev/null || true
}
trap cleanup EXIT
ip netns exec "$ns" ip rule add from 10.214.10.1 lookup 146 priority 109
a=1
ip netns exec "$ns" ip rule add from 10.214.11.1 lookup 146 priority 108
b=1
for src in 10.214.10.1 10.214.11.1; do
  out=$(ip netns exec "$ns" curl --interface "$src" --noproxy '*' -4fsS --max-time 8 https://api.ipify.org)
  test "$out" = 185.221.196.20
done
