#!/bin/bash
set -u
printf 'UTC '; date -u +%FT%TZ
hostname; id -u
cat /etc/os-release | head -8
uname -r
nproc; free -m; df -h /
ip -br -4 addr; ip -6 addr show scope global
ip -4 route show default; ip -6 route show default
ip netns list
for x in ssh tailscaled wg-quick@wg0 wg-quick@wg-direct; do printf '%s ' "$x"; systemctl is-active "$x" 2>/dev/null || true; printf '%s enabled=' "$x"; systemctl is-enabled "$x" 2>/dev/null || true; done
for w in /usr/bin/wg /opt/firstbyte-cascade/wg /usr/bin/awg /opt/firstbyte-cascade/awg /opt/u1host-awg/bin/awg; do
 [ -x "$w" ] || continue
 printf 'tool=%s\n' "$w"
 for d in $("$w" show interfaces 2>/dev/null); do printf 'vpn=%s peers=' "$d"; "$w" show "$d" peers | wc -l; ip -br addr show "$d" 2>/dev/null || true; done
done
for n in $(ip netns list | awk '{print $1}'); do printf 'namespace=%s\n' "$n"; ip -n "$n" -br addr; done
printf 'dns='; awk '/^nameserver/{print $2}' /etc/resolv.conf | paste -sd, -
printf 'iptables_input='; iptables -S INPUT 2>/dev/null | wc -l
printf 'nft_rules='; nft -a list ruleset 2>/dev/null | wc -l
printf 'fail2ban='; systemctl is-active fail2ban 2>/dev/null || true
printf 'automation='; systemctl list-timers --all --no-legend 2>/dev/null | grep -Ei 'wg|awg|vpn|cascade|backup|watchdog' | head -20 || true
printf 'config_dirs='; for p in /etc/wireguard /opt/firstbyte-cascade /opt/u1host-awg /srv/vps-check.git /var/backups; do [ -e "$p" ] && stat -c '%n %F %A' "$p"; done
