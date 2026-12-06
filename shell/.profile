# POSIX login profile (sh / bash / WSL)
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

if [ -d "$HOME/.local/bin" ]; then
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
  esac
fi

[ -f "$HOME/.profile.local" ] && . "$HOME/.profile.local"
