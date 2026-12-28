# Статус

- 2026-12-28: RuVDS key `100.73.97.9` owner-provided, key SHA256 `sCK7wbZYojl325oQYVOa6/rIZTIlkj8+qGgI+/AFb5E` locally verified; strict SSH root succeeded.
- RuVDS live: `ruvds-lkn93`, `wg-in`, `cxlroot43`, netns `cxfilive43`, public IPv4 194.87.239.48; `cxlroot43@if4` veth peer in `cxfilive43`. Finland `cxeg43@if2` links to same named namespace; namespace hosts `cxfilivewg43`. Cascade relationship is corroborated by owner statement and live veth/netns details.
- U1HOST Finland `wg-direct` live 8 peers; `/opt/u1host-awg/bin/awg` reports `awg-direct` 8 peers. No config changed.
- UFO SSH timed out during banner exchange; skipped.
- Diagnostic library added. Python/shell syntax checks passed.
- Bootstrap instructions and env values prepared; published startup attachment is not available in observed API schema. Owner may add provided files to task attachments if UI supports it; run after Runtime/Tailscale/proxy ready.
- Bare repo heads currently need sync after this update; current local work proceeds to ordinary commit/push and bundle creation.
