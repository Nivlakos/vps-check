#!/bin/bash
# Read-only checks for the FirstByte -> AEZA WireGuard backhaul.
set -euo pipefail
echo '== routes =='
ip -4 route show | grep -E '10\.214\.(10|11|13)' || true
echo '== fbwan =='
/usr/bin/wg show fbwan
echo '== forwarding =='
iptables -vnL FORWARD --line-numbers | grep -E 'fbwan|10\.214\.(10|11|13)' || true
echo '== NAT =='
iptables -t nat -vnL POSTROUTING --line-numbers | grep -E '10\.214\.(10|11|13)' || true
echo '== sysctl =='
sysctl net.ipv4.ip_forward net.ipv4.conf.all.rp_filter
