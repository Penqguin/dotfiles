# Cross-platform Zsh login profile (macOS / Linux / WSL)

# Homebrew (Apple Silicon, Intel macOS, or Linuxbrew)
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# macOS Python.org framework installs (only if present)
if [ "$(uname -s)" = "Darwin" ]; then
  for _pyver in 3.13 3.12; do
    if [ -d "/Library/Frameworks/Python.framework/Versions/${_pyver}/bin" ]; then
      export PATH="/Library/Frameworks/Python.framework/Versions/${_pyver}/bin:$PATH"
    fi
  done
  unset _pyver
fi

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# User local bin
if [ -d "$HOME/.local/bin" ]; then
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
  esac
fi

# Local login overrides (never committed)
[ -f "$HOME/.zprofile.local" ] && source "$HOME/.zprofile.local"
