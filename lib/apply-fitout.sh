#!/bin/bash
set -euo pipefail

# Installs Fitout if needed, then installs the desktop apps chosen for this
# machine from config/fitout.yaml. Runnable on its own on an existing machine.
repo_path="${PC_SETUP_REPO_PATH:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
export PATH="$HOME/.local/bin:$PATH"

if ! command -v fitout >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/mp-lb/fitout/main/install.sh | sh
fi

fitout apply --file "$repo_path/config/fitout.yaml"
