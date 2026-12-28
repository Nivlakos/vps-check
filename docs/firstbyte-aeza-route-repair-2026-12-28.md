# FirstByte → AEZA обратная маршрутизация

## Причина

На AEZA peer `fbwan` уже имел корректные AllowedIPs:

```text
10.214.13.2/32, 10.214.10.0/24, 10.214.11.0/24
```

Однако kernel-маршруты `10.214.10.0/24` и `10.214.11.0/24` отсутствовали.
`ip route get` направлял оба назначения через `enp0s3`/gateway `10.0.0.1`, а не
через `fbwan`. Это локальная ошибка развёртывания: прежний `/usr/local/sbin/fb-aeza-wan`
настраивал AllowedIPs, forwarding и NAT, но не добавлял маршруты. Признаков того,
что их удалил monitor/reconcile, не найдено: скрипт восстановления также не содержал
команд маршрутизации.

## Исправление

В `/usr/local/sbin/fb-aeza-wan` добавлено идемпотентное:

```sh
ip route replace 10.214.10.0/24 dev fbwan
ip route replace 10.214.11.0/24 dev fbwan
```

Маршруты применены без перезапуска `fbwan`; повторный вызов `start` сохранил их.
При последующей инициализации `fb-aeza.service` они создаются заново. Rollback-скрипт
сохранён на AEZA в `/usr/local/sbin/fb-aeza-route-rollback`; резервная копия до
изменений: `/var/backups/vps-check-aeza-routes-20261228-203346`.

## Сквозная приёмка

Временные source-policy правила для проверки удалены после теста.

- WireGuard-путь `10.214.10.1` → AEZA: ping 3/3, DNS UDP/TCP успешен,
  HTTPS `api.ipify.org` вернул `185.221.196.20`.
- AmneziaWG-путь `10.214.11.1` → AEZA: ping 3/3, DNS UDP/TCP успешен,
  HTTPS вернул `185.221.196.20`.
- RTT до `1.1.1.1`: примерно 23.6–25.3 мс.
- На FirstByte сохранены 20 peer’ов `fcwg` и 20 peer’ов `fcawg`.
- `faeza`, `fbwan`, AEZA `wg0`/`wg-rus`, немецкий `fcwan` и каскад
  RuVDS → U1HOST Finland остались активны.
- IPv6 forwarding на AEZA отключён, глобального IPv6-маршрута в `fbcascade` нет.

## Ограничения

Проверка использовала временные source-policy правила внутри существующего
`fbcascade`; они удалены автоматически. Клиентские профили и постоянные интерфейсы
не изменялись. Автоматический failover на Germany не включался.
