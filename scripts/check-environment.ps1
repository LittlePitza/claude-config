# Read-only health check of the eco mode working environment. Installs and changes nothing.
#
# It looks at every tool the environment needs (base tools, claude-config links, Claude Code, Codex,
# Antigravity, OpenCode, WebKit) and prints one row per check:
#   [ok]  works          [!!] works with a caveat or cannot be confirmed from here          [XX] missing or wrong
# followed by the suggested fix under every row that is not ok. The guide that explains each fix is
# docs/INSTALL-ENVIRONMENT.md.
#
# Secrets: it never opens auth.json, .env files or tokens. Sign-in is detected through each tool's own
# status command (yes or no); no account name, e-mail or organisation is printed.
#
# Usage:
#   & ~/repos/claude-config/scripts/check-environment.ps1 [-Smoke] [-Ascii]
#
#   -Smoke   also runs the two free smoke tests: Codex sandbox echo (no model call) and one OpenCode
#            call to a free model. Nothing that spends paid quota.
#   -Ascii   prints OK / WARN / FAIL instead of check marks, for consoles that cannot show them.
#
# Exit code: 1 when any row failed, else 0. Works on Windows PowerShell 5.1 and PowerShell 7.
# Overrides: -CodexPath or $env:CODEX_BIN, -WebkitLauncher or $env:WEBKIT_LAUNCHER, $env:CODEX_HOME.
param(
    [switch] $Smoke,
    [switch] $Ascii,
    [string] $CodexPath,
    [string] $WebkitLauncher,
    [int] $TimeoutSeconds = 40
)
$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$repo = Split-Path $PSScriptRoot -Parent
$rows = New-Object System.Collections.ArrayList

# ---- helpers ---------------------------------------------------------------------------------------

function Add-Row($area, $check, $state, $detail, $fix) {
    [void]$rows.Add([pscustomobject]@{ Area = $area; Check = $check; State = $state; Detail = $detail; Fix = $fix })
}

# Runs a program with a time limit and returns its exit code and combined output. A shim such as
# opencode.cmd goes through cmd.exe. Only the process started here is stopped on a timeout.
function Invoke-Tool([string] $file, [string] $arguments, [hashtable] $environment) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $file
    $psi.Arguments = $arguments
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    if ($environment) { foreach ($key in $environment.Keys) { $psi.EnvironmentVariables[$key] = $environment[$key] } }
    try {
        $process = [System.Diagnostics.Process]::Start($psi)
    } catch {
        return [pscustomobject]@{ ExitCode = -1; Output = "could not start: $($_.Exception.Message)"; TimedOut = $false }
    }
    $out = $process.StandardOutput.ReadToEndAsync()
    $err = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        & taskkill.exe /T /F /PID $process.Id 2>&1 | Out-Null
        return [pscustomobject]@{ ExitCode = -2; Output = "timed out after $TimeoutSeconds s"; TimedOut = $true }
    }
    $process.WaitForExit()
    [pscustomobject]@{ ExitCode = $process.ExitCode; Output = (($out.Result + "`n" + $err.Result) -replace "\x1b\[[0-9;]*m", '').Trim(); TimedOut = $false }
}

function Invoke-Shim([string] $commandLine) { Invoke-Tool 'cmd.exe' "/d /c $commandLine" }

function Get-Version([string] $text) {
    if ($text -match '(\d+\.\d+\.\d+)') { return $Matches[1] }
    return $null
}

function Test-OnPath([string] $name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# Value of `key = value` inside one TOML table, with quotes removed; $null when the table or key is absent.
function Get-TomlValue([string[]] $lines, [string] $table, [string] $key) {
    $inside = $false
    foreach ($line in $lines) {
        $text = $line.Trim()
        if ($text -match '^\[') { $inside = ($text -eq "[$table]"); continue }
        if ($inside -and $text -match ('^' + [regex]::Escape($key) + '\s*=\s*(.+?)\s*(#.*)?$')) {
            return $Matches[1].Trim('"', "'")
        }
    }
    return $null
}

function Test-TomlTable([string[]] $lines, [string] $table) {
    foreach ($line in $lines) { if ($line.Trim() -eq "[$table]") { return $true } }
    return $false
}

# ---- base tools ------------------------------------------------------------------------------------

$area = 'Base'
foreach ($tool in @(
        @{ Name = 'git'; Fix = 'Install Git for Windows (it also provides the Bash used by some scripts).' },
        @{ Name = 'gh'; Fix = 'Install the GitHub CLI.' },
        @{ Name = 'volta'; Fix = 'Install Volta, then: volta install node@24 pnpm@10' },
        @{ Name = 'node'; Fix = 'volta install node@24' },
        @{ Name = 'pnpm'; Fix = 'volta install pnpm@10' })) {
    if (Test-OnPath $tool.Name) {
        $result = Invoke-Shim "$($tool.Name) --version"
        Add-Row $area $tool.Name 'ok' (($result.Output -split "`n")[0]) $null
    } else {
        Add-Row $area $tool.Name 'fail' 'not on the PATH' $tool.Fix
    }
}

$gh = Invoke-Shim 'gh auth status'
if ($gh.ExitCode -eq 0) { Add-Row $area 'gh signed in' 'ok' 'yes' $null }
else { Add-Row $area 'gh signed in' 'fail' 'no' 'gh auth login (use the personal account that owns claude-config)' }

$ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
if (Test-Path -LiteralPath $ps51) { Add-Row $area 'Windows PowerShell 5.1' 'ok' $ps51 $null }
else { Add-Row $area 'Windows PowerShell 5.1' 'fail' 'not found' 'It ships with Windows; Codex falls back to it, so it must exist.' }

$policy = (Get-ExecutionPolicy).ToString()
if ($policy -in @('Restricted', 'AllSigned')) {
    Add-Row $area 'Execution policy' 'warn' $policy 'Set-ExecutionPolicy -Scope CurrentUser RemoteSigned, or run scripts with -ExecutionPolicy Bypass.'
} else { Add-Row $area 'Execution policy' 'ok' $policy $null }

# ---- claude-config ---------------------------------------------------------------------------------

$area = 'claude-config'
function Test-Junction([string] $link, [string] $target) {
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    return ($item -and $item.LinkType -and (@($item.Target) -contains $target))
}
$claudeHome = Join-Path $HOME '.claude'
# Run from a Git worktree, the links still point at the main checkout: accept either root.
$roots = @($repo)
$mainRoot = (& git -C $repo worktree list --porcelain 2>$null | Select-Object -First 1) -replace '^worktree ', ''
if ($mainRoot) { $roots += ($mainRoot -replace '/', '\') }
function Test-LinkedToRepo([string] $link, [string] $relative) {
    foreach ($root in $roots) { if (Test-Junction $link (Join-Path $root $relative)) { return $true } }
    return $false
}
if (Test-LinkedToRepo (Join-Path $claudeHome 'agents') 'agents') {
    Add-Row $area 'agents link' 'ok' '~/.claude/agents -> repo' $null
} else {
    Add-Row $area 'agents link' 'fail' '~/.claude/agents is not linked to this repository' 'powershell -ExecutionPolicy Bypass -File scripts\install.ps1'
}
$missing = @()
foreach ($dir in Get-ChildItem -LiteralPath (Join-Path $repo 'skills') -Directory) {
    if (-not (Test-LinkedToRepo (Join-Path $claudeHome "skills\$($dir.Name)") "skills\$($dir.Name)")) { $missing += $dir.Name }
}
if ($missing.Count -eq 0) { Add-Row $area 'skills links' 'ok' 'every skill is linked' $null }
else { Add-Row $area 'skills links' 'fail' ('not linked: ' + ($missing -join ', ')) 'Run scripts\install.ps1 again; it links what is missing.' }
$hooks = (& git -C $repo config core.hooksPath 2>$null)
if ($hooks -match '(^|[\\/])\.githooks$') { Add-Row $area 'commit hook' 'ok' 'core.hooksPath points to .githooks' $null }
else { Add-Row $area 'commit hook' 'warn' 'commit-message hook not enabled' 'Run scripts\install.ps1, or: git config core.hooksPath .githooks' }

# ---- Claude Code -----------------------------------------------------------------------------------

$area = 'Claude Code'
if (Test-OnPath 'claude') {
    $version = Get-Version (Invoke-Shim 'claude --version').Output
    Add-Row $area 'claude CLI' 'ok' $version $null
    $status = Invoke-Shim 'claude auth status'
    $login = $null
    try { $login = $status.Output | ConvertFrom-Json } catch { }
    if ($login -and $login.loggedIn) {
        Add-Row $area 'CLI signed in' 'ok' "yes (plan: $($login.subscriptionType))" $null
        if ($login.subscriptionType -ne 'team') {
            Add-Row $area 'CLI is the Team hand' 'warn' "plan is '$($login.subscriptionType)', not 'team'" 'Eco mode expects the CLI on the company Team account: claude auth logout, then claude auth login.'
        }
    } else {
        Add-Row $area 'CLI signed in' 'fail' 'no' 'claude auth login (company Team account)'
    }
} else {
    Add-Row $area 'claude CLI' 'fail' 'not on the PATH' 'Install Claude Code (see the guide, section 4); the native install goes to ~/.local/bin.'
}
try {
    $desktop = Get-AppxPackage -Name 'Claude' -ErrorAction Stop | Select-Object -First 1
    if ($desktop) { Add-Row $area 'Claude Desktop' 'ok' "$($desktop.Version) (sign-in cannot be read from here: personal Pro account)" $null }
    else { Add-Row $area 'Claude Desktop' 'fail' 'not installed' 'Install Claude Desktop and sign in with the personal Pro account: it is the Foreman.' }
} catch { Add-Row $area 'Claude Desktop' 'warn' 'could not query installed apps' 'Check by hand that Claude Desktop is installed and signed in (Pro).' }
$settingsFile = Join-Path $claudeHome 'settings.json'
if (Test-Path -LiteralPath $settingsFile) {
    $denies = @()
    try { $denies = @((Get-Content -LiteralPath $settingsFile -Raw | ConvertFrom-Json).permissions.deny) } catch { }
    if ($denies -contains 'Read(./.env)') { Add-Row $area 'deny reading .env' 'ok' 'rule present' $null }
    else { Add-Row $area 'deny reading .env' 'warn' 'no Read(./.env) deny rule' 'Add the permissions.deny rules from the guide, section 4.' }
} else {
    Add-Row $area 'deny reading .env' 'warn' 'no settings.json yet' 'Create it with the permissions.deny rules from the guide, section 4.'
}

# ---- Codex -----------------------------------------------------------------------------------------

$area = 'Codex'
if (-not $CodexPath) { $CodexPath = $env:CODEX_BIN }
if (-not $CodexPath) { $CodexPath = Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin\codex.exe' }
$codexReady = Test-Path -LiteralPath $CodexPath
if ($codexReady) {
    Add-Row $area 'codex binary' 'ok' ((Invoke-Tool $CodexPath '--version').Output) $null
    $login = Invoke-Tool $CodexPath 'login status'
    if ($login.Output -match 'Logged in') { Add-Row $area 'signed in' 'ok' 'yes' $null }
    else { Add-Row $area 'signed in' 'fail' 'no' "& '$CodexPath' login   (ChatGPT account)" }
} else {
    Add-Row $area 'codex binary' 'fail' "not found at $CodexPath" 'Install Codex (guide, section 5) or pass -CodexPath / set CODEX_BIN.'
}
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$configFile = Join-Path $codexHome 'config.toml'
if (Test-Path -LiteralPath $configFile) {
    $toml = [System.IO.File]::ReadAllText($configFile) -split "`r?`n"
    $sandbox = Get-TomlValue $toml 'windows' 'sandbox'
    if ($sandbox -eq 'mxc') { Add-Row $area 'sandbox = mxc' 'ok' 'config.toml [windows] sandbox = "mxc"' $null }
    else {
        $shown = if ($sandbox) { $sandbox } else { 'not set' }
        Add-Row $area 'sandbox = mxc' 'fail' "[windows] sandbox is $shown (elevated fails with 267, unelevated with 5)" 'powershell -ExecutionPolicy Bypass -File scripts\apply-codex-config.ps1'
    }
    foreach ($name in @('browser', 'computer-use', 'unified-computer-use')) {
        $table = "plugins.`"$name@openai-bundled`""
        $enabled = Get-TomlValue $toml $table 'enabled'
        if ($enabled -eq 'false') { Add-Row $area "plugin $name off" 'ok' 'enabled = false' $null }
        elseif ($enabled -eq 'true') { Add-Row $area "plugin $name off" 'fail' 'enabled = true: Codex could drive a browser' 'powershell -ExecutionPolicy Bypass -File scripts\apply-codex-config.ps1' }
        else { Add-Row $area "plugin $name off" 'warn' 'not set (the launcher turns it off per run, the desktop app may not)' 'powershell -ExecutionPolicy Bypass -File scripts\apply-codex-config.ps1' }
    }
    if (Test-TomlTable $toml 'mcp_servers.node_repl') {
        $enabled = Get-TomlValue $toml 'mcp_servers.node_repl' 'enabled'
        if ($enabled -eq 'false') { Add-Row $area 'MCP node_repl off' 'ok' 'enabled = false' $null }
        else { Add-Row $area 'MCP node_repl off' 'fail' 'node_repl is enabled (browser bridge)' 'powershell -ExecutionPolicy Bypass -File scripts\apply-codex-config.ps1' }
    } else { Add-Row $area 'MCP node_repl off' 'ok' 'not defined' $null }
} else {
    Add-Row $area 'config.toml' 'fail' "not found: $configFile" 'Start Codex once so it creates the file, then run scripts\apply-codex-config.ps1.'
}
$storeShell = ($env:PATH -split ';') | Where-Object { $_ -match 'WindowsApps' }
if ($storeShell) { Add-Row $area 'Store PowerShell on PATH' 'ok' 'present; scripts\launch-codex.ps1 removes it for its own process' $null }
else { Add-Row $area 'Store PowerShell on PATH' 'ok' 'absent' $null }
if ($Smoke -and $codexReady) {
    $cleanPath = (($env:PATH -split ';') | Where-Object { $_ -notmatch 'WindowsApps' }) -join ';'
    $test = Invoke-Tool $CodexPath ('-c windows.sandbox=\"mxc\" sandbox --permission-profile :workspace -C "' + $repo + '" -- cmd.exe /d /c echo sandbox-ok') @{ PATH = $cleanPath }
    if ($test.Output -match 'sandbox-ok') { Add-Row $area 'sandbox smoke (no model)' 'ok' 'sandbox-ok' $null }
    else { Add-Row $area 'sandbox smoke (no model)' 'fail' (($test.Output -split "`n")[0]) 'See the Codex troubleshooting table in the guide.' }
}

# ---- Antigravity -----------------------------------------------------------------------------------

$area = 'Antigravity'
if (Test-OnPath 'agy') {
    Add-Row $area 'agy binary' 'ok' (Get-Version (Invoke-Shim 'agy --version').Output) $null
    $models = Invoke-Shim 'agy models'
    $wanted = @('gemini-4-hydrogen-medium', 'gemini-4-neon-medium', 'gemini-4-carbon-medium')
    $absent = @($wanted | Where-Object { $models.Output -notmatch [regex]::Escape($_) })
    if ($models.TimedOut -or $models.ExitCode -ne 0 -or $models.Output -notmatch 'gemini') {
        Add-Row $area 'signed in (agy models)' 'fail' 'could not list models' 'Run agy once and sign in with the Google account of the Pro plan.'
    } elseif ($absent.Count -gt 0) {
        Add-Row $area 'models Hydrogen/Neon/Carbon' 'warn' ('not listed: ' + ($absent -join ', ')) 'Run agy models and update the ids in the undercrew-eco skill.'
        Add-Row $area 'signed in (agy models)' 'ok' 'yes' $null
    } else {
        Add-Row $area 'signed in (agy models)' 'ok' 'yes' $null
        Add-Row $area 'models Hydrogen/Neon/Carbon' 'ok' 'listed' $null
    }
} else {
    Add-Row $area 'agy binary' 'fail' 'not on the PATH' 'Install Antigravity and add %LOCALAPPDATA%\agy\bin to the PATH (guide, section 6).'
}

# ---- OpenCode --------------------------------------------------------------------------------------

$area = 'OpenCode'
if (Test-OnPath 'opencode') {
    $version = Get-Version (Invoke-Shim 'opencode --version').Output
    if ($version -and [int]($version.Split('.')[0]) -ge 2) { Add-Row $area 'opencode 2.x' 'ok' $version $null }
    else { Add-Row $area 'opencode 2.x' 'fail' "version $version (1.x fails with 'Database is not empty and has no session table')" 'Guide, section 7: move the opencode-ai package aside and copy the opencode2 shims over opencode.' }
    $old = Join-Path $env:APPDATA 'npm\node_modules\opencode-ai'
    if (Test-Path -LiteralPath $old) { Add-Row $area 'old opencode-ai package' 'fail' "still installed at $old" 'Move it out of the way (guide, section 7).' }
    else { Add-Row $area 'old opencode-ai package' 'ok' 'absent' $null }
    $auth = Invoke-Shim 'opencode auth list'
    if ($auth.Output -match 'No authenticated') {
        # The first call after boot can answer this while the background service starts: ask once more.
        Start-Sleep -Seconds 4
        $auth = Invoke-Shim 'opencode auth list'
    }
    if ($auth.Output -match 'No authenticated') {
        Add-Row $area 'sign-in' 'warn' 'auth list shows none; paid opencode-go models still answered on the reference machine' 'Run -Smoke for a free call; for the paid plan: opencode auth login, or the paid smoke test in the guide.'
    } else { Add-Row $area 'sign-in' 'ok' 'an integration is signed in' $null }
    if ($Smoke) {
        $test = Invoke-Shim 'opencode run -m opencode-go/hy4-flash-free "Reply with exactly: OK"'
        if ($test.Output -match '(?m)^OK\s*$') { Add-Row $area 'free model smoke' 'ok' 'answered OK' $null }
        else { Add-Row $area 'free model smoke' 'fail' (($test.Output -split "`n" | Select-Object -Last 1)) 'Check the version and the opencode-go provider (guide, section 7).' }
    }
} else {
    Add-Row $area 'opencode' 'fail' 'not on the PATH' 'Install OpenCode 2.x (guide, section 7); it lives in %APPDATA%\npm.'
}

# ---- WebKit ----------------------------------------------------------------------------------------

$area = 'WebKit'
if (-not $WebkitLauncher) { $WebkitLauncher = $env:WEBKIT_LAUNCHER }
if (-not $WebkitLauncher) { $WebkitLauncher = Join-Path $HOME 'Documents\GitHub\md\6-laboratorio\capturas-webkit\webkit.cjs' }
if (Test-Path -LiteralPath $WebkitLauncher) {
    Add-Row $area 'launcher' 'ok' $WebkitLauncher $null
    if ((Get-Content -LiteralPath $WebkitLauncher -Raw) -match 'chromium\s*:\s*\{\s*launch') { Add-Row $area 'chromium guard' 'ok' 'chromium.launch throws on purpose' $null }
    else { Add-Row $area 'chromium guard' 'warn' 'the launcher does not block chromium.launch' 'Use docs/reference/webkit.cjs from this repository.' }
} else {
    Add-Row $area 'launcher' 'fail' "not found: $WebkitLauncher" 'Guide, section 8: copy docs/reference/webkit.cjs there, or set WEBKIT_LAUNCHER.'
}
$webkitExe = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'ms-playwright\webkit-*\Playwright.exe') -ErrorAction SilentlyContinue | Select-Object -First 1
if ($webkitExe) { Add-Row $area 'WebKit browser' 'ok' $webkitExe.Directory.Name $null }
else { Add-Row $area 'WebKit browser' 'fail' 'no webkit-* folder in ms-playwright' 'Install WebKit only (guide, section 8). Never install or launch Chromium for automation.' }
$chromium = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'ms-playwright') -Directory -Filter 'chromium*' -ErrorAction SilentlyContinue
if ($chromium) { Add-Row $area 'Chromium folders' 'ok' ('present (' + (($chromium | ForEach-Object { $_.Name }) -join ', ') + '); never launch them') $null }

# ---- report ----------------------------------------------------------------------------------------

$mark = @{ ok = '[ok]'; warn = '[!!]'; fail = '[XX]' }
$color = @{ ok = 'Green'; warn = 'Yellow'; fail = 'Red' }
if (-not $Ascii) {
    $mark = @{ ok = [string][char]0x2713; warn = '!'; fail = [string][char]0x2717 }
}
Write-Host ''
Write-Host 'Eco mode environment check (read-only)'
Write-Host ('=' * 78)
$lastArea = ''
foreach ($row in $rows) {
    if ($row.Area -ne $lastArea) { Write-Host ''; Write-Host $row.Area -ForegroundColor Cyan; $lastArea = $row.Area }
    Write-Host ('  {0,-4} {1,-28} {2}' -f $mark[$row.State], $row.Check, $row.Detail) -ForegroundColor $color[$row.State]
    if ($row.State -ne 'ok' -and $row.Fix) { Write-Host ('       fix: ' + $row.Fix) -ForegroundColor DarkGray }
}
$failed = @($rows | Where-Object { $_.State -eq 'fail' }).Count
$warned = @($rows | Where-Object { $_.State -eq 'warn' }).Count
Write-Host ''
Write-Host ('=' * 78)
Write-Host ("{0} checks: {1} ok, {2} to look at, {3} failed." -f $rows.Count, ($rows.Count - $failed - $warned), $warned, $failed)
if (-not $Smoke) { Write-Host 'Add -Smoke for the free smoke tests (Codex sandbox echo, OpenCode free model).' }
if ($failed -gt 0) { exit 1 }
