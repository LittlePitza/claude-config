# Runs Codex headless on one folder, for the undercrew-eco skill.
#
# - Without -Write: read-only (reviews). With -Write: Codex may create and edit files inside -Dir.
# - Uses the Windows MXC sandbox (-c windows.sandbox="mxc"): no administrator setup and no CodexSandbox*
#   users. ~/.codex/config.toml should already say `[windows] sandbox = "mxc"`; it is repeated here in case
#   the desktop app puts it back to "elevated", which fails on machines where the sandbox users cannot
#   reach the profile folder (error 267).
#   Under MXC Codex reads and writes only inside -Dir. The .git folder and everything outside stay
#   blocked, so Codex cannot run git add or commit: the Foreman or Ledger commits.
# - Removes the Microsoft Store PowerShell from PATH (this process only): the sandbox cannot open it, so
#   Codex falls back to the Windows PowerShell 5.1.
# - Turns off the node_repl MCP and the browser / computer-use plugins of the desktop Codex: automating a
#   browser is forbidden in undercrew-eco.
#
# Usage:
#   & ~/repos/claude-config/scripts/launch-codex.ps1 -Dir <folder> -Prompt <prompt.md> -Out <report.md> [-Write] [-Model gpt-6.2-sol]
#
# Codex binary: -CodexPath, else $env:CODEX_BIN, else %LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe.
# -DryRun prints the command that would run and starts nothing, so it costs no quota.
param(
    [Parameter(Mandatory)] [string] $Dir,
    [Parameter(Mandatory)] [string] $Prompt,
    [Parameter(Mandatory)] [string] $Out,
    [switch] $Write,
    [string] $Model = 'gpt-6.2-sol',
    [string] $CodexPath,
    [switch] $DryRun
)
$ErrorActionPreference = 'Stop'

if (-not $CodexPath) { $CodexPath = $env:CODEX_BIN }
if (-not $CodexPath) { $CodexPath = Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin\codex.exe' }
if (-not (Test-Path -LiteralPath $CodexPath)) { throw "Codex binary not found: $CodexPath (use -CodexPath or set CODEX_BIN)" }
if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { throw "Working folder not found: $Dir" }
if (-not (Test-Path -LiteralPath $Prompt -PathType Leaf)) { throw "Prompt file not found: $Prompt" }

$env:PATH = (($env:PATH -split ';') | Where-Object { $_ -notmatch 'WindowsApps' }) -join ';'
$text = Get-Content -LiteralPath $Prompt -Raw -Encoding UTF8
$sandbox = if ($Write) { 'workspace-write' } else { 'read-only' }

$codexArgs = @(
    'exec', '-m', $Model, '-s', $sandbox,
    '-c', 'windows.sandbox="mxc"',
    '-c', 'mcp_servers.node_repl.enabled=false',
    '-c', 'plugins."browser@openai-bundled".enabled=false',
    '-c', 'plugins."computer-use@openai-bundled".enabled=false',
    '-c', 'plugins."unified-computer-use@openai-bundled".enabled=false',
    '-C', $Dir, '-o', $Out
)

if ($DryRun) {
    Write-Host "DRY RUN: $CodexPath $($codexArgs -join ' ') <prompt: $($text.Length) characters from $Prompt>"
    return
}

& $CodexPath @codexArgs $text
Write-Host "Codex finished ($sandbox); report at $Out"
