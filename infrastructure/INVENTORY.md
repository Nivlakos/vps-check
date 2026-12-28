# Инвентаризация VPS

Снимки чтения: 2026-12-28 10:11–10:17 UTC. Источники: строгий административный SSH через управляемый Tailscale CONNECT-прокси, команды `hostname`, `/etc/os-release`, `uname`, `free`, `df`, `ip`, `wg`/`awg`, `systemctl`, `iptables` и `nft`. Повторные снимки после опытов сохранены в `infrastructure/snapshots/2026-12-28/`; временные `vc*` объекты отсутствуют. Отсутствие значения означает, что оно не подтверждено.

| Узел | Публичный IPv4 / глобальный IPv6 | Tailscale IP | ОС / ядро | CPU; RAM; диск `/` |
|---|---|---|---|---|
| RuVDS `ruvds-lkn93` | 194.87.239.48; глобальный IPv6 не наблюдался | 100.73.97.9 | Debian 12; 6.1.0-52-amd64 | 1 vCPU; 439 MiB; 9.7 GiB |
| FirstByte Moscow `vm5057611.firstbyte.club` | 91.217.81.63; 2a0c:5d00:3001::255:206 | 100.98.244.0 | Debian 13; 6.12.41+deb13-amd64 | 1 vCPU; 715 MiB; 8.8 GiB |
| U1HOST Finland `vm1440877.hosted-by.u1host.com` | 2.27.47.99; 2a01:ecc0:1002:a00::2 | 100.80.194.117 | Debian 12; 6.1.0-45-amd64 | 1 vCPU; 960 MiB; 9.9 GiB |
| U1HOST Germany `vm1171803.hosted-by.u1host.com` | 144.31.89.80; 2a01:ecc0:40:1ac4::2 | 100.89.19.118 | Debian 12; 6.1.0-45-amd64 | 1 vCPU; 960 MiB; 9.9 GiB |
| AEZA Finland `raw-plum.ptr.network` | 185.221.196.20; 2a0b:4140:364a::2 | 100.86.209.99 | Debian 12; 6.1.0-44-amd64 | 1 vCPU; 1967 MiB; 30 GiB |
| UFO | публичные адреса и ресурсы сейчас не проверены | 100.119.175.70 | не подтверждено | не подтверждено |

Свободная память на момент снимка: RuVDS 272 MiB, FirstByte 350 MiB, Finland 653 MiB, Germany 571 MiB, AEZA 1692 MiB. Свободный диск: соответственно 5.1, 6.3, 7.0, 4.7, 25 GiB. Эти показатели изменяются со временем. UFO исключён владельцем из текущих испытаний; последняя попытка SSH 2026-12-28 завершилась тайм-аутом баннера. Повторного подключения не было.

## VPN и каскады

| Узел | Рабочие интерфейсы, адреса, порт и число пиров | MTU и роль |
|---|---|---|
| RuVDS | `wg-in` 10.30.0.1/24, UDP 51820, 51 пир; в `cxclient43` — `cxclwg43` 10.253.226.2/32, UDP 34476, 1 пир; в `cxfilive43` — `cxentry43` 10.253.226.1/32, UDP 49504, 1 пир, `cxfilivewg43` 10.253.225.1/32, UDP 49506, 1 пир | WireGuard; `cxfilive43` — рабочий каскад к Finland |
| FirstByte | в `fbcascade`: `fcwg` 10.214.10.1/24, UDP 51820, 20 пиров; `fcawg` 10.214.11.1/24, UDP 51821, 20 пиров; `fcwan` 10.214.12.2/30, UDP 51981, 1 пир | `fcwg` WireGuard; `fcawg`/`fcwan` AmneziaWG; все MTU 1380. `fcwan` — рабочий каскад к Germany |
| U1HOST Finland | `wg-direct` 10.70.0.1/24 и fd9d:975f:8a2e:70::1/64, UDP 49283, 8 пиров; `awg-direct` 10.71.0.1/24 и fd9d:975f:8a2e:71::1/64, UDP 49367, 8 пиров; в `cxfilive43` — `cxfilivewg43` 10.253.225.2/32, UDP 49507, 1 пир | `wg-direct` WireGuard, `awg-direct` AmneziaWG userspace, оба MTU 1280; `cxfilivewg43` WireGuard, MTU 1380, рабочий каскад от RuVDS |
| U1HOST Germany | `wg0` 10.8.0.1/24, UDP 51820, 29 пиров; `awg0` 10.9.0.1/24, UDP 51821, 51 пир; `fcwan` 10.214.12.1/30, UDP 51982, 1 пир | `wg0` WireGuard; `awg0` AmneziaWG userspace; `fcwan` AmneziaWG, рабочий каскад от FirstByte. MTU клиентских AWG 1280; `fcwan` 1380 |
| AEZA | `wg0` 10.8.0.1/24, UDP 51820, 18 пиров; `wg-rus` 10.20.0.1/30, UDP 51821, 1 пир | WireGuard; назначение `wg-rus` по одному имени не утверждается |

Точные MTU RuVDS и AEZA в текущем снимке не записаны и требуют отдельного чтения. Число пиров означает число записей в конфигурации интерфейса, а не число одновременно активных клиентов.

## Службы, маршруты и безопасность

- `ssh`, `tailscaled` и `fail2ban` активны и включены в автозапуск на всех пяти доступных VPS.
- FirstByte: `firstbyte-cascade.service` и `firstbyte-cascade-monitor.timer` включены. В `fbcascade` default через `fcwan` и защитный `prohibit default`; публичный default через eth0/91.217.81.1. Измеренный ранее выход рабочего каскада — 144.31.89.80.
- Germany: `firstbyte-cascade.service`, `firstbyte-cascade-monitor.timer`, `awg0-healthcheck.timer` включены. Публичный default через ens3/100.64.0.1; `iptables` NAT содержит MASQUERADE на ens3, в том числе для 10.9.0.0/24.
- Finland: `u1host-awg-direct.service` и `u1host-awg-direct-reconcile.timer` включены. Публичный default через ens3/100.64.0.1. В `cxfilive43` default через veth `cxegn43` к root-стороне `cxeg43`.
- RuVDS: публичный default через eth0/194.87.236.1. `wg-in` направляется отдельными правилами в таблицу 143; `cxfilive43` имеет default через `cxfilivewg43` и защитный `prohibit default`. Название службы мониторинга этого каскада текущим выборочным списком не подтверждено.
- AEZA: `wg-quick@wg0` включён и активен. Публичный default через enp0s3/10.0.0.1. NAT содержит MASQUERADE на enp0s3 и для 10.20.0.0/30.
- INPUT policy: ACCEPT на RuVDS, FirstByte и Finland; DROP на Germany и AEZA, где применяются UFW/Fail2ban цепочки. Правила nft/iptables необходимо сравнивать без динамических счётчиков. Исторический нормализованный снимок AEZA совпадал с контрольным построчно, но это не удостоверяет всякое последующее состояние.
- DNS nameservers в `/etc/resolv.conf`: RuVDS 8.8.8.8, 9.9.9.9; FirstByte 77.88.8.8, 77.88.8.1 и Google IPv6; Finland 1.1.1.1, 8.8.8.8, Google/Cloudflare IPv6; Germany Cloudflare/Google IPv4 и IPv6; AEZA 8.8.8.8, 1.1.1.1. Это содержимое файла, а не доказательство фактического DNS пути клиентов.

## Работающие службы и автозапуск

В выборке `systemctl list-units --type=service --state=running` 2026-12-28 10:47 UTC на всех пяти узлах работали `ssh`, `tailscaled`, `fail2ban`, `cron`, `dbus`, `systemd-journald`, `systemd-logind` и `systemd-udevd`. `ssh`, `tailscaled`, `fail2ban`, `cron` имеют состояние автозапуска `enabled`; базовые службы systemd в основном `static`. `qemu-guest-agent` работал на FirstByte, Finland, Germany и AEZA (`static`). Тестовые transient-службы `vc*` в выборке намеренно исключены.

Дополнительно: на RuVDS работали и были включены `codex-fi-live43`, `chrony`, `dnsmasq`; `vpsguard` работал, но имел `disabled` в `systemctl is-enabled`. На Finland работали и были включены `codex-fi-live43`, `u1host-awg-direct`. На Germany работал и был включён `xray`. `firstbyte-cascade.service` на FirstByte и Germany включён, но не входил в список служб в состоянии `running` при выборке; по одному этому списку нельзя делать вывод об отказе oneshot-службы, поэтому работоспособность каскада проверялась интерфейсами и рукопожатиями. Остальные активные службы перечислены в снимках `infrastructure/snapshots/2026-12-28/*-services-readonly.txt`.

## Файлы и пробелы

Каталоги конфигурации подтверждены: `/etc/wireguard` на RuVDS, Finland, Germany и AEZA; `/opt/firstbyte-cascade` на FirstByte и Germany; `/opt/u1host-awg` на Finland. Каталог клиентских профилей `/etc/wireguard/clients` обнаружен на Germany и AEZA. `/var/backups` существует на всех пяти, но наличие конкретных резервных копий VPN не подтверждено. Содержимое ключей и клиентских профилей не читалось и не переносилось.

Главные ограничения текущего снимка: UFO недоступен; перечень всех прикладных служб и точное расположение резервных копий не установлен; не доказана долговременная стабильность каскадов. На FirstByte, Finland и Germany по одному vCPU, поэтому сравнительные нагрузочные замеры чувствительны к текущей клиентской активности.
