#!/bin/bash
set -euo pipefail

# Installs the 1Password CLI (`op`) from 1Password's signed apt repository.
# Also runnable on an existing machine without repeating the full bootstrap.
# Uses the same keyring and sources file as the 1Password desktop package, so
# installing both never leaves duplicate repository definitions.
arch="$(dpkg --print-architecture)"

sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg

curl -fsSL https://downloads.1password.com/linux/keys/1password.asc |
  gpg --batch --yes --dearmor |
  sudo tee /usr/share/keyrings/1password-archive-keyring.gpg >/dev/null
sudo chmod 644 /usr/share/keyrings/1password-archive-keyring.gpg
sudo tee /etc/apt/sources.list.d/1password.sources >/dev/null <<SOURCES
Types: deb
URIs: https://downloads.1password.com/linux/debian/$arch
Suites: stable
Components: main
Architectures: $arch
Signed-By: /usr/share/keyrings/1password-archive-keyring.gpg
SOURCES
sudo chmod 644 /etc/apt/sources.list.d/1password.sources

# debsig-verify policy, so the package signature itself is checked too.
sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22 /usr/share/debsig/keyrings/AC2D62742012EA22
curl -fsSL https://downloads.1password.com/linux/debian/debsig/1password.pol |
  sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol >/dev/null
curl -fsSL https://downloads.1password.com/linux/keys/1password.asc |
  gpg --batch --yes --dearmor |
  sudo tee /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg >/dev/null

sudo apt-get update
sudo apt-get install -y 1password-cli
