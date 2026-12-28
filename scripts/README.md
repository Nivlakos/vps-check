# Диагностические команды

Подтверждённые read-only команды:

- Trust keys: `ssh-keygen -lf known_hosts -E sha256`. Успех — отпечаток совпадает с отдельно подтверждённым владельцем.
- Route/interface: `ip route get PUBLIC_IP`, `ip -6 addr show scope global`, `ip -6 route show default`. Не менять маршруты.
- Resources/services: `free -m`, `df -h /srv`, `systemctl is-active tailscaled ssh` и только известные службы. Чтение.
- Firewall comparison: `iptables-save`/`ip6tables-save`; удалить только счётчики вида `[n:n]` и generated timestamp. Строки/порядок сохранять.
- Strict SSH: `StrictHostKeyChecking=yes`, `UpdateHostKeys=no`, Tailscale SSH through proxy for admin. Do not treat ssh-keyscan as trust source.

Временные VPN/load scripts в этом хранилище пока не включены как approved tools. Требования для их создания: отдельный явно включаемый режим, conflict check, cleanup timer до запуска и запись результатов без ключей.
