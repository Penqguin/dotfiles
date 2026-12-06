#!/usr/bin/env bash
# Cross-platform dotfiles installer for macOS, Linux, WSL, and Git Bash.
#
# Quick install:
#   curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash
#
# Options (via `bash -s -- <flags>` when piping):
#   --with-tools       Also run tools.sh to install core CLI tooling (nvim, tmux, ripgrep, etc.)
#   --with-gui         With --with-tools, also install GUI/WM & Nerd Fonts (Ghostty, PengWM, macmon)
#   --with-dev         With --with-tools, also install dev toolchains (uv, bun, rust, go, cmake, ninja)
#   --all              Install configs + all tooling (core + gui + dev)
#   --symlink          Symlink configs into place (default)
#   --copy             Copy configs instead of symlinking
#   --only a,b,c       Install only selected modules
#   --skip a,b,c       Skip selected modules
#   --dir <path>       Dotfiles checkout directory (default: ~/.dotfiles)
#   --dry-run          Print actions without making changes
#   -h, --help         Show this help message
#
# Modules:
#   Cross-platform: nvim, tmux, ghostty, zsh, git, fastfetch, btop, opencode, vscode
#   macOS-only:     pengwm, macmon

set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/Penqguin/dotfiles.git}"
DOTFILES_TARBALL="${DOTFILES_TARBALL:-https://github.com/Penqguin/dotfiles/archive/refs/heads}"
DOTFILES_BRANCH="${DOTFILES_BRANCH:-main}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
MODE="symlink"
WITH_TOOLS="${DOTFILES_WITH_TOOLS:-0}"
TOOLS_ARGS=()
ONLY_LIST="${DOTFILES_ONLY:-}"
SKIP_LIST="${DOTFILES_SKIP:-}"
DRY_RUN="${DOTFILES_DRY_RUN:-0}"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_ROOT="$HOME/.dotfiles-backup/$TIMESTAMP"
BACKUP_CREATED=0

usage() {
  cat <<'EOF'
Usage: install.sh [OPTIONS]

Options:
  --with-tools       Install core CLI tooling via tools.sh (nvim, tmux, rg, fd, fzf, ...)
  --with-gui         With --with-tools, also install Ghostty, Nerd Fonts, macOS PengWM & macmon
  --with-dev         With --with-tools, also install dev toolchains (uv, bun, rust, go, ...)
  --all              Install configs + all tooling (core + gui + dev)
  --symlink          Symlink configs from dotfiles dir (default)
  --copy             Copy configs instead of symlinking
  --only a,b,c       Install only the listed comma-separated modules
  --skip a,b,c       Skip the listed comma-separated modules
  --dir <path>       Checkout directory (default: ~/.dotfiles)
  --dry-run          Show what would change without modifying files
  -h, --help         Show this help message

Modules:
  nvim, tmux, ghostty, zsh, git, fastfetch, btop, opencode, vscode
  pengwm, macmon (macOS only)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --with-tools) WITH_TOOLS=1 ;;
    --with-gui) WITH_TOOLS=1; TOOLS_ARGS+=("--with-gui") ;;
    --with-dev) WITH_TOOLS=1; TOOLS_ARGS+=("--with-dev") ;;
    --all) WITH_TOOLS=1; TOOLS_ARGS+=("--all") ;;
    --symlink) MODE="symlink" ;;
    --copy) MODE="copy" ;;
    --only)
      shift
      [ $# -gt 0 ] || { echo "Error: --only requires a value" >&2; exit 1; }
      ONLY_LIST="$1"
      ;;
    --skip)
      shift
      [ $# -gt 0 ] || { echo "Error: --skip requires a value" >&2; exit 1; }
      SKIP_LIST="$1"
      ;;
    --dir)
      shift
      [ $# -gt 0 ] || { echo "Error: --dir requires a path" >&2; exit 1; }
      DOTFILES_DIR="$1"
      ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

detect_os() {
  case "$(uname -s)" in
    Darwin) echo "macos" ;;
    Linux)
      if grep -qiE "(microsoft|wsl)" /proc/version 2>/dev/null; then
        echo "wsl"
      else
        echo "linux"
      fi
      ;;
    MINGW*|MSYS*|CYGWIN*) echo "gitbash" ;;
    *) echo "unknown" ;;
  esac
}

OS="$(detect_os)"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }

csv_contains() {
  local csv=",$1,"
  local item=",$2,"
  case "$csv" in
    *"$item"*) return 0 ;;
    *) return 1 ;;
  esac
}

should_install() {
  local mod="$1"
  if [ -n "$ONLY_LIST" ]; then
    csv_contains "$ONLY_LIST" "$mod" || return 1
  fi
  if [ -n "$SKIP_LIST" ]; then
    if csv_contains "$SKIP_LIST" "$mod"; then
      return 1
    fi
  fi
  return 0
}

# Detect if running directly from an existing local checkout
SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [ -d "$SCRIPT_DIR/config" ] && [ -d "$SCRIPT_DIR/shell" ] && [ "$DOTFILES_DIR" = "$HOME/.dotfiles" ]; then
    DOTFILES_DIR="$SCRIPT_DIR"
  fi
fi

bootstrap_repo() {
  if [ -d "$DOTFILES_DIR/config" ] && [ -d "$DOTFILES_DIR/shell" ]; then
    if [ -d "$DOTFILES_DIR/.git" ] && command -v git >/dev/null 2>&1; then
      if [ "$DOTFILES_DIR" != "$SCRIPT_DIR" ]; then
        info "Updating existing dotfiles in $DOTFILES_DIR"
        if [ "$DRY_RUN" -eq 0 ]; then
          git -C "$DOTFILES_DIR" pull --ff-only || warn "git pull skipped (local changes or offline)"
        fi
      else
        info "Using local dotfiles checkout at $DOTFILES_DIR"
      fi
    else
      info "Using existing dotfiles directory at $DOTFILES_DIR"
    fi
    return
  fi

  info "Fetching dotfiles into $DOTFILES_DIR"
  if [ "$DRY_RUN" -eq 1 ]; then
    ok "[dry-run] Would fetch $DOTFILES_REPO ($DOTFILES_BRANCH) -> $DOTFILES_DIR"
    return
  fi

  if command -v git >/dev/null 2>&1; then
    git clone --depth 1 --branch "$DOTFILES_BRANCH" "$DOTFILES_REPO" "$DOTFILES_DIR"
  elif command -v curl >/dev/null 2>&1 && command -v tar >/dev/null 2>&1; then
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "$tmp_dir"' EXIT
    curl -fsSL "${DOTFILES_TARBALL}/${DOTFILES_BRANCH}.tar.gz" | tar -xz -C "$tmp_dir"
    mkdir -p "$(dirname "$DOTFILES_DIR")"
    mv "$tmp_dir"/dotfiles-* "$DOTFILES_DIR"
    rm -rf "$tmp_dir"
    trap - EXIT
  else
    echo "Error: need either 'git' or 'curl + tar' to download dotfiles." >&2
    exit 1
  fi
}

backup_target() {
  local dst="$1"
  local rel="${dst#$HOME/}"
  if [ "$rel" = "$dst" ]; then
    rel="$(basename "$dst")"
  fi
  local bpath="$BACKUP_ROOT/$rel"
  if [ "$DRY_RUN" -eq 1 ]; then
    warn "[dry-run] Would back up $dst -> $bpath"
    return
  fi
  mkdir -p "$(dirname "$bpath")"
  mv "$dst" "$bpath"
  BACKUP_CREATED=1
  warn "Backed up $dst -> $bpath"
}

install_item() {
  local src="$1"
  local dst="$2"

  if [ ! -e "$src" ]; then
    warn "Source missing, skipping: $src"
    return
  fi

  # Already linked to exact source
  if [ "$MODE" = "symlink" ] && [ -L "$dst" ]; then
    local cur
    cur="$(readlink "$dst")"
    if [ "$cur" = "$src" ]; then
      ok "Already linked: $dst"
      return
    fi
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    backup_target "$dst"
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    ok "[dry-run] Would $MODE $src -> $dst"
    return
  fi

  mkdir -p "$(dirname "$dst")"
  if [ "$MODE" = "copy" ]; then
    cp -R "$src" "$dst"
    ok "Copied: $dst"
  else
    ln -s "$src" "$dst"
    ok "Linked: $dst -> $src"
  fi
}

setup_gitconfig_local() {
  local local_git="$HOME/.gitconfig.local"
  if [ -e "$local_git" ]; then
    ok "Keeping existing $local_git"
    return
  fi

  local helper=""
  case "$OS" in
    macos)   helper="osxkeychain" ;;
    gitbash) helper="manager" ;;
    *)       helper="" ;;
  esac

  if [ "$DRY_RUN" -eq 1 ]; then
    ok "[dry-run] Would create starter $local_git"
    return
  fi

  {
    echo "# Machine-local Git settings (never committed)"
    echo "# [user]"
    echo "# 	email = you@example.com"
    if [ -n "$helper" ]; then
      echo "[credential]"
      echo "	helper = $helper"
    else
      echo "# [credential]"
      echo "# 	helper = cache"
    fi
  } > "$local_git"
  ok "Created starter $local_git"
}

main() {
  info "Detected OS: $OS (mode: $MODE)"
  bootstrap_repo

  if [ "$WITH_TOOLS" -eq 1 ]; then
    info "Installing main tooling (tools.sh)"
    if [ "$DRY_RUN" -eq 1 ]; then
      TOOLS_ARGS+=("--dry-run")
    fi
    if [ -f "$DOTFILES_DIR/tools.sh" ]; then
      bash "$DOTFILES_DIR/tools.sh" ${TOOLS_ARGS[@]+"${TOOLS_ARGS[@]}"}
    else
      curl -fsSL "https://raw.githubusercontent.com/Penqguin/dotfiles/${DOTFILES_BRANCH}/tools.sh" | bash -s -- ${TOOLS_ARGS[@]+"${TOOLS_ARGS[@]}"}
    fi
  fi

  if should_install nvim; then
    info "Installing Neovim config"
    install_item "$DOTFILES_DIR/config/nvim" "$HOME/.config/nvim"
  fi

  if should_install tmux; then
    info "Installing tmux config"
    install_item "$DOTFILES_DIR/config/tmux/tmux.conf" "$HOME/.config/tmux/tmux.conf"
  fi

  if should_install ghostty; then
    info "Installing Ghostty config & themes"
    install_item "$DOTFILES_DIR/config/ghostty/config" "$HOME/.config/ghostty/config"
    install_item "$DOTFILES_DIR/config/ghostty/themes/penguin" "$HOME/.config/ghostty/themes/penguin"
    install_item "$DOTFILES_DIR/config/ghostty/themes/ysap" "$HOME/.config/ghostty/themes/ysap"
  fi

  if should_install zsh; then
    info "Installing shell configs (.zshrc, .zprofile, .zshenv, .profile)"
    install_item "$DOTFILES_DIR/shell/.zshrc" "$HOME/.zshrc"
    install_item "$DOTFILES_DIR/shell/.zprofile" "$HOME/.zprofile"
    install_item "$DOTFILES_DIR/shell/.zshenv" "$HOME/.zshenv"
    install_item "$DOTFILES_DIR/shell/.profile" "$HOME/.profile"
  fi

  if should_install git; then
    info "Installing Git config"
    install_item "$DOTFILES_DIR/git/.gitconfig" "$HOME/.gitconfig"
    setup_gitconfig_local
  fi

  if should_install fastfetch; then
    info "Installing Fastfetch config"
    install_item "$DOTFILES_DIR/config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
  fi

  if should_install btop; then
    info "Installing btop config"
    install_item "$DOTFILES_DIR/config/btop/btop.conf" "$HOME/.config/btop/btop.conf"
  fi

  if should_install opencode; then
    info "Installing OpenCode config"
    install_item "$DOTFILES_DIR/config/opencode/opencode.jsonc" "$HOME/.config/opencode/opencode.jsonc"
  fi

  if should_install vscode; then
    info "Installing VS Code settings"
    if [ "$OS" = "macos" ]; then
      install_item "$DOTFILES_DIR/config/vscode/settings.json" "$HOME/Library/Application Support/Code/User/settings.json"
    elif [ "$OS" = "linux" ] || [ "$OS" = "wsl" ]; then
      install_item "$DOTFILES_DIR/config/vscode/settings.json" "$HOME/.config/Code/User/settings.json"
    else
      warn "Skipping VS Code on $OS (use install.ps1 on native Windows)"
    fi
  fi

  if [ "$OS" = "macos" ]; then
    if should_install pengwm; then
      info "Installing PengWM config (macOS)"
      install_item "$DOTFILES_DIR/config/pengwm/config.toml" "$HOME/.config/pengwm/config.toml"
    fi

    if should_install macmon; then
      info "Installing macmon config (macOS)"
      install_item "$DOTFILES_DIR/config/macmon.json" "$HOME/.config/macmon.json"
    fi
  fi

  echo ""
  info "Done!"
  if [ "$BACKUP_CREATED" -eq 1 ]; then
    warn "Previous configs were backed up to: $BACKUP_ROOT"
  fi
  echo "  • Put private tokens & machine-only env vars in: ~/.zshrc.local"
  echo "  • Set your Git email in:                         ~/.gitconfig.local"
  echo "  • Start tmux to auto-install TPM plugins, and open nvim to sync LazyVim."
}

main
