#!/usr/bin/env bash
# Cross-platform tooling installer for macOS, Linux, and WSL.
#
# Quick install (core CLI stack: nvim, tmux, ripgrep, fd, fzf, lazygit, gitui, gh, btop, fastfetch, zsh/OMZ, TPM):
#   curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash
#
# Options (via `bash -s -- <flags>` when piping):
#   --with-gui         Also install GUI/WM tools & fonts (Ghostty, Nerd Fonts, macOS: PengWM + macmon)
#   --with-dev         Also install dev toolchains (uv, bun, rustup, go, cmake, ninja, luarocks)
#   --all              Install core + gui + dev
#   --only a,b,c       Install only selected tools (e.g. --only nvim,tmux,ripgrep,fd)
#   --skip a,b,c       Skip selected tools (e.g. --skip omz,fonts)
#   --dry-run          Print what would be installed without making changes
#   -h, --help         Show this help message

set -euo pipefail

WITH_GUI="${DOTFILES_WITH_GUI:-0}"
WITH_DEV="${DOTFILES_WITH_DEV:-0}"
ONLY_LIST="${DOTFILES_TOOLS_ONLY:-}"
SKIP_LIST="${DOTFILES_TOOLS_SKIP:-}"
DRY_RUN="${DOTFILES_DRY_RUN:-0}"

usage() {
  cat <<'EOF'
Usage: tools.sh [OPTIONS]

Install main CLI & dev tooling across macOS, Linux, and WSL.

Options:
  --with-gui         Also install GUI/WM tools & Nerd Fonts (Ghostty; macOS: PengWM, macmon)
  --with-dev         Also install dev toolchains (uv, bun, rustup, go, cmake, ninja, luarocks)
  --all              Install core + gui + dev
  --only a,b,c       Install only selected comma-separated tools
  --skip a,b,c       Skip selected comma-separated tools
  --dry-run          Preview commands without installing anything
  -h, --help         Show this help message

Tool names:
  Core:  git, nvim, tmux, tpm, ripgrep, fd, fzf, lazygit, gitui, gh, btop, fastfetch, zsh, omz, clipboard
  GUI:   fonts, ghostty, pengwm (macOS), macmon (macOS)
  Dev:   uv, bun, rust, go, cmake, ninja, luarocks
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --with-gui) WITH_GUI=1 ;;
    --with-dev) WITH_DEV=1 ;;
    --all) WITH_GUI=1; WITH_DEV=1 ;;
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

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }

run_cmd() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m %s\n' "$*"
    return 0
  fi
  "$@"
}

# Use sudo only when not already root
SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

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
    *) echo "unknown" ;;
  esac
}

detect_pkg_mgr() {
  if [ "$OS" = "macos" ]; then
    echo "brew"
  elif command -v brew >/dev/null 2>&1; then
    echo "brew"
  elif command -v apt-get >/dev/null 2>&1; then
    echo "apt"
  elif command -v dnf >/dev/null 2>&1; then
    echo "dnf"
  elif command -v pacman >/dev/null 2>&1; then
    echo "pacman"
  elif command -v zypper >/dev/null 2>&1; then
    echo "zypper"
  elif command -v apk >/dev/null 2>&1; then
    echo "apk"
  else
    echo "none"
  fi
}

OS="$(detect_os)"
PKG_MGR="$(detect_pkg_mgr)"
ARCH="$(uname -m)"

csv_contains() {
  local csv=",$1,"
  local item=",$2,"
  case "$csv" in
    *"$item"*) return 0 ;;
    *) return 1 ;;
  esac
}

should_install() {
  local tool="$1"
  local group="${2:-core}"

  if [ -n "$ONLY_LIST" ]; then
    csv_contains "$ONLY_LIST" "$tool" || return 1
  else
    case "$group" in
      core) ;;
      gui) [ "$WITH_GUI" -eq 1 ] || return 1 ;;
      dev) [ "$WITH_DEV" -eq 1 ] || return 1 ;;
    esac
  fi

  if [ -n "$SKIP_LIST" ] && csv_contains "$SKIP_LIST" "$tool"; then
    return 1
  fi
  return 0
}

ensure_brew() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
    return 0
  fi
  if [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
    return 0
  fi
  info "Homebrew not found — installing Homebrew"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"\n'
    return 0
  fi
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
}

APT_UPDATED=0
apt_update_once() {
  if [ "$APT_UPDATED" -eq 0 ]; then
    run_cmd $SUDO apt-get update -qq
    APT_UPDATED=1
  fi
}

pkg_install() {
  local pkg="$1"
  case "$PKG_MGR" in
    brew)
      if brew list --formula "$pkg" >/dev/null 2>&1; then
        ok "$pkg already installed (brew)"
      else
        run_cmd brew install "$pkg"
      fi
      ;;
    apt)
      apt_update_once
      if apt-cache show "$pkg" >/dev/null 2>&1; then
        run_cmd $SUDO apt-get install -y "$pkg"
      else
        return 1
      fi
      ;;
    dnf)
      run_cmd $SUDO dnf install -y "$pkg"
      ;;
    pacman)
      run_cmd $SUDO pacman -S --needed --noconfirm "$pkg"
      ;;
    zypper)
      run_cmd $SUDO zypper --non-interactive install "$pkg"
      ;;
    apk)
      run_cmd $SUDO apk add --no-cache "$pkg"
      ;;
    *)
      warn "No supported package manager found for $pkg"
      return 1
      ;;
  esac
}

brew_cask_install() {
  local cask="$1"
  if brew list --cask "$cask" >/dev/null 2>&1; then
    ok "$cask already installed (brew cask)"
  else
    run_cmd brew install --cask "$cask"
  fi
}

# Install latest stable Neovim tarball on Debian/Ubuntu (apt often ships Neovim < 0.10 which breaks LazyVim)
install_nvim_linux_release() {
  local nvim_arch=""
  case "$ARCH" in
    x86_64|amd64) nvim_arch="x86_64" ;;
    aarch64|arm64) nvim_arch="arm64" ;;
    *)
      warn "Unsupported arch $ARCH for Neovim binary tarball; falling back to package manager"
      pkg_install neovim || true
      return
      ;;
  esac
  local url="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${nvim_arch}.tar.gz"
  info "Installing latest Neovim binary into ~/.local (LazyVim requires Neovim >= 0.10)"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m curl -fsSL %s | tar -xz -> ~/.local/nvim && symlink ~/.local/bin/nvim\n' "$url"
    return
  fi
  mkdir -p "$HOME/.local/bin"
  local tmp_dir
  tmp_dir="$(mktemp -d)"
  curl -fsSL "$url" | tar -xz -C "$tmp_dir"
  rm -rf "$HOME/.local/nvim"
  mv "$tmp_dir/nvim-linux-${nvim_arch}" "$HOME/.local/nvim"
  ln -sf "$HOME/.local/nvim/bin/nvim" "$HOME/.local/bin/nvim"
  rm -rf "$tmp_dir"
  ok "Installed Neovim -> ~/.local/bin/nvim"
}

install_nvim() {
  if command -v nvim >/dev/null 2>&1; then
    local ver
    ver="$(nvim --version | head -n 1)"
    # On apt systems, upgrade if distro nvim is older than 0.10
    if [ "$PKG_MGR" = "apt" ] && echo "$ver" | grep -qE 'v0\.[0-9]\.'; then
      warn "Found older Neovim ($ver); installing latest release to ~/.local"
      install_nvim_linux_release
    else
      ok "nvim already installed ($ver)"
    fi
    return
  fi

  if [ "$PKG_MGR" = "apt" ]; then
    install_nvim_linux_release
  else
    pkg_install neovim || warn "Failed to install neovim"
  fi
}

install_fd() {
  if command -v fd >/dev/null 2>&1; then
    ok "fd already installed"
    return
  fi
  case "$PKG_MGR" in
    apt|dnf)
      pkg_install fd-find || warn "Failed to install fd-find"
      if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
        run_cmd mkdir -p "$HOME/.local/bin"
        run_cmd ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
        ok "Linked ~/.local/bin/fd -> fdfind"
      fi
      ;;
    *)
      pkg_install fd || warn "Failed to install fd"
      ;;
  esac
}

install_gh() {
  if command -v gh >/dev/null 2>&1; then
    ok "gh already installed"
    return
  fi
  case "$PKG_MGR" in
    pacman) pkg_install github-cli || warn "Failed to install github-cli" ;;
    *) pkg_install gh || warn "gh not in default repos — see https://cli.github.com" ;;
  esac
}

install_lazygit() {
  if command -v lazygit >/dev/null 2>&1; then
    ok "lazygit already installed"
    return
  fi
  if pkg_install lazygit; then
    return
  fi
  # Fallback for Debian/Ubuntu/Fedora: official GitHub release binary
  if [ "$OS" = "linux" ] || [ "$OS" = "wsl" ]; then
    local lg_arch=""
    case "$ARCH" in
      x86_64|amd64) lg_arch="x86_64" ;;
      aarch64|arm64) lg_arch="arm64" ;;
    esac
    if [ -n "$lg_arch" ]; then
      info "Installing lazygit from GitHub releases into ~/.local/bin"
      if [ "$DRY_RUN" -eq 1 ]; then
        printf '\033[1;36m  [dry-run]\033[0m download lazygit Linux_%s tarball -> ~/.local/bin/lazygit\n' "$lg_arch"
        return
      fi
      local ver
      ver="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*' 2>/dev/null || true)"
      if [ -n "$ver" ]; then
        local tmp_dir
        tmp_dir="$(mktemp -d)"
        curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${ver}/lazygit_${ver}_Linux_${lg_arch}.tar.gz" | tar -xz -C "$tmp_dir" lazygit
        mkdir -p "$HOME/.local/bin"
        install -m 755 "$tmp_dir/lazygit" "$HOME/.local/bin/lazygit"
        rm -rf "$tmp_dir"
        ok "Installed lazygit v${ver} -> ~/.local/bin/lazygit"
        return
      fi
    fi
  fi
  warn "Could not auto-install lazygit — see https://github.com/jesseduffield/lazygit"
}

install_tpm() {
  if [ -d "$HOME/.tmux/plugins/tpm" ]; then
    ok "TPM already installed (~/.tmux/plugins/tpm)"
    return
  fi
  info "Installing tmux plugin manager (TPM)"
  run_cmd mkdir -p "$HOME/.tmux/plugins"
  run_cmd git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  if [ -x "$HOME/.tmux/plugins/tpm/bin/install_plugins" ] && [ -f "$HOME/.config/tmux/tmux.conf" ]; then
    run_cmd "$HOME/.tmux/plugins/tpm/bin/install_plugins" || true
  fi
}

install_omz() {
  if [ -d "$HOME/.oh-my-zsh" ]; then
    ok "Oh My Zsh already installed (~/.oh-my-zsh)"
    return
  fi
  info "Installing Oh My Zsh (unattended, keeping existing ~/.zshrc)"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"\n'
    return
  fi
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  ok "Installed Oh My Zsh"
}

install_clipboard() {
  if [ "$OS" = "macos" ]; then
    ok "pbcopy/pbpaste built into macOS"
    return
  fi
  if [ "$OS" = "wsl" ]; then
    ok "WSL uses clip.exe / OSC52"
    return
  fi
  pkg_install xclip || true
  pkg_install wl-clipboard || true
}

install_fonts() {
  if [ "$OS" = "macos" ]; then
    brew_cask_install font-jetbrains-mono-nerd-font
    brew_cask_install font-sauce-code-pro-nerd-font
    return
  fi
  if [ "$PKG_MGR" = "pacman" ]; then
    pkg_install ttf-jetbrains-mono-nerd || true
    return
  fi
  local font_dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  if [ -d "$font_dir" ] && [ -n "$(ls -A "$font_dir" 2>/dev/null)" ]; then
    ok "JetBrainsMono Nerd Font already installed ($font_dir)"
    return
  fi
  info "Installing JetBrainsMono Nerd Font into $font_dir"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m download JetBrainsMono.tar.xz -> %s && fc-cache -f\n' "$font_dir"
    return
  fi
  mkdir -p "$font_dir"
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$font_dir"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$HOME/.local/share/fonts" || true
  fi
  ok "Installed JetBrainsMono Nerd Font"
}

install_uv() {
  if command -v uv >/dev/null 2>&1; then
    ok "uv already installed"
    return
  fi
  if [ "$PKG_MGR" = "brew" ]; then
    pkg_install uv
  else
    info "Installing uv"
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '\033[1;36m  [dry-run]\033[0m curl -LsSf https://astral.sh/uv/install.sh | sh\n'
      return
    fi
    curl -LsSf https://astral.sh/uv/install.sh | sh
  fi
}

install_bun() {
  if command -v bun >/dev/null 2>&1; then
    ok "bun already installed"
    return
  fi
  info "Installing bun"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m curl -fsSL https://bun.sh/install | bash\n'
    return
  fi
  curl -fsSL https://bun.sh/install | bash
}

install_rust() {
  if command -v rustup >/dev/null 2>&1; then
    ok "rustup already installed"
    return
  fi
  info "Installing Rust via rustup"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '\033[1;36m  [dry-run]\033[0m curl --proto "=https" --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y\n'
    return
  fi
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
}

main() {
  info "Detected OS: $OS ($ARCH), package manager: $PKG_MGR"

  if [ "$OS" = "macos" ]; then
    ensure_brew
  fi

  # Ensure basic build/archive helpers needed by Neovim (treesitter / Mason) on Linux
  if [ "$OS" = "linux" ] || [ "$OS" = "wsl" ]; then
    case "$PKG_MGR" in
      apt) pkg_install curl || true; pkg_install unzip || true; pkg_install build-essential || true ;;
      dnf) pkg_install curl || true; pkg_install unzip || true; pkg_install gcc || true ;;
      pacman) pkg_install curl || true; pkg_install unzip || true; pkg_install base-devel || true ;;
    esac
  fi

  # --- Core CLI stack ---
  if should_install git core; then
    info "Installing git"
    command -v git >/dev/null 2>&1 && ok "git already installed" || pkg_install git
  fi

  if should_install nvim core; then
    info "Installing Neovim"
    install_nvim
  fi

  if should_install tmux core; then
    info "Installing tmux"
    command -v tmux >/dev/null 2>&1 && ok "tmux already installed" || pkg_install tmux
  fi

  if should_install tpm core; then
    install_tpm
  fi

  if should_install ripgrep core; then
    info "Installing ripgrep"
    command -v rg >/dev/null 2>&1 && ok "ripgrep already installed" || pkg_install ripgrep
  fi

  if should_install fd core; then
    info "Installing fd"
    install_fd
  fi

  if should_install fzf core; then
    info "Installing fzf"
    command -v fzf >/dev/null 2>&1 && ok "fzf already installed" || pkg_install fzf
  fi

  if should_install lazygit core; then
    info "Installing lazygit"
    install_lazygit
  fi

  if should_install gitui core; then
    info "Installing gitui"
    command -v gitui >/dev/null 2>&1 && ok "gitui already installed" || pkg_install gitui || warn "gitui not in default repos — install via cargo install gitui"
  fi

  if should_install gh core; then
    info "Installing GitHub CLI (gh)"
    install_gh
  fi

  if should_install btop core; then
    info "Installing btop"
    command -v btop >/dev/null 2>&1 && ok "btop already installed" || pkg_install btop || warn "Failed to install btop"
  fi

  if should_install fastfetch core; then
    info "Installing fastfetch"
    command -v fastfetch >/dev/null 2>&1 && ok "fastfetch already installed" || pkg_install fastfetch || warn "fastfetch not in default repos — see https://github.com/fastfetch-cli/fastfetch"
  fi

  if should_install zsh core; then
    info "Installing zsh"
    command -v zsh >/dev/null 2>&1 && ok "zsh already installed" || pkg_install zsh || warn "Failed to install zsh"
  fi

  if should_install omz core; then
    install_omz
  fi

  if should_install clipboard core; then
    install_clipboard
  fi

  # --- GUI / Terminal / macOS WM stack (--with-gui / --all) ---
  if should_install fonts gui; then
    info "Installing Nerd Fonts"
    install_fonts
  fi

  if should_install ghostty gui; then
    info "Installing Ghostty"
    if command -v ghostty >/dev/null 2>&1 || [ -d "/Applications/Ghostty.app" ] || [ -d "$HOME/Applications/Ghostty.app" ]; then
      ok "Ghostty already installed"
    elif [ "$OS" = "macos" ]; then
      brew_cask_install ghostty
    elif [ "$PKG_MGR" = "pacman" ]; then
      pkg_install ghostty || warn "Install Ghostty from https://ghostty.org/docs/install/binary"
    else
      warn "Ghostty on Linux: install via your distro package or https://ghostty.org/docs/install/binary"
    fi
  fi

  if [ "$OS" = "macos" ] && should_install pengwm gui; then
    info "Installing PengWM (macOS)"
    run_cmd brew tap penqguin/tap
    pkg_install penqguin/tap/pengwm
  fi

  if [ "$OS" = "macos" ] && should_install macmon gui; then
    info "Installing macmon (macOS)"
    pkg_install macmon
  fi

  # --- Dev toolchains (--with-dev / --all) ---
  if should_install uv dev; then
    install_uv
  fi

  if should_install bun dev; then
    install_bun
  fi

  if should_install rust dev; then
    install_rust
  fi

  if should_install go dev; then
    info "Installing Go"
    if command -v go >/dev/null 2>&1; then
      ok "go already installed"
    else
      case "$PKG_MGR" in
        apt) pkg_install golang-go || warn "Failed to install go" ;;
        dnf) pkg_install golang || warn "Failed to install go" ;;
        *) pkg_install go || warn "Failed to install go" ;;
      esac
    fi
  fi

  if should_install cmake dev; then
    info "Installing cmake"
    command -v cmake >/dev/null 2>&1 && ok "cmake already installed" || pkg_install cmake || warn "Failed to install cmake"
  fi

  if should_install ninja dev; then
    info "Installing ninja"
    if command -v ninja >/dev/null 2>&1; then
      ok "ninja already installed"
    else
      case "$PKG_MGR" in
        apt|dnf) pkg_install ninja-build || warn "Failed to install ninja" ;;
        *) pkg_install ninja || warn "Failed to install ninja" ;;
      esac
    fi
  fi

  if should_install luarocks dev; then
    info "Installing luarocks"
    command -v luarocks >/dev/null 2>&1 && ok "luarocks already installed" || pkg_install luarocks || warn "Failed to install luarocks"
  fi

  echo ""
  info "Tooling install complete!"
  echo "  • Run dotfiles installer next if you haven't already:"
  echo "      curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash"
  echo "  • Tip: re-run with --with-gui (Ghostty/Nerd Fonts/PengWM), --with-dev (uv/bun/rust/go), or --all."
}

main
