#!/bin/bash
# Peer counts only; avoids printing public keys/endpoints. No mutation.
set -u
command -v wg >/dev/null || { echo 'wg missing'; exit 1; }
for dev in $(wg show interfaces); do printf '%s peers=' "$dev"; wg show "$dev" peers | wc -l; done
for tool in /opt/u1host-awg/bin/awg /opt/firstbyte-cascade/awg /usr/bin/awg; do
  [ -x "$tool" ] || continue
  for dev in $($tool show interfaces 2>/dev/null); do printf '%s %s peers=' "$tool" "$dev"; $tool show "$dev" peers | wc -l; done
done
ip -br link
