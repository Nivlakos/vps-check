# Инвентаризация VPS

Снято 2026-12-28 read-only через строгий SSH, кроме RuVDS и UFO. Значения из live-команд отмечены «наблюдалось».

| Узел | Tailscale IP | Live публичные адреса/интерфейсы | VPN counts и каскад |
|---|---|---|---|
| FirstByte Moscow | 100.98.244.0 | наблюдались 91.217.81.63/24 eth0, 2a0c:5d00:3001::255:206/48 | Ранее подтверждено fcwg/fcawg по 20 пиров; fcwan каскад к Germany, table 146, prohibit default, выход 144.31.89.80 |
| U1HOST Finland | 100.80.194.117 | live ens3 2.27.47.99/32, IPv6 2a01:ecc0:1002:a00::2/56; default v4 via 100.64.0.1 | live `wg-direct` 8 peers. Исторически `awg-direct` 8 peers, но `awg` утилита не найдена в PATH. `cxeg43` live 10.253.224.1/30; владелец подтверждает, что `cxfilivewg43` часть RuVDS→Finland, но имя live отличается и точное соответствие не подтверждено |
| U1HOST Germany | 100.89.19.118 | live ens3 144.31.89.80/32, IPv6 2a01:ecc0:40:1ac4::2/56 | live wg0 29, awg0 51, fcwan 1 peer. Ранее fcwan задокументирован как FirstByte cascade. Точные роли прочих интерфейсов не установлены |
| AEZA Finland | 100.86.209.99 | live enp0s3 185.221.196.20/32, IPv6 2a0b:4140:364a::2/48 | live wg0 18, wg-rus 1 |
| UFO | 100.119.175.70 | SSH timeout during banner exchange 2026-12-28; владелец сообщал о проблеме провайдера | Не обследован |
| RuVDS | ранее наблюдавшийся Tailscale IP 100.73.97.9, hostname `ruvds-lkn93` | Текущие публичные адреса недоступны | SSH не проверен: для узла отсутствует trusted known_hosts entry. Исторически RuVDS→U1HOST Finland cascade, интерфейс на Finland заявлен владельцем как `cxfilivewg43` |

## Службы и ресурсы, наблюдение

На проверенных FirstByte, Finland, Germany и AEZA `tailscaled` и `ssh` active. RAM available: FirstByte ~366 MiB, Finland ~659 MiB, Germany ~578 MiB, AEZA ~1692 MiB. Это моментальные значения.
