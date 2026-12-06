# Cross-platform PowerShell profile (Windows)
# Put private tokens, API keys, and machine-specific overrides in ~/.profile.local.ps1

$env:EDITOR = "nvim"
$env:VISUAL = "nvim"

# Prepend common user tool bins if installed
$extraPaths = @(
    (Join-Path $HOME ".local\bin"),
    (Join-Path $HOME ".cargo\bin"),
    (Join-Path $HOME ".bun\bin"),
    (Join-Path $HOME ".opencode\bin")
)

foreach ($p in $extraPaths) {
    if ((Test-Path $p) -and (($env:PATH -split ';') -notcontains $p)) {
        $env:PATH = "$p;$env:PATH"
    }
}

# Alias neofetch -> fastfetch when available
if (Get-Command fastfetch -ErrorAction SilentlyContinue) {
    Set-Alias -Name neofetch -Value fastfetch -Scope Global
}

# Machine-local secrets and overrides (never committed)
$localProfile = Join-Path $HOME ".profile.local.ps1"
if (Test-Path $localProfile) {
    . $localProfile
}
