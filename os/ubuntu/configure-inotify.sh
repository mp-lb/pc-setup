#!/bin/bash
# Raises the inotify limits so file watchers (dev servers, editors, test
# runners) don't fail on large repos (ENOSPC) or when many apps watch files
# at once (EMFILE).
set -euo pipefail

conf=/etc/sysctl.d/60-inotify.conf
watches=524288
instances=1024
content="fs.inotify.max_user_watches=$watches
fs.inotify.max_user_instances=$instances"

if [ "$(cat "$conf" 2>/dev/null)" != "$content" ]; then
  echo "$content" | sudo tee "$conf" >/dev/null
fi

if [ "$(cat /proc/sys/fs/inotify/max_user_watches)" != "$watches" ] ||
  [ "$(cat /proc/sys/fs/inotify/max_user_instances)" != "$instances" ]; then
  sudo sysctl --load "$conf" >/dev/null
fi

echo "inotify: max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches), max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)."
