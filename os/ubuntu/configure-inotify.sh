#!/bin/bash
# Raises the inotify watch limit so file watchers (dev servers, editors, test
# runners) don't fail with ENOSPC on large repos.
set -euo pipefail

conf=/etc/sysctl.d/60-inotify.conf
watches=524288
content="fs.inotify.max_user_watches=$watches"

if [ "$(cat "$conf" 2>/dev/null)" != "$content" ]; then
  echo "$content" | sudo tee "$conf" >/dev/null
fi

if [ "$(cat /proc/sys/fs/inotify/max_user_watches)" != "$watches" ]; then
  sudo sysctl --load "$conf" >/dev/null
fi

echo "inotify: max_user_watches=$(cat /proc/sys/fs/inotify/max_user_watches)."
