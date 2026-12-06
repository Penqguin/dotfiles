# Cross-platform Zsh configuration (macOS / Linux / WSL)
# Machine-specific secrets and overrides belong in ~/.zshrc.local (gitignored / never committed).

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

plugins=(git)

if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# Preferred editor
export EDITOR='nvim'
export VISUAL='nvim'

# Aliases
if command -v fastfetch >/dev/null 2>&1; then
  alias neofetch='fastfetch'
fi

# Helper: prepend directory to PATH only if it exists and isn't already present
_path_prepend() {
  if [ -d "$1" ]; then
    case ":$PATH:" in
      *":$1:"*) ;;
      *) export PATH="$1:$PATH" ;;
    esac
  fi
}

# User local bin
_path_prepend "$HOME/.local/bin"

# Bun
export BUN_INSTALL="$HOME/.bun"
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"
_path_prepend "$BUN_INSTALL/bin"

# pnpm (macOS vs Linux default locations)
if [ "$(uname -s)" = "Darwin" ]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
fi
_path_prepend "$PNPM_HOME"

# Rust / Cargo
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

# OpenCode
_path_prepend "$HOME/.opencode/bin"

# Racket (macOS DrRacket .dmg doesn't add itself to PATH)
if [ "$(uname -s)" = "Darwin" ]; then
  for _racket_dir in /Applications/Racket*/bin(N); do
    _path_prepend "$_racket_dir"
  done
  unset _racket_dir
fi

# Give each new OMX conversation its own runtime root. Keep explicit roots and
# management commands unchanged; the subshell keeps this root out of the parent.
if command -v omx >/dev/null 2>&1; then
  omx() (
    if [[ -z "${OMX_ROOT//[[:space:]]/}" && -z "${OMX_STATE_ROOT//[[:space:]]/}" ]]; then
      case "${1-}" in
        --help|-h|--version|-v) ;;
        ""|launch|-*)
          local omx_instance
          mkdir -p "$HOME/.omx/instances" || return
          omx_instance=$(mktemp -d "$HOME/.omx/instances/launch.XXXXXXXXXX") || return
          export OMX_ROOT="$omx_instance"
          ;;
      esac
    fi
    command omx "$@"
  )
fi

unset -f _path_prepend

# Local machine overrides & secrets (API keys, private env vars, etc.)
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
