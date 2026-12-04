#!/bin/bash
set -euo pipefail

# Optional desktop apps stay outside the base bootstrap; run this on demand.
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v flatpak >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y flatpak
fi

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

mapfile -t apps < <(grep -Ev '^\s*(#|$)' "$script_dir/flatpak-apps.txt")
flatpak install --user --noninteractive flathub "${apps[@]}"
