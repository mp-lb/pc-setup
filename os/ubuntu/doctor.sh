check_command "Fitout" fitout --version
check_command "Flatpak" flatpak --version
check_command "Antigravity CLI" agy --version
check_command "Vim" vim --version
check_command "Docker CLI" docker --version
check_command "Docker daemon (local socket access)" docker --host unix:///var/run/docker.sock info
check_command "Docker Compose" docker compose version
check_command "Docker Buildx" docker buildx version
check_command "Docker running" systemctl is-active --quiet docker.service
check_command "Docker enabled at boot" systemctl is-enabled --quiet docker.service
check_command "containerd running" systemctl is-active --quiet containerd.service
check_command "containerd enabled at boot" systemctl is-enabled --quiet containerd.service
check_command "Memory watchdog (oomd swap kill)" grep -qx 'ManagedOOMSwap=kill' /etc/systemd/system/user@.service.d/90-oomd-swap.conf
check_command "inotify watch limit (>= 524288)" test "$(cat /proc/sys/fs/inotify/max_user_watches)" -ge 524288
check_command "inotify instance limit (>= 1024)" test "$(cat /proc/sys/fs/inotify/max_user_instances)" -ge 1024
