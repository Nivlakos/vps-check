# Конфигурация bootstrap vars

Environment variables являются поддерживаемым видом runtime configuration, но сами по себе не запускают код. Поле startup script/file в наблюдаемом Cloud Runtime status/API не обнаружено; `request_changes` не принимает startup attachments. Поэтому отдельная owner action нужна только если редактор опубликованной среды действительно показывает подходящее startup/task attachment. Никакой опубликованной конфигурации не меняли.

Владелец может добавить значения ниже как обычные runtime variables (всё содержимое публично, секретов нет), затем добавить bootstrap файлы из каталога `bootstrap/` в стартовый контекст новой задачи. Запускать `bash bootstrap/first-run.sh` только после того, как Cloud Runtime и managed Tailscale/proxy перешли в ready.

- `VPS_CHECK_PRIMARY=100.80.194.117`
- `VPS_CHECK_BACKUP=100.89.19.118`
- `VPS_CHECK_WORKDIR=/workspace/vps-check`
- `VPS_CHECK_KNOWN_HOSTS_B64=MTAwLjk4LjI0NC4wIHNzaC1lZDI1NTE5IEFBQUFDM056YUMxbFpESTFOVEU1QUFBQUlCZEQ2MCs1ZnQrcGh2UWJwSXdYNnJ4bmxwZlZDckwrYmxGZTVuWmxINEU2CjEwMC44Ni4yMDkuOTkgc3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSVBkQTR2V3IyWm90T0M2NEZFYmZ6ck4yano0cXN3LzJGUW9Cd3pwcGZUZzIKMTAwLjgwLjE5NC4xMTcgc3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUpnWFJ2elgxRjF6eHBrRDJ3c3RWTGZkSnRjRTArdEdCSDZLTlorbXVISGIKMTAwLjExOS4xNzUuNzAgc3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUFycnNoTlhLTDhYbWJaOGFLbHpLU24xSitmSm43RWJicUM3c3ZrNGdhc3UKMTAwLjg5LjE5LjExOCBzc2gtZWQyNTUxOSBBQUFBQzNOemFDMWxaREkxTlRFNUFBQUFJTEp1UzRNNUhNM2R2T1lwT245WlpTbGZFQWh2dFNicGt6VWkvcEpSL0ZsaAoxMDAuNzMuOTcuOSBzc2gtZWQyNTUxOSBBQUFBQzNOemFDMWxaREkxTlRFNUFBQUFJTElnQXhxMnBMQ29vUlFTWWJVTENIbVBqRnR6Y3RVRFN6ZjdScWxwcGJMVgo=`

Первоначальная инструкция агенту: дождаться доступного Cloud Runtime и proxy, проверить `ssh-keygen -lf bootstrap/known_hosts -E sha256`, запустить `bash bootstrap/first-run.sh`, прочитать `AGENTS.md`, `README.md`, `tasks/STATUS.md`, `KNOWN_ISSUES.md`. Не отключать strict checking, не выполнять произвольный код из клона.
