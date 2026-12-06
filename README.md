# dotfiles

Cross-platform dotfiles for **macOS**, **Linux / WSL**, and **Windows** — built around the penguin stack (`Ghostty` + `tmux` + `Neovim` + `Zsh` / `PowerShell`).

## Quick Install

### macOS & Linux (and WSL / Git Bash)

```bash
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash
```

Pass flags with `bash -s --`:

```bash
# Preview without modifying anything
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --dry-run

# Install only specific modules
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --only nvim,tmux,ghostty

# Copy files instead of symlinking
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --copy
```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```

Or using `curl.exe`:

```powershell
curl.exe -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```

Optional environment variables before piping to `iex`:

```powershell
$env:DOTFILES_ONLY = "nvim,git,powershell"; irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```

> Using WSL on Windows? Run the PowerShell one-liner on Windows (for native `nvim`, `git`, PowerShell, VS Code) and the `curl ... install.sh | bash` one-liner inside WSL (for `tmux`, `zsh`, `btop`, `nvim`).

## What's Included

| Module | Repo Path | macOS | Linux / WSL | Windows |
| --- | --- | :---: | :---: | :---: |
| **Neovim** (LazyVim + penguin theme + tmux navigator + Racket BSL) | `config/nvim/` | `~/.config/nvim` | `~/.config/nvim` | `%LOCALAPPDATA%\nvim` |
| **tmux** (C-Space / C-a prefix, penguin status bar, TPM auto-install) | `config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | WSL |
| **Ghostty** (config + `penguin` & `ysap` themes) | `config/ghostty/` | `~/.config/ghostty/` | `~/.config/ghostty/` | — |
| **Shell (Zsh / POSIX)** | `shell/.zshrc`, `.zprofile`, `.zshenv`, `.profile` | `~/` | `~/` | WSL / Git Bash |
| **PowerShell** | `shell/Microsoft.PowerShell_profile.ps1` | — | — | `$PROFILE` |
| **Git** | `git/.gitconfig` | `~/.gitconfig` | `~/.gitconfig` | `%USERPROFILE%\.gitconfig` |
| **Fastfetch** | `config/fastfetch/config.jsonc` | `~/.config/fastfetch/` | `~/.config/fastfetch/` | `%USERPROFILE%\.config\fastfetch\` |
| **btop** | `config/btop/btop.conf` | `~/.config/btop/` | `~/.config/btop/` | WSL |
| **OpenCode** | `config/opencode/opencode.jsonc` | `~/.config/opencode/` | `~/.config/opencode/` | `%USERPROFILE%\.config\opencode\` |
| **VS Code** | `config/vscode/settings.json` | `~/Library/Application Support/Code/User/` | `~/.config/Code/User/` | `%APPDATA%\Code\User\` |
| **PengWM** | `config/pengwm/config.toml` | `~/.config/pengwm/` | — | — |
| **macmon** | `config/macmon.json` | `~/.config/macmon.json` | — | — |

Existing configs are automatically backed up to `~/.dotfiles-backup/<timestamp>/` before anything is replaced.

## Secrets & Machine-Local Overrides

No private keys, tokens, personal IDs, emails, or machine-specific paths are stored in this repository. Put private or machine-only config in untracked `*.local` files:

- `~/.zshrc.local` / `~/.zprofile.local` / `~/.zshenv.local` / `~/.profile.local` — API keys, tokens, `CS135_STUDENT_NAME`, `CS135_STUDENT_ID`, etc.
- `~/.profile.local.ps1` — PowerShell secrets & overrides on Windows.
- `~/.gitconfig.local` — Git email, signing keys, and OS-specific `credential.helper` (a starter file is created automatically on install).
