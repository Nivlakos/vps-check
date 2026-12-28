#!/bin/bash
set -u
printf 'UTC '; date -u +%FT%TZ
hostname; id -u
printf 'namespaces='; ip netns list | tr '\n' ','; echo
printf 'temp_netns='; ip netns list | grep '^vc[0-9]' || true
printf 'temp_links='; ip -o link show | grep -E 'vc[0-9]{2}' || true
printf 'temp_files='; find /run -maxdepth 1 -name 'vc[0-9]*' -printf '%f ' 2>/dev/null; echo
printf 'temp_opt='; find /opt -maxdepth 1 -name 'vct-vc*' -printf '%f ' 2>/dev/null; echo
printf 'temp_rules='; iptables -S INPUT | grep 'vc[0-9]' || true; ip6tables -S INPUT | grep 'vc[0-9]' || true
printf 'temp_timers='; systemctl list-timers --all --no-legend | grep 'vc[0-9]' || true
printf 'temp_ports='; ss -lun | grep -E '5221[0-9]|5222[0-9]|40371|40372' || true
printf 'ssh_tailscale='; systemctl is-active ssh tailscaled
printf 'route4='; ip -4 route show default
printf 'route6='; ip -6 route show default
printf 'input4='; iptables -S INPUT | wc -l
printf 'input6='; ip6tables -S INPUT | wc -l
printf 'vpn_root='; wg show interfaces 2>/dev/null || true
printf 'cascade_links='; for n in fbcascade cxfilive43; do if ip netns list | grep -q "^$n "; then ip -n "$n" -br link | grep -E 'fcwan|fcawg|fcwg|cxfilivewg43' || true; fi; done
