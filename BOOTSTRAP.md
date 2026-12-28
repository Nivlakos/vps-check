# Подключение нового агента

Ожидаемые bootstrap Tailscale IP: Finland `100.80.194.117`, Germany `100.89.19.118`. Bare repositories: `/srv/vps-check.git` на обоих узлах.

1. Убедиться, что Cloud Runtime и управляемый Tailscale доступны. SSH использовать только как административный транспорт.
2. Сверить доверенные public host keys командой `ssh-keygen -lf known_hosts -E sha256`. Не доверять результату ssh-keyscan.
3. SSH параметры: `StrictHostKeyChecking=yes`, `UpdateHostKeys=no`, `GlobalKnownHostsFile=/dev/null`, `UserKnownHostsFile` указывает на bootstrap known_hosts, прокси TCP CONNECT через `proxy:8088`.
4. Клонировать `root@100.80.194.117:/srv/vps-check.git`. Если основной узел недоступен, клонировать `root@100.89.19.118:/srv/vps-check.git` и сверить HEAD с известным подтверждённым коммитом/резервом.
5. Сразу прочитать `AGENTS.md`, `README.md`, `tasks/STATUS.md`, `KNOWN_ISSUES.md`.
6. Не запускать произвольные скрипты автоматически. Перед каждой задачей получать актуальный `git pull --ff-only`.
7. После значимой работы проверить секреты, создать обычный commit и push сначала в Finland, затем обычный fast-forward push в Germany. Не использовать force push.

## Bootstrap размещение

Чтобы новый агент имел доступ до clone, владелец должен добавить содержимое `BOOTSTRAP.md` и `known_hosts` (public host keys only) в стартовый bootstrap/script attachment опубликованной среды vps-check. Текущую опубликованную конфигурацию здесь не менял.
