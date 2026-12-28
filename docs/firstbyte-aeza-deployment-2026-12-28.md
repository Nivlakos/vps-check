# FirstByte → AEZA WireGuard cascade

Дата развёртывания: 2026-12-28 (UTC).

## Схема

- FirstByte Moscow public IPv4: `91.217.81.63`.
- AEZA Finland public IPv4: `185.221.196.20`.
- FirstByte namespace interface: `faeza`, `10.214.13.2/30`, UDP `40371`.
- AEZA interface: `fbwan`, `10.214.13.1/30`, UDP `40372`.
- Трафик `fcwg` (`10.214.10.0/24`) и `fcawg` (`10.214.11.0/24`) при активном режиме `aeza` выбирает table 146 → `faeza`.
- На AEZA добавлены точечные правила для UDP от `91.217.81.63:40371`, forwarding/NAT только для межсерверной и двух клиентских подсетей.

Немецкий `fcwan` не удалён, остаётся поднятым и используется ручным возвратом.
Каскад RuVDS → U1HOST Finland и интерфейсы AEZA `wg0`/`wg-rus` не изменялись.

## Приёмка

- Повторное WireGuard-рукопожатие FirstByte ↔ AEZA подтверждено; двусторонний транспортный ping во временном стенде дал 0% потерь.
- Постоянный `faeza` имеет свежий handshake, table 146 показывает `default dev faeza` и защитный `prohibit default`.
- Маршрут для входящего трафика из `fcwg` (`ip route get ... from 10.214.10.2 iif fcwg`) выбирает `faeza`.
- Контрольный выход через AEZA вернул `185.221.196.20`; DNS по UDP и TCP через туннель успешно ответил.
- На `fbcascade` отсутствует глобальный IPv6-маршрут (только link-local), поэтому IPv6 не используется для клиентского выхода.
- Сохранены 20 peer-записей `fcwg` и 20 peer-записей `fcawg`.
- Немецкий handshake свежий; `firstbyte-cascade.service`, его monitor timer и `firstbyte-aeza.service` активны.
- `wg0`, `wg-rus` и `fb-aeza.service` на AEZA активны.

## Управление и возврат

Ручной возврат без изменения клиентских профилей:

```sh
/opt/firstbyte-cascade/aeza-cascade switch-germany
```

Ручное включение AEZA:

```sh
/opt/firstbyte-cascade/aeza-cascade switch-aeza
```

Резервные копии изменяемых файлов находятся на VPS в каталогах
`/var/backups/vps-check-firstbyte-aeza-*` (режим `0700`). Временные диагностические
интерфейсы, namespace и правила удалены. Страховочный таймер был остановлен после
успешной приёмки.

## Ограничения проверки

Это приёмочные короткие проверки, а не доказательство долговременной устойчивости.
Автоматический failover между выходами не включён. Монитор FirstByte различает режимы
`germany`/`aeza`; при сбое AEZA он не переключает клиентов автоматически.
