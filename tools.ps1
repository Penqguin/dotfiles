# Cross-platform tooling installer for Windows (PowerShell 5.1 & PowerShell 7+)
#
# Quick install (core CLI stack: git, nvim, ripgrep, fd, fzf, lazygit, gitui, gh, fastfetch, btop):
#   irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.ps1 | iex
#
# Or with curl.exe:
#   curl.exe -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.ps1 | iex
#
# Optional env vars when piping to iex:
#   $env:DOTFILES_WITH_GUI   = "1"   # Also install Warp Terminal, VS Code, JetBrainsMono Nerd Font
#   $env:DOTFILES_WITH_DEV   = "1"   # Also install uv, bun, rustup, go, cmake, ninja, node
#   $env:DOTFILES_TOOLS_ALL  = "1"   # Install core + gui + dev
#   $env:DOTFILES_TOOLS_ONLY = "nvim,ripgrep,fd"
#   $env:DOTFILES_TOOLS_SKIP = "btop"
#   $env:DOTFILES_DRY_RUN    = "1"

param(
    [switch]$WithGui = ($env:DOTFILES_WITH_GUI -eq "1" -or $env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$WithDev = ($env:DOTFILES_WITH_DEV -eq "1" -or $env:DOTFILES_TOOLS_ALL -eq "1"),
    [switch]$All = ($env:DOTFILES_TOOLS_ALL -eq "1"),
    [string]$Only = $(if ($env:DOTFILES_TOOLS_ONLY) { $env:DOTFILES_TOOLS_ONLY } else { "" }),
    [string]$Skip = $(if ($env:DOTFILES_TOOLS_SKIP) { $env:DOTFILES_TOOLS_SKIP } else { "" }),
    [switch]$DryRun = ($env:DOTFILES_DRY_RUN -eq "1")
)

$ErrorActionPreference = "Stop"

if ($All) {
    $WithGui = $true
    $WithDev = $true
}

function Write-Info([string]$Msg) { Write-Host "==> $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg)   { Write-Host "  [ok] $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "  [!] $Msg" -ForegroundColor Yellow }

$OnlySet = @()
if ($Only) { $OnlySet = $Only.Split(",") | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ } }
$SkipSet = @()
if ($Skip) { $SkipSet = $Skip.Split(",") | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ } }

function Should-Install([string]$Tool, [string]$Group = "core") {
    $t = $Tool.ToLower()
    if ($OnlySet.Count -gt 0) {
        if ($OnlySet -notcontains $t) { return $false }
    } else {
        if ($Group -eq "gui" -and -not $WithGui) { return $false }
        if ($Group -eq "dev" -and -not $WithDev) { return $false }
    }
    if ($SkipSet.Count -gt 0 -and ($SkipSet -contains $t)) { return $false }
    return $true
}

$HasWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
$HasScoop  = [bool](Get-Command scoop -ErrorAction SilentlyContinue)

if (-not $HasWinget -and -not $HasScoop) {
    Write-Warn "Neither winget nor scoop was found. Install App Installer (winget) from Microsoft Store or Scoop (https://scoop.sh) first."
    exit 1
}

function Install-Pkg {
    param(
        [string]$Name,
        [string]$CmdCheck,
        [string]$WingetId,
        [string]$ScoopPkg
    )

    if ($CmdCheck -and (Get-Command $CmdCheck -ErrorAction SilentlyContinue)) {
        Write-Ok "$Name already installed"
        return
    }

    if ($HasWinget -and $WingetId) {
        if ($DryRun) {
            Write-Host "  [dry-run] winget install --id $WingetId -e --accept-source-agreements --accept-package-agreements" -ForegroundColor DarkCyan
            return
        }
        Write-Info "Installing $Name ($WingetId)"
        try {
            winget install --id $WingetId -e --accept-source-agreements --accept-package-agreements --silent
            Write-Ok "Installed $Name"
            return
        } catch {
            Write-Warn "winget failed for $Name; trying fallback if available"
        }
    }

    if ($HasScoop -and $ScoopPkg) {
        if ($DryRun) {
            Write-Host "  [dry-run] scoop install $ScoopPkg" -ForegroundColor DarkCyan
            return
        }
        Write-Info "Installing $Name (scoop: $ScoopPkg)"
        scoop install $ScoopPkg
        Write-Ok "Installed $Name"
        return
    }

    Write-Warn "Could not install $Name automatically"
}

function Install-JetBrainsNerdFont {
    $fontDir = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Fonts"
    if ((Test-Path $fontDir) -and (Get-ChildItem -Path $fontDir -Filter "JetBrainsMonoNerdFont*.ttf" -ErrorAction SilentlyContinue)) {
        Write-Ok "JetBrainsMono Nerd Font already installed"
        return
    }
    if ($DryRun) {
        Write-Host "  [dry-run] Download JetBrainsMono.zip from Nerd Fonts -> $fontDir and register in HKCU Fonts" -ForegroundColor DarkCyan
        return
    }
    Write-Info "Installing JetBrainsMono Nerd Font (user-scope, no Admin required)"
    $tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) "JetBrainsMono-NF.zip"
    $tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) "JetBrainsMono-NF"
    try {
        Invoke-WebRequest -Uri "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip" -OutFile $tmpZip -UseBasicParsing
        Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force
        if (-not (Test-Path $fontDir)) { New-Item -ItemType Directory -Path $fontDir -Force | Out-Null }
        $regPath = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
        Get-ChildItem -Path $tmpDir -Filter "*.ttf" | ForEach-Object {
            $dst = Join-Path $fontDir $_.Name
            Copy-Item -Path $_.FullName -Destination $dst -Force
            New-ItemProperty -Path $regPath -Name "$($_.BaseName) (TrueType)" -Value $dst -PropertyType String -Force | Out-Null
        }
        Write-Ok "Installed JetBrainsMono Nerd Font"
    } finally {
        if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue }
        if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

Write-Info "Windows tooling installer (winget=$HasWinget, scoop=$HasScoop)"

# --- Core CLI stack ---
if (Should-Install "git" "core")       { Install-Pkg -Name "Git"        -CmdCheck "git"       -WingetId "Git.Git"                  -ScoopPkg "git" }
if (Should-Install "nvim" "core")      { Install-Pkg -Name "Neovim"     -CmdCheck "nvim"      -WingetId "Neovim.Neovim"            -ScoopPkg "neovim" }
if (Should-Install "ripgrep" "core")   { Install-Pkg -Name "ripgrep"    -CmdCheck "rg"        -WingetId "BurntSushi.ripgrep.MSVC"  -ScoopPkg "ripgrep" }
if (Should-Install "fd" "core")        { Install-Pkg -Name "fd"         -CmdCheck "fd"        -WingetId "sharkdp.fd"               -ScoopPkg "fd" }
if (Should-Install "fzf" "core")       { Install-Pkg -Name "fzf"        -CmdCheck "fzf"       -WingetId "junegunn.fzf"             -ScoopPkg "fzf" }
if (Should-Install "lazygit" "core")   { Install-Pkg -Name "lazygit"    -CmdCheck "lazygit"   -WingetId "JesseDuffield.lazygit"    -ScoopPkg "lazygit" }
if (Should-Install "gitui" "core")     { Install-Pkg -Name "gitui"      -CmdCheck "gitui"     -WingetId "extrawurst.gitui"         -ScoopPkg "gitui" }
if (Should-Install "gh" "core")        { Install-Pkg -Name "GitHub CLI" -CmdCheck "gh"        -WingetId "GitHub.cli"               -ScoopPkg "gh" }
if (Should-Install "fastfetch" "core") { Install-Pkg -Name "Fastfetch"  -CmdCheck "fastfetch" -WingetId "Fastfetch-cli.Fastfetch"  -ScoopPkg "fastfetch" }
if (Should-Install "btop" "core")      { Install-Pkg -Name "btop4win"   -CmdCheck "btop4win"  -WingetId "aristocratos.btop4win"    -ScoopPkg "btop" }

# --- GUI & Fonts (-WithGui / -All) ---
if (Should-Install "fonts" "gui")      { Install-JetBrainsNerdFont }
if (Should-Install "warp" "gui") {
    $warpExe = Join-Path $env:LOCALAPPDATA "Programs\Warp\warp.exe"
    if ((Get-Command warp -ErrorAction SilentlyContinue) -or (Test-Path $warpExe)) {
        Write-Ok "Warp Terminal already installed"
    } else {
        Install-Pkg -Name "Warp Terminal" -CmdCheck "warp" -WingetId "Warp.Warp" -ScoopPkg ""
    }
}
if (Should-Install "vscode" "gui")     { Install-Pkg -Name "VS Code"          -CmdCheck "code" -WingetId "Microsoft.VisualStudioCode" -ScoopPkg "vscode" }

# --- Dev toolchains (-WithDev / -All) ---
if (Should-Install "uv" "dev")         { Install-Pkg -Name "uv"     -CmdCheck "uv"     -WingetId "astral-sh.uv"         -ScoopPkg "uv" }
if (Should-Install "bun" "dev")        { Install-Pkg -Name "Bun"    -CmdCheck "bun"    -WingetId "Oven-sh.Bun"          -ScoopPkg "bun" }
if (Should-Install "rust" "dev")       { Install-Pkg -Name "Rustup" -CmdCheck "rustup" -WingetId "Rustlang.Rustup"      -ScoopPkg "rustup" }
if (Should-Install "go" "dev")         { Install-Pkg -Name "Go"     -CmdCheck "go"     -WingetId "GoLang.Go"            -ScoopPkg "go" }
if (Should-Install "cmake" "dev")      { Install-Pkg -Name "CMake"  -CmdCheck "cmake"  -WingetId "Kitware.CMake"        -ScoopPkg "cmake" }
if (Should-Install "ninja" "dev")      { Install-Pkg -Name "Ninja"  -CmdCheck "ninja"  -WingetId "Ninja-build.Ninja"    -ScoopPkg "ninja" }
if (Should-Install "node" "dev")       { Install-Pkg -Name "Node"   -CmdCheck "node"   -WingetId "OpenJS.NodeJS.LTS"    -ScoopPkg "nodejs-lts" }

Write-Host ""
Write-Info "Tooling install complete! Restart your terminal so PATH updates take effect."
Write-Host "  * Need tmux + zsh on Windows? Run inside WSL:"
Write-Host "      curl -fsSL https://raw.githubusercontent.com/Penqguin/dotfiles/main/tools.sh | bash"
Write-Host "  * Install dotfiles configs:"
Write-Host "      irm https://raw.githubusercontent.com/Penqguin/dotfiles/main/install.ps1 | iex"
