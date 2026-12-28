#!/bin/bash
# Run inside checked-out repository. Normal fast-forward only, no force push.
set -euo pipefail
: "${GIT_SSH_COMMAND:?set strict SSH command with verified known_hosts and managed proxy}"
git fetch --all --prune
git push ssh://root@100.80.194.117/srv/vps-check.git HEAD:refs/heads/main
git push ssh://root@100.89.19.118/srv/vps-check.git HEAD:refs/heads/main
primary=$(git ls-remote ssh://root@100.80.194.117/srv/vps-check.git refs/heads/main | cut -f1)
backup=$(git ls-remote ssh://root@100.89.19.118/srv/vps-check.git refs/heads/main | cut -f1)
test "$primary" = "$backup" || { echo "primary/backup mismatch" >&2; exit 1; }
printf 'matching commit %s\n' "$primary"
