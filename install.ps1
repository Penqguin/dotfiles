# Cross-platform dotfiles installer for Windows (PowerShell 5.1 & PowerShell 7+)
#
# Quick install (PowerShell):
#   irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
#
# Or with curl.exe:
#   curl.exe -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex
#
# Optional env vars when piping to iex:
#   $env:DOTFILES_WITH_TOOLS = "1"   # Also run tools.ps1 (git, nvim, rg, fd, fzf, lazygit, gitui, gh, fastfetch, btop)
#   $env:DOTFILES_WITH_GUI   = "1"   # With tools: also install Warp Terminal, VS Code, Nerd Font
#   $env:DOTFILES_WITH_DEV   = "1"   # With tools: also install uv, bun, rustup, go, cmake, ninja, node
#   $env:DOTFILES_TOOLS_ALL  = "1"   # Install configs + all tooling
#   $env:DOTFILES_ONLY       = "nvim,git,powershell"
#   $env:DOTFILES_SKIP       = "vscode"
#   $env:DOTFILES_DRY_RUN    = "1"
#   $env:DOTFILES_SYMLINK    = "1"
#   $env:DOTFILES_DIR        = "$HOME\.dotfiles"

param(
    [string]$DotfilesDir = $(if ($env:DOTFILES_DIR) { $env:DOTFILES_DIR } else { Join-Path $HOME ".dotfiles" }),
    [string]$Branch = $(if ($env:DOTFILES_BRANCH) { $env:DOTFILES_BRANCH } else { "main" }),
    [string]$Only = $(if ($env:DOTFILES_ONLY) { $env:DOTFILES_ONLY } else { "" }),
    [string]$Skip = $(if ($env:DOTFILES_SKIP) { $env:DOTFILES_SKIP } else { "" }),
    [switch]$WithTools = ($env:DOTFILES_WITH_TOOLS -eq "1" -or $env:DOTFILES_WITH_GUI -eq "1" -or $env:DOTFILES_WITH_DEV -eq "1" -or $env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$WithGui = ($env:DOTFILES_WITH_GUI -eq "1" -or $env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$WithDev = ($env:DOTFILES_WITH_DEV -eq "1" -or $env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$All = ($env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$Symlink = ($env:DOTFILES_SYMLINK -eq "1"),
    [switch]$DryRun = ($env:DOTFILES_DRY_RUN -eq "1")
)

$ErrorActionPreference = "Stop"

$RepoUrl = if ($env:DOTFILES_REPO) { $env:DOTFILES_REPO } else { "https://github.com/Penqguin/dotfiles.git" }
$ZipUrl = "https://github.com/Penqguin/dotfiles/archive/refs/heads/$Branch.zip"
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$BackupRoot = Join-Path $HOME ".dotfiles-backup\$Timestamp"
$script:BackupCreated = $false

function Write-Info([string]$Msg) { Write-Host "==> $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg)   { Write-Host "  [ok] $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "  [!] $Msg" -ForegroundColor Yellow }

$OnlySet = @()
if ($Only) { $OnlySet = $Only.Split(",") | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ } }
$SkipSet = @()
if ($Skip) { $SkipSet = $Skip.Split(",") | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ } }

function Should-Install([string]$Module) {
    $m = $Module.ToLower()
    if ($OnlySet.Count -gt 0 -and ($OnlySet -notcontains $m)) { return $false }
    if ($SkipSet.Count -gt 0 -and ($SkipSet -contains $m))    { return $false }
    return $true
}

# Use local checkout if executed directly from the repo
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot "config")) -and (Test-Path (Join-Path $PSScriptRoot "shell"))) {
    if ($DotfilesDir -eq (Join-Path $HOME ".dotfiles")) {
        $DotfilesDir = $PSScriptRoot
    }
}

function Ensure-Repo {
    if ((Test-Path (Join-Path $DotfilesDir "config")) -and (Test-Path (Join-Path $DotfilesDir "shell"))) {
        if ((Test-Path (Join-Path $DotfilesDir ".git")) -and (Get-Command git -ErrorAction SilentlyContinue)) {
            if ($DotfilesDir -ne $PSScriptRoot) {
                Write-Info "Updating existing dotfiles in $DotfilesDir"
                if (-not $DryRun) {
                    try { git -C $DotfilesDir pull --ff-only } catch { Write-Warn "git pull skipped (local changes or offline)" }
                }
            } else {
                Write-Info "Using local dotfiles checkout at $DotfilesDir"
            }
        } else {
            Write-Info "Using existing dotfiles directory at $DotfilesDir"
        }
        return
    }

    Write-Info "Fetching dotfiles into $DotfilesDir"
    if ($DryRun) {
        Write-Ok "[dry-run] Would fetch $RepoUrl ($Branch) -> $DotfilesDir"
        return
    }

    if (Get-Command git -ErrorAction SilentlyContinue) {
        git clone --depth 1 --branch $Branch $RepoUrl $DotfilesDir
    } else {
        $tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) "dotfiles-$Timestamp.zip"
        $tmpExtract = Join-Path ([System.IO.Path]::GetTempPath()) "dotfiles-extract-$Timestamp"
        try {
            Invoke-WebRequest -Uri $ZipUrl -OutFile $tmpZip -UseBasicParsing
            Expand-Archive -Path $tmpZip -DestinationPath $tmpExtract -Force
            $extracted = Get-ChildItem -Path $tmpExtract -Directory | Select-Object -First 1
            if (-not $extracted) { throw "Failed to extract dotfiles archive." }
            $parent = Split-Path -Parent $DotfilesDir
            if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            Move-Item -Path $extracted.FullName -Destination $DotfilesDir
        } finally {
            if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue }
            if (Test-Path $tmpExtract) { Remove-Item $tmpExtract -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}

function Backup-Target([string]$Dst) {
    $safeName = $Dst.Replace(":", "").TrimStart("\")
    $bpath = Join-Path $BackupRoot $safeName
    if ($DryRun) {
        Write-Warn "[dry-run] Would back up $Dst -> $bpath"
        return
    }
    $bparent = Split-Path -Parent $bpath
    if (-not (Test-Path $bparent)) { New-Item -ItemType Directory -Path $bparent -Force | Out-Null }
    Move-Item -Path $Dst -Destination $bpath -Force
    $script:BackupCreated = $true
    Write-Warn "Backed up $Dst -> $bpath"
}

function Install-Item([string]$Src, [string]$Dst) {
    if (-not (Test-Path $Src)) {
        Write-Warn "Source missing, skipping: $Src"
        return
    }

    if (Test-Path $Dst) {
        Backup-Target $Dst
    }

    if ($DryRun) {
        $verb = if ($Symlink) { "symlink" } else { "copy" }
        Write-Ok "[dry-run] Would $verb $Src -> $Dst"
        return
    }

    $parent = Split-Path -Parent $Dst
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    if ($Symlink) {
        try {
            New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -Force | Out-Null
            Write-Ok "Linked: $Dst -> $Src"
            return
        } catch {
            Write-Warn "Symlink requires Developer Mode or Admin; falling back to copy for $Dst"
        }
    }

    Copy-Item -Path $Src -Destination $Dst -Recurse -Force
    Write-Ok "Copied: $Dst"
}

function Setup-GitConfigLocal {
    $localGit = Join-Path $HOME ".gitconfig.local"
    if (Test-Path $localGit) {
        Write-Ok "Keeping existing $localGit"
        return
    }
    if ($DryRun) {
        Write-Ok "[dry-run] Would create starter $localGit"
        return
    }
    @(
        "# Machine-local Git settings (never committed)"
        "# [user]"
        "# `temail = you@example.com"
        "[credential]"
        "`thelper = manager"
    ) | Set-Content -Path $localGit -Encoding UTF8
    Write-Ok "Created starter $localGit"
}

Write-Info "Windows dotfiles installer"
Ensure-Repo

if ($WithTools -or $All) {
    Write-Info "Installing main tooling (tools.ps1)"
    $toolsScript = Join-Path $DotfilesDir "tools.ps1"
    if (Test-Path $toolsScript) {
        $toolParams = @{}
        if ($WithGui -or $All) { $toolParams["WithGui"] = $true }
        if ($WithDev -or $All) { $toolParams["WithDev"] = $true }
        if ($DryRun) { $toolParams["DryRun"] = $true }
        & $toolsScript @toolParams
    } else {
        irm "https://raw.githubusercontent.com/Penqguin/dotfiles/$Branch/tools.ps1" | iex
    }
}

if (Should-Install "nvim") {
    Write-Info "Installing Neovim config"
    Install-Item (Join-Path $DotfilesDir "config\nvim") (Join-Path $env:LOCALAPPDATA "nvim")
}

if (Should-Install "git") {
    Write-Info "Installing Git config"
    Install-Item (Join-Path $DotfilesDir "git\.gitconfig") (Join-Path $HOME ".gitconfig")
    Setup-GitConfigLocal
}

if (Should-Install "fastfetch") {
    Write-Info "Installing Fastfetch config"
    Install-Item (Join-Path $DotfilesDir "config\fastfetch\config.jsonc") (Join-Path $HOME ".config\fastfetch\config.jsonc")
}

if (Should-Install "opencode") {
    Write-Info "Installing OpenCode config"
    Install-Item (Join-Path $DotfilesDir "config\opencode\opencode.jsonc") (Join-Path $HOME ".config\opencode\opencode.jsonc")
}

if (Should-Install "powershell") {
    Write-Info "Installing PowerShell profile"
    Install-Item (Join-Path $DotfilesDir "shell\Microsoft.PowerShell_profile.ps1") $PROFILE
}

if (Should-Install "warp") {
    Write-Info "Installing Warp Penguin theme"
    Install-Item (Join-Path $DotfilesDir "config\warp\themes\penguin.yaml") (Join-Path $env:APPDATA "warp\Warp\data\themes\penguin.yaml")
}

if (Should-Install "vscode") {
    Write-Info "Installing VS Code settings"
    Install-Item (Join-Path $DotfilesDir "config\vscode\settings.json") (Join-Path $env:APPDATA "Code\User\settings.json")
}

Write-Host ""
Write-Info "Done!"
if ($script:BackupCreated) {
    Write-Warn "Previous configs were backed up to: $BackupRoot"
}
Write-Host "  * Put private tokens & machine-only env vars in: $HOME\.profile.local.ps1"
Write-Host "  * Set your Git email in:                         $HOME\.gitconfig.local"
Write-Host "  * Using WSL? Run inside WSL for tmux/zsh/Linux tools:"
Write-Host "      curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.sh | bash"
