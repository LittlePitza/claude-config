# Watches one Claude Team session launched for a round and prints a line when it stalls, for the
# undercrew-eco skill. Meant to run under the Monitor tool: every output line is a notification.
#
# It finds the session transcript (a .jsonl under ~/.claude/projects) created after -Since whose first
# lines mention -PromptName, then checks it every -PollSeconds:
#   - prints "STALLED ..." once when the transcript has not changed for -IdleMinutes and the report does not exist;
#   - prints "RESUMED ..." if it moves again afterwards;
#   - prints "DONE ..." and exits when the report file appears;
#   - prints "GAVE UP ..." and exits after -MaxMinutes without the report.
# The Foreman's own transcript is never matched, because it was created before -Since.
#
# Usage:
#   & ~/repos/claude-config/scripts/watch-hand.ps1 -Report <report.md> -PromptName <prompt file name> [-IdleMinutes 5]
#
# Only Claude sessions leave a transcript there. For Codex, Antigravity or OpenCode, watch the report file
# and read the Terminal tab instead.
param(
    [Parameter(Mandatory)] [string] $Report,
    [Parameter(Mandatory)] [string] $PromptName,
    [datetime] $Since = (Get-Date).AddMinutes(-1),
    [int] $IdleMinutes = 5,
    [int] $PollSeconds = 30,
    [int] $MaxMinutes = 180,
    [string] $ProjectsDir = (Join-Path $HOME '.claude\projects')
)
$ErrorActionPreference = 'Continue'

function Find-Transcript {
    Get-ChildItem -LiteralPath $ProjectsDir -Recurse -Filter '*.jsonl' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.CreationTime -ge $Since } |
        Where-Object { (Get-Content -LiteralPath $_.FullName -TotalCount 20 -ErrorAction SilentlyContinue) -match [regex]::Escape($PromptName) } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
}

$deadline = (Get-Date).AddMinutes($MaxMinutes)
$transcript = $null
$stalled = $false

while ((Get-Date) -lt $deadline) {
    if (Test-Path -LiteralPath $Report) {
        Write-Output "DONE: report exists at $Report"
        return
    }
    if (-not $transcript) { $transcript = Find-Transcript }
    if ($transcript) {
        $transcript.Refresh()
        $idle = [int]((Get-Date) - $transcript.LastWriteTime).TotalMinutes
        if ($idle -ge $IdleMinutes -and -not $stalled) {
            $stalled = $true
            Write-Output "STALLED: no activity for $idle min and no report yet. Transcript: $($transcript.FullName). Read the Terminal tab: it is probably waiting for an answer."
        } elseif ($idle -lt $IdleMinutes -and $stalled) {
            $stalled = $false
            Write-Output "RESUMED: the session is moving again ($PromptName)."
        }
    }
    Start-Sleep -Seconds $PollSeconds
}
Write-Output "GAVE UP: no report after $MaxMinutes min ($Report)."
