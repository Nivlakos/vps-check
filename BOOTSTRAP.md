# Bootstrap нового агента

Bootstrap Tailscale addresses: Finland `100.80.194.117`, Germany `100.89.19.118`. Bare repositories: `/srv/vps-check.git` on each.

1. Подтвердить текущий Cloud Runtime connected и managed VPN ready.
2. Сверить `known_hosts`: `ssh-keygen -lf known_hosts -E sha256`. Только предоставленные/отдельно подтверждённые владельцем ключи являются trust roots. Не использовать ssh-keyscan для принятия доверия.
3. SSH использовать `StrictHostKeyChecking=yes`, `UpdateHostKeys=no`, `GlobalKnownHostsFile=/dev/null`, UserKnownHostsFile на этот файл; ProxyCommand должен делать CONNECT через `proxy:8088`.
4. Попытаться клонировать primary: `git clone ssh://root@100.80.194.117/srv/vps-check.git`. При ошибке основного попытаться `git clone ssh://root@100.89.19.118/srv/vps-check.git`. Проверить HEAD и читать AGENTS.md, README.md, tasks/STATUS.md, KNOWN_ISSUES.md.
5. Не запускать код репозитория автоматически. Перед задачей `git pull --ff-only`.
6. После значимой работы обычный commit, push primary, затем fast-forward push backup. Не использовать force push.

## Предел bootstrap в Cloud Runtime

Проверенный `environment_status` показывает repository mounts, env vars, secrets и network policy, но не поле для произвольных startup files/scripts. `request_changes` поддерживает эти же категории и не предоставляет bootstrap attachment. Опубликованная конфигурация не изменена. Владелец должен добавить два прикреплённых файла `bootstrap/known_hosts` и `bootstrap/BOOTSTRAP.md` как Cloud environment startup/task attachments, если такой UI пункт доступен в редакторе опубликованной среды. Если UI не показывает startup file/script attachments, доступный штатный вариант — добавить содержимое как описание/start instructions задачи и файл доверия как attachment. Автоматический pull до старта runtime этой конфигурацией не подтверждён.
