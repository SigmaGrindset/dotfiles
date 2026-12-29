#Requires -Version 7.0
# Symlinks the configs in this repo to the paths the apps expect (Windows).
# Safe to rerun. Creating symlinks without admin needs Developer Mode:
#   Settings > System > For developers > Developer Mode
#
# Usage: pwsh -ExecutionPolicy Bypass -File install.ps1

$ErrorActionPreference = 'Stop'

# Add new configs here. Source is relative to this repo.
$links = @(
    @{ Source = 'glazewm\windows.yaml'; Target = "$HOME\.glzr\glazewm\config.yaml" }
    @{ Source = 't3code\settings.json'; Target = "$HOME\.t3\userdata\settings.json" }
    @{ Source = 't3code\themes'; Target = "$HOME\.t3\userdata\themes" }  # whole folder: T3 rejects symlinked theme files
    # @{ Source = 'vscode\settings.json'; Target = "$env:APPDATA\Code\User\settings.json" }
)

foreach ($link in $links) {
    $source = Join-Path $PSScriptRoot $link.Source
    $target = $link.Target
    $backup = $null

    if (-not (Test-Path -LiteralPath $source)) {
        throw "Missing in repo: $source"
    }

    # Get-Item also finds broken symlinks, which Test-Path reports as missing.
    $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue

    if ($existing.LinkType -eq 'SymbolicLink' -and $existing.Target -eq $source) {
        Write-Host "ok      $target"
        continue
    }

    if ($existing) {
        # Never overwrite an earlier backup.
        $backup = "$target.bak"
        if (Get-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue) {
            $backup = "$target.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
        }
        Move-Item -LiteralPath $target -Destination $backup
        Write-Host "backup  $backup"
    }

    New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null

    try {
        New-Item -ItemType SymbolicLink -Path $target -Value $source | Out-Null
    }
    catch {
        # Put the original back, so the app is never left without a config.
        if ($backup) { Move-Item -LiteralPath $backup -Destination $target }
        throw "Could not link $target. Is Developer Mode on? $_"
    }

    Write-Host "linked  $target -> $source"
}
