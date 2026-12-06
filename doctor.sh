#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/output.sh"
source "$SCRIPT_DIR/lib/paths.sh"

failures=0

check_command() {
  local name="$1"
  local command_name="$2"
  shift 2

  if command -v "$command_name" >/dev/null 2>&1; then
    if [ "$#" -gt 0 ] && ! "$command_name" "$@" >/dev/null 2>&1; then
      error "$name: command exists but health check failed"
      failures=$((failures + 1))
      return
    fi

    success "$name: $(command -v "$command_name")"
  else
    error "$name: missing command '$command_name'"
    failures=$((failures + 1))
  fi
}

check_absent_dir() {
  local label="$1"
  local dir="$2"

  if [ -d "$dir" ]; then
    error "$label: legacy directory still exists at $dir"
    failures=$((failures + 1))
  else
    success "$label: absent"
  fi
}

check_recommended_command() {
  local name="$1"
  local command_name="$2"
  shift 2

  if command -v "$command_name" >/dev/null 2>&1; then
    if [ "$#" -gt 0 ] && ! "$command_name" "$@" >/dev/null 2>&1; then
      note "$name: optional command '$command_name' is installed but unhealthy"
      return
    fi

    success "$name: $(command -v "$command_name")"
  else
    note "$name: optional command '$command_name' is not installed"
  fi
}

source "$PC_SETUP_REPO_PATH/lib/runtime-path.sh"

if command -v mise >/dev/null 2>&1; then
  PATH="$(mise exec -- printenv PATH)"
  export PATH
fi

log "Checking host tools."
check_command "GitHub CLI" gh
check_command "mise" mise
check_command "Node" node --version
check_command "pnpm" pnpm --version
check_command "Claude Code" claude --version
check_command "Codex CLI" codex --version
check_command "Forum" fm --version
check_command "Berth" berth --version
check_command "Zapper" zap --version
check_command "Clerk CLI" clerk --version
check_command "AWS CLI" aws --version
check_command "Google Cloud CLI" gcloud --version
check_command "1Password CLI" op --version
check_command "Render CLI" render --version
check_command "Axiom CLI" axiom version
check_command "Vercel CLI" vercel --version
check_command "EAS CLI" eas --version
check_command "Cloudflare CLI" cf --version
check_command "Overmind" overmind --version
check_command "Go Task" task --version
check_command "Typst" typst --version
check_command "lsof" lsof
check_command "tree" tree --version
check_command "zsh" zsh --version

log "Checking global agent instructions."
for instructions_file in "$HOME/.codex/AGENTS.md" "$HOME/.claude/CLAUDE.md"; do
  if [ -s "$instructions_file" ]; then
    success "Global instructions: $instructions_file"
  else
    error "Global instructions: missing or empty $instructions_file; run bin/install-global-instructions"
    failures=$((failures + 1))
  fi
done

log "Checking Work folder scaffold."
for scaffold_dir in _scratch _instances _archive _meta; do
  if [ -d "$PC_SETUP_WORKSPACE/$scaffold_dir" ]; then
    success "Work scaffold: $PC_SETUP_WORKSPACE/$scaffold_dir"
  else
    error "Work scaffold: missing $PC_SETUP_WORKSPACE/$scaffold_dir; run bin/install-work-scaffold"
    failures=$((failures + 1))
  fi
done
if [ -s "$PC_SETUP_WORKSPACE/_meta/delivery-policies.json" ]; then
  success "Delivery policies: $PC_SETUP_WORKSPACE/_meta/delivery-policies.json"
else
  note "Delivery policies: $PC_SETUP_WORKSPACE/_meta/delivery-policies.json not present"
fi

log "Checking shared npm globals."
if [ "$(npm prefix --global 2>/dev/null)" = "$HOME/.local/share/npm-global" ]; then
  success "npm: shared global prefix"
else
  error "npm: expected ~/.local/share/npm-global; run bin/install-host-clis"
  failures=$((failures + 1))
fi
for host_cli in fm berth zap pm2 clerk codex; do
  if [ "$(command -v "$host_cli")" != "$HOME/.local/share/npm-global/bin/$host_cli" ]; then
    error "$host_cli: not resolving through the shared npm prefix"
    failures=$((failures + 1))
  fi
done

if [[ "$OSTYPE" == darwin* ]]; then
  # shellcheck source=os/macos/login-shell.sh
  source "$SCRIPT_DIR/os/macos/login-shell.sh"
  source "$SCRIPT_DIR/os/macos/doctor.sh"
else
  # shellcheck source=os/ubuntu/login-shell.sh
  source "$SCRIPT_DIR/os/ubuntu/login-shell.sh"
  source "$SCRIPT_DIR/os/ubuntu/doctor.sh"
fi

log "Checking GitHub Git credentials."
if git config --global --get-all credential.https://github.com.helper | grep -Eq 'gh[[:space:]]+auth[[:space:]]+git-credential'; then
  success "GitHub: Git uses the gh credential helper"
else
  error "GitHub: run gh auth setup-git --hostname github.com"
  failures=$((failures + 1))
fi

log "Checking legacy runtime cleanup."
check_absent_dir "nvm" "$HOME/.nvm"
check_absent_dir "pyenv" "$HOME/.pyenv"
check_absent_dir "rbenv" "$HOME/.rbenv"
check_absent_dir "old gcloud installer" "$HOME/google-cloud-sdk"

login_shell=$(get_login_shell || true)
if [[ "$login_shell" == */zsh ]]; then
  success "Login shell: $login_shell"
else
  error "Login shell: zsh is not configured"
  failures=$((failures + 1))
fi

if [ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then
  success "Oh My Zsh: installed"
else
  error "Oh My Zsh: missing"
  failures=$((failures + 1))
fi

for profile in zshenv zshrc; do
  rc_file="${ZDOTDIR:-$HOME}/.$profile"
  if grep -Fq "PC_SETUP_REPO_PATH/env/$profile" "$rc_file" 2>/dev/null; then
    success "Shell bridge: $rc_file sources pc-setup"
  else
    error "Shell bridge: $rc_file does not source pc-setup; run bin/install-shell"
    failures=$((failures + 1))
  fi
done

# Do not let this process's activated PATH hide a broken shell bridge.
if env -i HOME="$HOME" ZDOTDIR="${ZDOTDIR:-$HOME}" PATH=/usr/bin:/bin /bin/zsh -c '
  for tool in mise node pnpm fm berth zap; do
    command -v "$tool" >/dev/null || exit 1
  done
  node --version >/dev/null && pnpm --version >/dev/null
'; then
  success "Non-interactive zsh: runtimes and host CLIs available from a clean PATH"
else
  error "Non-interactive zsh: missing or unhealthy tools; run bin/install-shell and mise reshim"
  failures=$((failures + 1))
fi

if [ -f "$HOME/.aws/config" ] && cmp -s "$SCRIPT_DIR/env/aws-config" "$HOME/.aws/config"; then
  success "AWS config: ~/.aws/config matches pc-setup"
elif [ -f "$HOME/.aws/config" ]; then
  note "AWS config: existing file differs from the MAP Lab template"
else
  error "AWS config: ~/.aws/config is missing"
  failures=$((failures + 1))
fi

if [ "$failures" -eq 0 ]; then
  success "Doctor passed."
else
  error "Doctor found $failures issue(s)."
  exit 1
fi
