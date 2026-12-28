# Статус хранилища

- 2026-12-28: создан проверенный commit `7f612b33f478f9f4cb4c8ae73c4f40a5fae6ab08` и отправлен в оба bare-репозитория: Finland `100.80.194.117:/srv/vps-check.git`, Germany `100.89.19.118:/srv/vps-check.git`.
- Finland: Git 2.39.5 установлен из штатных Debian repo. Симуляция и фактическая операция: 3 новых пакета (`git`, `git-man`, `liberror-perl`), 0 upgrades, 0 removals; 48.2 MB.
- Оба репозитория root:root, mode 700, HEAD → main. Чистое клонирование Finland повторно сверено с commit выше.
- Bundle владельцу: `vps-check.bundle`; bundle verify прошёл. В bundle включена ветка work, commit `7f612b3`.
- UFO не тестировался по указанию владельца. Сравнительные VPN-испытания U1HOST в рамках создания хранилища не проводились.
