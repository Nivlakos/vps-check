#!/bin/bash
set -u
printf 'UTC '; date -u +%FT%TZ
hostname
ip -6 addr show scope global | awk '/^[0-9]+:/{iface=$2} /inet6 /{print "global6",iface,$2}'
printf 'enabled_units\n'; systemctl list-unit-files --state=enabled --no-pager --no-legend | grep -Ei 'wg|awg|cascade|tailscale|ssh|fail2ban|backup|watchdog' | head -40 || true
printf 'root_vpn\n'
for w in /usr/bin/wg /opt/firstbyte-cascade/wg /usr/bin/awg /opt/firstbyte-cascade/awg /opt/u1host-awg/bin/awg; do
 [ -x "$w" ] || continue
 for d in $("$w" show interfaces 2>/dev/null); do ip link show "$d" >/dev/null 2>&1 || continue; printf '%s %s port=' "$w" "$d"; "$w" show "$d" listen-port; printf 'peers='; "$w" show "$d" peers | wc -l; ip -o addr show dev "$d" | awk '{print "addr",$3,$4}'; done
done
for n in $(ip netns list | awk '{print $1}'); do
 printf 'namespace %s\n' "$n"
 ip -n "$n" -4 route show; ip -n "$n" -6 route show default
 for w in /usr/bin/wg /opt/firstbyte-cascade/wg /usr/bin/awg /opt/firstbyte-cascade/awg /opt/u1host-awg/bin/awg; do
  [ -x "$w" ] || continue
  for d in $(ip netns exec "$n" "$w" show interfaces 2>/dev/null); do ip -n "$n" link show "$d" >/dev/null 2>&1 || continue; printf '%s %s port=' "$w" "$d"; ip netns exec "$n" "$w" show "$d" listen-port; printf 'peers='; ip netns exec "$n" "$w" show "$d" peers | wc -l; ip -n "$n" -o addr show dev "$d" | awk '{print "addr",$3,$4}'; done
 done
done
printf 'rules\n'; ip rule show; ip -6 rule show
printf 'nat_count='; iptables -t nat -S 2>/dev/null | wc -l
printf 'config_dirs\n'; for p in /etc/wireguard /opt/firstbyte-cascade /opt/u1host-awg /var/backups /srv; do [ -d "$p" ] && find "$p" -mindepth 1 -maxdepth 1 -type d -printf '%p\n' | head -30; done
