# Links this repo into ~/.claude so Claude Code reads agents and skills straight from here.
# Any edit (yours or an agent's) lands in the repo; commit and push to share it.
# Uses directory junctions: no admin rights needed. Safe to run again.

$ErrorActionPreference = 'Stop'

$repo   = Split-Path $PSScriptRoot -Parent
$claude = Join-Path $HOME '.claude'
$backup = Join-Path $claude ("backups\claude-config-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))

function Link-Folder($target, $link) {
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -eq 'Junction' -and $item.Target -eq $target) {
        Write-Host "  ok        $link"
        return
    }
    if ($item) {
        New-Item -ItemType Directory -Force $backup | Out-Null
        if ($item.LinkType) { $item.Delete() } else { Move-Item -LiteralPath $link -Destination $backup }
        Write-Host "  backup    $link -> $backup"
    }
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    Write-Host "  linked    $link -> $target"
}

New-Item -ItemType Directory -Force (Join-Path $claude 'skills') | Out-Null

Write-Host "Agents:"
Link-Folder (Join-Path $repo 'agents') (Join-Path $claude 'agents')

Write-Host "Skills:"
Get-ChildItem -Directory (Join-Path $repo 'skills') | ForEach-Object {
    Link-Folder $_.FullName (Join-Path $claude "skills\$($_.Name)")
}

Write-Host "Git hooks:"
git -C $repo config core.hooksPath .githooks
Write-Host "  ok        commit messages are checked on every commit"

Write-Host ""
Write-Host "Done. Open a new session so the agents and skills are reloaded."
