# Диагностическая библиотека

Все команды чтения не меняют конфигурацию. Перед использованием wrapper должны быть корректно настроены `known_hosts` и `connect_proxy.py` из `bootstrap/`.

| Файл | Назначение / параметры | Зависимости и эффект |
|---|---|---|
| `ssh-admin.sh` | `HOST_ALIAS COMMAND...`; административный SSH | ssh, Python proxy helper; strict host checking; команда удалённая, скрипт сам режим команды не классифицирует |
| `fleet-inventory.sh` | краткий read-only доступность/ресурсы узлов | ssh, proxy, iproute2; по каждому host показывает точную ошибку, продолжает список |
| `vpn-readonly.sh` | интерфейсы и peer counts wg/awg без endpoint/key output | wg, ip; AWG ищется в известных безопасных путях |
| `network-readonly.sh` | `PUBLIC_IPV4 [PUBLIC_IPV6]`, routes, global addresses, resolver, firewall | iproute2, resolvectl optional, nft or iptables; чтение, вывод ruleset |
| `firewall-normalize.py` | stdin из iptables-save; удаляет счётчики и заголовочную дату, порядок строк сохраняет | Python 3; stdout only |
| `tcp-bench.py` | `server|send|receive PUBLIC_IP PORT`; одна TCP передача до 10 s | Python 3; запускается только явно, требует заранее согласованного входного firewall/порта; server слушает указанный адрес |
| `temp-cleanup.sh` | exact interface name `vpscheck-xxxx`, удаление interface и правил INPUT с exact comment | bash, ip, iptables; разрушает только совпадающие временные объекты, применять лишь к собственному ID |
| `temp-vpn-runbook.sh` | `--preflight` показывает состояние для проверки конфликтов | bash, ip, wg, systemd-run, ss; preflight read-only. Автоматический setup специально не реализован: требует per-experiment review и cleanup timer |
| `sync-repositories.sh` | normal push main then compare remote refs | git, строго настроенный `GIT_SSH_COMMAND`; no force push |

Короткая latency/loss проверка: `ping -n -c 10 -W 1 PUBLIC_IP`. Не использовать Tailscale IP как measurement destination. Для TCP/UDP нагрузочных тестов выбирать отдельное согласованное окно, ограничивать направление/длительность и останавливать при деградации рабочего VPN. UDP требует отдельного парного receiver; библиотека пока не предоставляет автоматический UDP load runner.
