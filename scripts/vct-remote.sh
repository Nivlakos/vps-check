#!/bin/bash
set -euo pipefail
op=$1; name=$2; proto=$3; family=$4; side=$5; localpub=$6; remotepub=$7; dev=$8; port=$9; peer=${10:-}; peerport=${11:-$port}; subnet=${12:-129}
R=/run/$name; ns=$name; vdev=$name
if [ "$proto" = wg ]; then W=$(command -v wg || printf /opt/firstbyte-cascade/wg); else
  for x in /opt/u1host-awg/bin/awg /opt/firstbyte-cascade/awg /usr/bin/awg "/opt/vct-$name/awg"; do if [ -x "$x" ]; then W=$x; break; fi; done
  for x in /opt/u1host-awg/bin/amneziawg-go /opt/firstbyte-cascade/amneziawg-go "/opt/vct-$name/daemon"; do if [ -x "$x" ]; then DAEMON=$x; break; fi; done
fi
fw=iptables; [ "$family" = 6 ] && fw=ip6tables
rule=(-s "$remotepub" -d "$localpub" -i "$dev" -p udp --sport "$peerport" --dport "$port" -m comment --comment "$name" -j ACCEPT)
if [ "$op" = prepare ]; then
  test -x "$W"; [ "$proto" = wg ] || test -x "$DAEMON"
  ! ip netns list | grep -q "^$ns "
  ! ip link show "$vdev" >/dev/null 2>&1
  ! ss -lun | grep -q ":$port "
  test ! -e "$R.key"
  ip -"$family" route get "$remotepub" | grep -q "dev $dev.*src $localpub"
  umask 077
  cat > "$R.clean" <<CLEAN
#!/bin/bash
systemctl stop $name-test.service $name-daemon.service $name-capture.service 2>/dev/null || true
$fw -w 4 -D INPUT -s $remotepub -d $localpub -i $dev -p udp --sport $peerport --dport $port -m comment --comment $name -j ACCEPT 2>/dev/null || true
ip netns exec $ns ip link del $vdev 2>/dev/null || true
ip link del $vdev 2>/dev/null || true
ip netns del $ns 2>/dev/null || true
rm -f $R.key $R.pub $R.server.py $R.client.py /run/__pycache__/$name.server.cpython-*.pyc /run/__pycache__/$name.client.cpython-*.pyc /opt/vct-$name/awg /opt/vct-$name/daemon
rmdir /opt/vct-$name 2>/dev/null || true
CLEAN
  chmod 700 "$R.clean"
  systemd-run --unit="$name-clean" --on-active=5min /bin/bash "$R.clean" >/dev/null
  "$W" genkey > "$R.key"; "$W" pubkey < "$R.key" > "$R.pub"
  cat "$R.pub"
elif [ "$op" = activate ]; then
  test -s "$R.key"; test -n "$peer"
  if [ "$side" = F ]; then addr=10.77.$subnet.1/30; allowed=10.77.$subnet.2/32; else addr=10.77.$subnet.2/30; allowed=10.77.$subnet.1/32; fi
  if [ "$family" = 6 ]; then endpoint="[$remotepub]:$peerport"; else endpoint="$remotepub:$peerport"; fi
  ip netns add "$ns"
  if [ "$proto" = wg ]; then ip link add "$vdev" type wireguard; else
    systemd-run --unit="$name-daemon" --collect --property=RuntimeMaxSec=260 "$DAEMON" -f "$vdev" >/dev/null
    for n in $(seq 1 80); do [ -S "/run/amneziawg/$vdev.sock" ] && ip link show "$vdev" >/dev/null 2>&1 && break; sleep .1; done
    test -S "/run/amneziawg/$vdev.sock"
  fi
  test -e /run/netns/$ns; ip link show "$vdev" >/dev/null
  if [ "$proto" = awg ]; then opts=(jc 4 jmin 40 jmax 100 s1 33 s2 49 h1 170112 h2 270113 h3 370114 h4 470115); else opts=(); fi
  "$W" set "$vdev" listen-port "$port" private-key "$R.key" "${opts[@]}" peer "$peer" endpoint "$endpoint" allowed-ips "$allowed" persistent-keepalive 5
  ip link set "$vdev" netns "$ns"
  ip -n "$ns" addr add "$addr" dev "$vdev"
  ip -n "$ns" link set "$vdev" mtu 1360 up
  ip -n "$ns" link set lo up
  if [ "$side" = B ] && "$fw" -S INPUT | head -1 | grep -q "DROP"; then "$fw" -w 4 -I INPUT 1 "${rule[@]}"; fi
  echo activated
elif [ "$op" = status ]; then
  if [ "$proto" = wg ]; then ip netns exec "$ns" "$W" show "$vdev" latest-handshakes; ip netns exec "$ns" "$W" show "$vdev" transfer; else "$W" show "$vdev" latest-handshakes; "$W" show "$vdev" transfer; fi
elif [ "$op" = cleanup ]; then
  bash "$R.clean"
  systemctl stop "$name-clean.timer" 2>/dev/null || true
  rm -f "$R.clean"
  test ! -e /run/netns/$ns
  test ! -e "$R.key"
  echo cleaned
fi
