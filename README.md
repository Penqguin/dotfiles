# dotfiles

Cross-platform dotfiles and tooling bootstrap for **macOS**, **Linux / WSL**, and **Windows** — built around the penguin stack (`Ghostty` + `tmux` + `Neovim` + `Zsh` / `PowerShell`).

## Quick Install

### Full Setup (Main Tooling + Dotfiles in One Shot)

**macOS & Linux / WSL:**
```bash
# Core CLI tooling (nvim, tmux, ripgrep, fd, fzf, lazygit, gitui, gh, btop, fastfetch, zsh, OMZ, TPM) + dotfiles
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --with-tools

# Everything (core + Ghostty, Nerd Fonts, macOS PengWM/macmon + uv, bun, rust, go, cmake, ninja) + dotfiles
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --all
```

**Windows (PowerShell):**
```powershell
# Core CLI tooling + dotfiles
$env:DOTFILES_WITH_TOOLS = "1"; irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex

# Everything (core + Warp, VS Code, Nerd Font + uv, bun, rust, go, cmake, ninja, node) + dotfiles
$env:DOTFILES_TOOLS_ALL = "1"; irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```

---

### Install Dotfiles Only

**macOS & Linux (and WSL / Git Bash):**
```bash
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash
```

Flags via `bash -s --`:
```bash
# Preview without modifying anything
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --dry-run

# Install only specific modules
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --only nvim,tmux,ghostty

# Copy files instead of symlinking
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash -s -- --copy
```

**Windows (PowerShell):**
```powershell
irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```
Or with `curl.exe`:
```powershell
curl.exe -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
```

---

### Install Main Tooling Only (`tools.sh` / `tools.ps1`)

**macOS & Linux / WSL** (supports `brew`, `apt`, `dnf`, `pacman`, `zypper`, `apk`; installs latest Neovim release tarball on `apt` so LazyVim always works):
```bash
# Core CLI stack
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash

# Core + GUI/WM & Nerd Fonts (Ghostty, JetBrainsMono Nerd Font; macOS: PengWM & macmon)
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash -s -- --with-gui

# Core + Dev toolchains (uv, bun, rustup, go, cmake, ninja, luarocks)
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash -s -- --with-dev

# Pick specific tools or preview
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash -s -- --only nvim,tmux,ripgrep,fd
curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash -s -- --all --dry-run
```

**Windows (PowerShell)** (uses `winget` with `scoop` fallback):
```powershell
# Core CLI stack (git, nvim, ripgrep, fd, fzf, lazygit, gitui, gh, fastfetch, btop4win)
irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.ps1 | iex

# Core + GUI/Fonts + Dev toolchains
$env:DOTFILES_TOOLS_ALL = "1"; irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.ps1 | iex
```

> Using WSL on Windows? Run the PowerShell one-liner on Windows (for native `nvim`, `git`, PowerShell, VS Code) and the `curl ... | bash` one-liner inside WSL (for `tmux`, `zsh`, `btop`, `nvim`).

## Tooling Groups

| Group | Flag | Tools |
| --- | --- | --- |
| **Core** | *(default)* | `git`, `nvim`, `tmux` + `tpm` (Unix), `ripgrep`, `fd`, `fzf`, `lazygit`, `gitui`, `gh`, `btop`, `fastfetch`, `zsh` + `oh-my-zsh` (Unix), `xclip`/`wl-clipboard` (Linux) |
| **GUI / Fonts** | `--with-gui` / `-WithGui` | `JetBrainsMono Nerd Font`, `Ghostty` (macOS/Linux), `PengWM` & `macmon` (macOS), `Warp` & `VS Code` (Windows) |
| **Dev** | `--with-dev` / `-WithDev` | `uv`, `bun`, `rustup`, `go`, `cmake`, `ninja`, `luarocks` (Unix), `node` (Windows) |

## Included Dotfiles

| Module | Repo Path | macOS | Linux / WSL | Windows |
| --- | --- | :---: | :---: | :---: |
| **Neovim** (LazyVim + penguin theme + tmux navigator + Racket BSL) | `config/nvim/` | `~/.config/nvim` | `~/.config/nvim` | `%LOCALAPPDATA%\nvim` |
| **tmux** (C-Space / C-a prefix, penguin status bar, TPM auto-install) | `config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | WSL |
| **Ghostty** (config + `penguin` & `ysap` themes) | `config/ghostty/` | `~/.config/ghostty/` | `~/.config/ghostty/` | — |
| **Warp** (`penguin` theme) | `config/warp/themes/penguin.yaml` | — | — | `%APPDATA%\warp\Warp\data\themes\` |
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
