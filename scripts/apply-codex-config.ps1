# Puts the Codex settings that eco mode needs into ~/.codex/config.toml, and nothing else.
#
# What it writes (each key only when it differs, so running it twice changes nothing the second time):
#   [windows]                                          sandbox = "mxc"      (elevated fails with 267, unelevated with 5)
#   [plugins."browser@openai-bundled"]                 enabled = false      (no browser automation)
#   [plugins."computer-use@openai-bundled"]            enabled = false
#   [plugins."unified-computer-use@openai-bundled"]    enabled = false
#   [mcp_servers.node_repl]                            enabled = false      (only when the app already defined it)
#   [projects.'<path>']  trust_level = "trusted"       (only with -TrustPath: lets Codex run in a folder that is not a Git repository)
#
# Every other line of the file is kept as it is, including the tables the Codex app generates. Before the
# first change it saves the file next to itself as config.toml.backup-<timestamp>. It never opens auth.json
# or any other file in the Codex folder.
#
# Usage:
#   & ~/repos/claude-config/scripts/apply-codex-config.ps1 [-DryRun] [-TrustPath <folder>] [-ConfigPath <file>]
#
#   -DryRun       shows what would change and writes nothing.
#   -TrustPath    adds the folder as trusted (repeat the call for more folders).
#   -ConfigPath   another file instead of ~/.codex/config.toml (or $env:CODEX_HOME\config.toml).
param(
    [switch] $DryRun,
    [string[]] $TrustPath,
    [string] $ConfigPath
)
$ErrorActionPreference = 'Stop'

if (-not $ConfigPath) {
    $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
    $ConfigPath = Join-Path $codexHome 'config.toml'
}

$existed = Test-Path -LiteralPath $ConfigPath
$original = if ($existed) { [System.IO.File]::ReadAllText($ConfigPath) } else { '' }
$newline = if ($original -match "`r`n") { "`r`n" } else { "`n" }
$lines = New-Object System.Collections.ArrayList
if ($original) { foreach ($line in ($original -replace "`r?`n$", '') -split "`r?`n") { [void]$lines.Add($line) } }
$changes = New-Object System.Collections.ArrayList

# Sets `key = value` inside the table whose header is exactly `[table]`; creates the table at the end when missing.
function Set-TomlKey([string] $table, [string] $key, [string] $value) {
    $header = "[$table]"
    $start = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq $header) { $start = $i; break } }
    if ($start -lt 0) {
        if ($lines.Count -gt 0 -and $lines[$lines.Count - 1].Trim() -ne '') { [void]$lines.Add('') }
        [void]$lines.Add($header)
        [void]$lines.Add("$key = $value")
        [void]$changes.Add("add $header $key = $value")
        return
    }
    $end = $lines.Count
    for ($i = $start + 1; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -match '^\[') { $end = $i; break } }
    for ($i = $start + 1; $i -lt $end; $i++) {
        if ($lines[$i] -match ('^\s*' + [regex]::Escape($key) + '\s*=\s*(.*?)\s*(#.*)?$')) {
            if ($Matches[1] -eq $value) { return }
            $lines[$i] = "$key = $value"
            [void]$changes.Add("set $header $key = $value (was $($Matches[1]))")
            return
        }
    }
    $lines.Insert($start + 1, "$key = $value")
    [void]$changes.Add("set $header $key = $value")
}

function Test-Table([string] $table) {
    foreach ($line in $lines) { if ($line.Trim() -eq "[$table]") { return $true } }
    return $false
}

Set-TomlKey 'windows' 'sandbox' '"mxc"'
foreach ($name in @('browser', 'computer-use', 'unified-computer-use')) {
    Set-TomlKey "plugins.`"$name@openai-bundled`"" 'enabled' 'false'
}
if (Test-Table 'mcp_servers.node_repl') { Set-TomlKey 'mcp_servers.node_repl' 'enabled' 'false' }
foreach ($path in $TrustPath) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw "Folder not found: $path" }
    $full = (Resolve-Path -LiteralPath $path).ProviderPath.ToLowerInvariant()
    Set-TomlKey "projects.'$full'" 'trust_level' '"trusted"'
}

if ($changes.Count -eq 0) { Write-Host "No changes: $ConfigPath already has the eco mode settings."; return }
$changes | ForEach-Object { Write-Host "  $_" }
if ($DryRun) { Write-Host "Dry run: $($changes.Count) change(s) not written."; return }

if ($existed) {
    $backup = "$ConfigPath.backup-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -LiteralPath $ConfigPath -Destination $backup
    Write-Host "Backup: $backup"
} else {
    New-Item -ItemType Directory -Force (Split-Path $ConfigPath -Parent) | Out-Null
}
[System.IO.File]::WriteAllText($ConfigPath, (($lines -join $newline) + $newline), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Written: $ConfigPath ($($changes.Count) change(s)). Check with scripts\check-environment.ps1."
