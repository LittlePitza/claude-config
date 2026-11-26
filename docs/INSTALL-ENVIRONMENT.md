# Installing the eco mode environment on a new Windows machine

One file, in order. At the end the machine matches the reference one: Claude Code with the Undercrew, Claude Team, Codex, Antigravity (`agy`), OpenCode and the supporting tools. Every tool has a smoke command with its expected output, and `scripts/check-environment.ps1` checks the whole machine in one go.

**How to read the marks.** Everything here was checked on the reference machine on **2026-11-25** unless it carries the tag **(unverified)**: that means it comes from the user's notes or from a tool's help, or it is a step that was not run on a clean machine (nothing was installed or removed while writing this guide). Treat unverified steps as the first thing to confirm, and fix the guide when they differ.

Nothing secret lives here. Logins, tokens and `auth.json` files are never copied between machines: each account signs in again on the new one.

## Contents

0. [The environment at a glance](#0-the-environment-at-a-glance)
1. [Requirements](#1-requirements)
2. [Base tools](#2-base-tools)
3. [claude-config and the Undercrew](#3-claude-config-and-the-undercrew)
4. [Claude Code: Pro as Foreman, Team as a hand](#4-claude-code-pro-as-foreman-team-as-a-hand)
5. [Codex](#5-codex)
6. [Antigravity](#6-antigravity)
7. [OpenCode 2.x and OpenCode Go](#7-opencode-2x-and-opencode-go)
8. [WebKit for captures](#8-webkit-for-captures)
9. [The Foreman's rules](#9-the-foremans-rules)
10. [Final verification](#10-final-verification)
11. [What you do by hand](#11-what-you-do-by-hand)
12. [Symptom index](#12-symptom-index)

---

## 0. The environment at a glance

| Hand | Account | Binary on the reference machine | Version | Role |
|---|---|---|---|---|
| **Claude Desktop** (the Foreman) | personal Claude Pro | app package `Claude` | 6.6395.1.0 | Orchestrates, never executes |
| **Claude Team** | company Team plan | `~/.local/bin/claude.exe` | 2.1.332 | Critical work, with the Undercrew as subagents |
| **Codex** | ChatGPT | `%LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe` | 0.172.0 | Bounded code in a worktree, cross review |
| **Antigravity** | Google, Pro plan | `%LOCALAPPDATA%\agy\bin\agy.exe` | 1.5.17 | UI work |
| **OpenCode** | OpenCode Go plan | `%APPDATA%\npm\opencode.cmd` (package `@opencode/cli`) | 2.0.28 | Mechanical and small bounded work |

Supporting tools on the reference machine: Git 2.55, GitHub CLI 2.102, Volta 2.0.2 with Node 24.20.0, pnpm 10.19.0 and npm 11.19.0, Windows PowerShell 5.1, PowerShell 7.7 (Store build), Playwright WebKit (`playwright-core` 1.60.0, build `webkit-2359`), Docker 29.8 and VS Code (the company's database lab runs in Docker; it is outside this guide).

The playbook that uses all of this is the [`undercrew-eco`](../skills/undercrew-eco/SKILL.md) skill. This guide only builds the machine.

---

## 1. Requirements

**Machine:** Windows 11 (reference: 11 Home 10.0.26200), PowerShell 5.1 and 7, and permission to install per-user programs. Administrator rights are needed only to install some base programs (Git, Docker); the eco mode tools themselves install per user, and Codex's MXC sandbox needs no administrator setup.

**Accounts you need before you start:**

| Account | Used for |
|---|---|
| Personal GitHub, owner of `LittlePitza/claude-config` | Clone and push this repository |
| Claude Pro (personal) | Claude Desktop, the Foreman |
| Claude Team (company) | The `claude` CLI, the Team hand |
| ChatGPT (a plan that includes Codex) | Codex |
| Google account with the Antigravity Pro plan | `agy` |
| OpenCode account with the Go plan | `opencode-go/*` models |

**Network:** the tools sign in through the browser and download from their vendors. A company proxy or antivirus can block the installers: if a download fails, that is the first suspect.

---

## 2. Base tools

Install these first. The installers are the vendors' own; the `winget` ids below are the usual ones **(unverified: none was run while writing this guide)**.

```powershell
winget install --id Git.Git
winget install --id GitHub.cli
winget install --id Volta.Volta
```

Open a new terminal, then:

```powershell
volta install node@24 pnpm@10
```

Sign in to GitHub with the personal account that owns the repository:

```powershell
gh auth login
```

Optional: Docker Desktop (the database lab), VS Code. Skip PowerShell 7 unless you want it: the Microsoft Store build of it is exactly what breaks Codex's sandbox (section 5), and Windows PowerShell 5.1 ships with Windows.

**Smoke tests**

| Command | Expected output |
|---|---|
| `git --version` | `git version 2.x` (reference: `2.55.0.windows.5`) |
| `node --version` | `v24.x` (reference: `v24.20.0`) |
| `pnpm --version` | `10.x` (reference: `10.19.0`) |
| `volta --version` | `2.x` (reference: `2.0.2`) |
| `gh auth status` | `Logged in to github.com account <you> (keyring)` |

---

## 3. claude-config and the Undercrew

Same commands as the [README](../README.md#getting-started). The account name in the URL makes Git use the personal account even when another one is signed in.

```powershell
git clone https://LittlePitza@github.com/LittlePitza/claude-config.git "$HOME\repos\claude-config"
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\install.ps1"
```

The installer creates junctions, so a change made on either side is the same file:

```
~/.claude/agents               ->  ~/repos/claude-config/agents
~/.claude/skills/<each skill>  ->  ~/repos/claude-config/skills/<each skill>
```

It also turns on the commit-message hook. Anything already in `~/.claude/agents` or in a skill folder of the same name is moved to `~/.claude/backups/claude-config-<timestamp>/`, never deleted. It is safe to run again, and you must run it again whenever a skill is added (a new skill is not linked by itself).

Set the commit identity of the repository to the personal one, because the global Git identity on a company machine is the company's:

```powershell
git -C "$HOME\repos\claude-config" config user.name  "<your name>"
git -C "$HOME\repos\claude-config" config user.email "<your personal email>"
```

**Smoke test**

```powershell
(Get-Item "$HOME\.claude\agents").LinkType          # Junction
node "$HOME\repos\claude-config\scripts\validate.mjs" --commits
```

Expected: `Junction`, then `✓ 17 agents and 8 skills valid, commit history clean.` (the counts grow as the repository grows). In a Claude session, `/agents` lists the Undercrew.

---

## 4. Claude Code: Pro as Foreman, Team as a hand

Two installs, two accounts, one shared `~/.claude` (agents, skills, memory and the deny rules are the same for both).

### 4.1 Claude Desktop: the Foreman (personal Pro)

Install Claude Desktop (reference: the app package `Claude`, 6.6395.1.0) and sign in with the **personal Pro account**. Work in its **Code** tab: that session is the Foreman. Its **Terminal panel** (shell tabs beside the conversation) is where every hand runs; the Foreman opens a tab per hand, reads it and watches it. There is nothing to install for the panel. It uses the shell the app offers (PowerShell), and Git for Windows provides the Bash some tools expect.

Open the working folder once (reference: `~/Documents/GitHub`) so Claude Code creates its project, and accept its trust dialog yourself. That folder becomes the **trusted launch folder** for Team tabs (section 4.3).

### 4.2 Claude Code CLI: the Team hand (company Team)

Install the native CLI. The reference machine has it at `~/.local/bin/claude.exe`; the vendor's installer command is `irm https://claude.ai/install.ps1 | iex` **(unverified: not run here)**. Make sure `~/.local/bin` is on the PATH, open a new terminal and sign in with the **company Team account**:

```powershell
claude auth login
```

**Smoke tests**

```powershell
claude --version
claude auth status
```

Expected: `2.1.332 (Claude Code)` (any 2.x) and a JSON with `"loggedIn": true` and `"subscriptionType": "team"`. The JSON also carries the e-mail and organisation: do not paste it anywhere. A model call: `claude -p "Reply with exactly: OK" --model haiku` should print `OK`. On 2026-11-25 this call answered `You've hit your 5-hour limit` because the Team quota was spent, which proves the sign-in works but not the answer, so the call itself is **unverified**.

If `subscriptionType` is not `team`, the CLI is signed in to the wrong account: `claude auth logout`, then `claude auth login`. How Desktop and the CLI keep their two logins side by side is what the reference machine does today; if signing in the CLI ever changes the Desktop account, sign the Desktop in again **(unverified)**.

### 4.3 Settings

Do **not** copy a `settings.json` from another machine: it can carry permission history and environment notes with company host names. Create the minimum:

```json
{
  "permissions": {
    "deny": ["Read(./.env)", "Read(./.env.*)"],
    "defaultMode": "auto"
  },
  "model": "opus"
}
```

`deny` keeps `.env` files unreadable. `defaultMode: "auto"` and `model: "opus"` are the reference machine's choices, not requirements. On the reference machine the `dragon-*` skills are switched off (`"skillOverrides": {"dragon-bg": "off", "dragon-qa": "off", "dragon-ux": "off"}`) because they belong to a project this machine does not work on: do the same if it applies to you.

### 4.4 Trust dialogs

Claude Code asks "do you trust this folder" the first time it runs somewhere. That answer is **yours**, never the Foreman's. Avoid it for Team tabs by launching `claude` with its working folder on the trusted launch folder and pointing the prompt at the real folder with an absolute path.

---

## 5. Codex

Codex 0.172.0 needs the MXC sandbox to write code on this kind of Windows machine. The two stock sandboxes fail here; section 5.4 has the whole story and every error.

### 5.1 Install and sign in

Install the Codex desktop app from the Microsoft Store (reference: `OpenAI.Codex` 26.1120.6357.0) and the CLI so that `codex.exe` is at `%LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe`. How the CLI got there on the reference machine was not recorded (the user installed it on 2026-11-25); `codex app` and `codex update` exist in the CLI for installing and updating **(unverified on a clean machine)**.

That folder is **not** on the PATH of sessions opened before the install. Open a new terminal or call the binary by its full path; the scripts of this repository already use the full path (override: `-CodexPath` or `$env:CODEX_BIN`).

```powershell
& "$env:LOCALAPPDATA\Programs\OpenAI\Codex\bin\codex.exe" login      # ChatGPT account, in the browser
& "$env:LOCALAPPDATA\Programs\OpenAI\Codex\bin\codex.exe" login status
```

Expected: `Logged in using ChatGPT`. The credentials stay in `~/.codex/auth.json`: never open, copy or commit it.

### 5.2 The configuration

Start the Codex app once so it creates `~/.codex/config.toml`, then let the script write the eco mode keys. It backs the file up first, touches only these keys and does nothing when they are already right:

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\apply-codex-config.ps1" -DryRun
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\apply-codex-config.ps1"
```

The exact keys, which are the whole of the eco mode configuration:

```toml
[windows]
sandbox = "mxc"

[plugins."browser@openai-bundled"]
enabled = false

[plugins."computer-use@openai-bundled"]
enabled = false

[plugins."unified-computer-use@openai-bundled"]
enabled = false

[mcp_servers.node_repl]        # only if the app created it; the script only edits it when present
enabled = false
```

| Key | Why |
|---|---|
| `[windows] sandbox = "mxc"` | The only sandbox that works here (section 5.4) |
| the three browser and computer-use plugins `enabled = false` | Automating a browser is forbidden (it can lock the Windows account) |
| `[mcp_servers.node_repl] enabled = false` | The bridge those plugins use |

Do not copy the other tables of the reference `config.toml` (`notify`, `marketplaces`, the `node_repl` command and environment, the `WindowsApps` paths with a version number inside): the app writes them for the machine it runs on and they change with each update. If the desktop app puts `sandbox` back to `elevated`, `scripts/launch-codex.ps1` passes `-c windows.sandbox="mxc"` on every run, so headless runs keep working.

To let Codex run in a folder that is neither a Git repository nor trusted yet (section 5.4, row 4), add `-TrustPath <folder>` to the same script. It writes `[projects.'<folder>'] trust_level = "trusted"`.

If a change goes wrong, the script left a copy next to the file: `config.toml.backup-<timestamp>`.

### 5.3 Smoke tests

| Command | Expected output |
|---|---|
| `& $codex --version` | `codex-cli 0.172.0` |
| `& $codex login status` | `Logged in using ChatGPT` |
| `& $codex -c windows.sandbox="mxc" sandbox --permission-profile :workspace -C <folder> -- cmd.exe /d /c "echo sandbox-ok"` | `sandbox-ok` (no model call, costs no quota) |
| `scripts/launch-codex.ps1 -DryRun ...` | Prints the command and starts nothing |
| The launcher with a one-line prompt (below) | The console shows `codex` then `OK`; the report file contains `OK` |

(`$codex` is the full path of `codex.exe`. Run the third command with `WindowsApps` removed from the PATH, as the launcher does, or let `check-environment.ps1 -Smoke` do it.)

The end-to-end test, in a folder that is a Git repository:

```powershell
Set-Content "$env:TEMP\ping.md" 'Reply with exactly: OK'
& "$HOME\repos\claude-config\scripts\launch-codex.ps1" -Dir <a git repository> -Prompt "$env:TEMP\ping.md" -Out "$env:TEMP\ping-report.md"
Get-Content "$env:TEMP\ping-report.md"        # OK
```

### 5.4 Troubleshooting the sandbox

This is what happened on the reference machine on 2026-11-25, in the order it happened. The errors are written as they were reported; the full message text around them was not captured, so search for the function name and the code.

| # | Symptom or error | Cause | Fix |
|---|---|---|---|
| 1 | With `[windows] sandbox = "elevated"` every command fails: **`CreateProcessWithLogonW 267`** | The elevated sandbox runs commands as its own `CodexSandbox*` users. Its setup could not grant them read access to the user profile folder, so the sandbox profile falls back to `C:\Users\Default`. Win32 error 267 is `ERROR_DIRECTORY` (invalid directory name). The log `~/.codex/.sandbox/sandbox.<date>.log` (the text is localised) shows `junction: failed to create C:\Users\Default\.codex\.sandbox\cwd: ... (os error 5)` | Use the MXC sandbox: `sandbox = "mxc"` (section 5.2) |
| 2 | With `unelevated`, commands fail: **`CreateProcessAsUserW 5`** (access denied), and `workspace-write` hangs | The sandbox runs commands with a restricted token that cannot open the PowerShell 7 of the Microsoft Store (`...\WindowsApps\Microsoft.PowerShell_8wekyb3d8bbwe\pwsh.exe`), which is the `pwsh` first on the PATH | Take `WindowsApps` out of the PATH for the Codex process (Codex then falls back to Windows PowerShell 5.1), and use MXC. `scripts/launch-codex.ps1` does the first for its own process only |
| 3 | After a Codex app update or reinstall, `sandbox` is `elevated` again | The desktop app rewrites it | Run `scripts/apply-codex-config.ps1` again. Headless runs are not affected because the launcher passes `-c windows.sandbox="mxc"` |
| 4 | `Not inside a trusted directory and --skip-git-repo-check was not specified.` | `codex exec` only runs in a Git repository or a folder listed under `[projects]` in `config.toml` | Use a Git repository (or a worktree) as `-Dir`, or add the folder with `apply-codex-config.ps1 -TrustPath <folder>`. Do not add `--skip-git-repo-check` to work around it |
| 5 | A browser opens, or `node_repl` starts | The bundled plugins `browser`, `computer-use`, `unified-computer-use` and the `node_repl` MCP are on | Section 5.2 turns them off, and the launcher turns them off again per run |
| 6 | `codex` is not recognised right after installing | The terminal was opened before the install, so its PATH is old | Open a new terminal, or use the full path |
| 7 | Codex cannot `git add`, commit or create `index.lock` | Under MXC it reads and writes only inside `-Dir`, and `.git` is blocked | By design. Someone else commits: Ledger inside a Team session, or the Foreman |
| 8 | It cannot read or write outside `-Dir` | Same sandbox | By design. The `-o` report file is the one allowed exception |
| 9 | About 10 s per command | Sandbox start-up per command | Fine for bounded edits, poor for long command loops. `codex doctor` suggests Windows Defender exclusions that may help; they were **not** applied (they need the user's OK) |

Verified under MXC by the session that fixed it (2026-11-25): Codex creates and edits files, including `apply_patch`, in a notes folder and in a worktree, runs `git status`, and takes about 25-40 s per task. Re-verified while writing this guide: the sandbox echo and a one-line launcher run in a Git repository both answered correctly.

Roll back to the stock configuration by restoring a `config.toml.backup-*` file (or `config.toml.respaldo-*` on the reference machine).

---

## 6. Antigravity

`agy` is the Antigravity command line (reference 1.5.17, at `%LOCALAPPDATA%\agy\bin\agy.exe`). The IDE is installed per user too (`%LOCALAPPDATA%\Programs\antigravity`).

### 6.1 Install and sign in

Install Antigravity from its vendor and make sure `%LOCALAPPDATA%\agy\bin` is on the PATH; `agy install` ("configure environment paths and shell settings") should do it **(unverified)**. On the first run `agy` signs in through the browser with the Google account that holds the Pro plan. Nothing secret is written in this repository; the session stays in Antigravity's own store.

### 6.2 Models

List the ids with `agy models`. The ones eco mode uses (2026-11-25):

| Model | Id | Use it for |
|---|---|---|
| Gemini 4 Hydrogen | `gemini-4-hydrogen-medium` (also `-low`, `-high`, `-xhigh`) | The default for UI work with a clear contract: a component, styles, a screen adjustment |
| Gemini 4 Neon | `gemini-4-neon-medium` (also `-low`, `-high`, `-xhigh`) | UI across several files with some decisions |
| Gemini 4 Carbon | `gemini-4-carbon-medium` (also `-low`, `-high`) | Whole-screen redesigns and long flows |
| Orchestrator | `gemini-pro-orchestrator` (Carbon), `-neon`, `-argon` | Big UI tasks for one hand: the large model plans, Hydrogen executes |
| Claude Sonnet 5.5, Opus 5.5 | `claude-sonnet-5-5-*`, `claude-opus-5-5-*` | Another quota, separate from Gemini: a fallback when Claude Team runs out |

Do **not** rely on `gemini-3.8-flash-*` (the default model when `--model` is missing; it is being retired and reports **"AI: Out of credits"** even with quota left) or on `gemini-4-argon-*` ("Leaving Soon" on 2026-11-24, still listed on 2026-11-25). Quota is shown in the IDE under View Usage; Gemini and "Claude and GPT" have separate pools.

### 6.3 Flags and how it is launched

```powershell
agy --model <id> --mode auto -i "<prompt>"
```

| Flag | Meaning |
|---|---|
| `--model <id>` | **Always pass it.** Without it the retiring default is used |
| `-i`, `--prompt-interactive` | Runs the prompt and keeps the session open. Use it for work |
| `-p`, `--print` | One answer, non-interactive. It cannot ask for permissions and refuses to read files: fine for a ping, not for work |
| `--mode accept-edits\|auto\|plan` | Execution mode. Eco mode uses `auto` |
| `--dangerously-skip-permissions` | Approves every tool request. Only where the user allows it, and only with a prompt that forbids the browser |
| `--sandbox` | Runs with terminal restrictions |
| `--effort low\|medium\|high\|xhigh\|max` | Reasoning effort |
| `--add-dir <dir>` | Adds a directory to the workspace |

There is no `chat` subcommand. Antigravity can drive a browser: that is forbidden here, so every prompt says so.

### 6.4 Folder trust

On a folder it has not seen, `agy` asks "Do you trust the contents of this project?". The Foreman may accept it (Enter on "Yes, I trust this folder") **only where the user authorized that**; otherwise it is yours.

### 6.5 Smoke tests

| Command | Expected output |
|---|---|
| `agy --version` | `1.5.17` |
| `agy models` | `Fetching available models...` then one line per model: `gemini-4-hydrogen-medium	Gemini 4 Hydrogen (Medium)` and so on. A list means you are signed in |
| `agy --model gemini-4-hydrogen-low -p "Reply with exactly: OK"` (from a trusted folder) | `OK` (spends a few tokens of the Pro quota) |

---

## 7. OpenCode 2.x and OpenCode Go

### 7.1 Install: version 2.x only

The working package is **`@opencode/cli` 2.x**, installed under `%APPDATA%\npm` (it provides `opencode` and `opencode2`, both 2.0.28 on the reference machine). It lives **outside Volta**, so `npm ls -g` does not list it. The exact install command was not recorded: the package name and the `opencode upgrade` subcommand are known, the rest is **unverified**. Install it into `%APPDATA%\npm`, not through Volta's shim.

**The clash with `opencode-ai`.** The old npm package `opencode-ai` (1.19.0) must not be installed next to it. It fails on any run with `Database is not empty and has no session table` (it cannot read the database that 2.x created), and because its `opencode` command can shadow the new one on the PATH, `opencode` ends up being the broken 1.x. Check:

```powershell
opencode --version                 # must say: opencode v2.x
Test-Path "$env:APPDATA\npm\node_modules\opencode-ai"        # must be False
```

If `opencode` is 1.x, repeat the repair done on 2026-11-24 (not re-run on a clean machine, so **unverified** as a recipe; it moves, never deletes):

```powershell
$npm = Join-Path $env:APPDATA 'npm'
$backup = Join-Path $npm ('_backup-opencode-ai-' + (Get-Date -Format 'yyyy-MM-dd'))
New-Item -ItemType Directory -Force $backup | Out-Null
Move-Item "$npm\node_modules\opencode-ai" $backup
foreach ($name in 'opencode', 'opencode.cmd', 'opencode.ps1') { Move-Item "$npm\$name" $backup -ErrorAction SilentlyContinue }
foreach ($ext in '', '.cmd', '.ps1') { Copy-Item "$npm\opencode2$ext" "$npm\opencode$ext" }
```

After it, `opencode` is a copy of `opencode2`.

### 7.2 Sign in and the OpenCode Go provider

OpenCode Go is the paid plan (10 USD a month on the reference machine; Go Plus is 40 USD with the same models). It adds the provider **`opencode-go`**, with about 30 models, beside the built-in `anthropic` and `opencode` (Zen) providers.

```powershell
opencode auth login          # connect the OpenCode account / the Go plan
opencode auth list           # signed-in integrations; secrets are not shown
```

Never run `opencode auth export`: it prints stored credentials, secrets included. Two files in `~/.config/opencode/` must never be copied to another machine or committed: `service.json` (it holds the password of the background service) and `opencode.json` when it carries an MCP server URL with a project id. They are created on their own on the new machine.

**Quirk seen once:** the first `opencode auth list` after boot answered `No authenticated integrations` while the background service was still starting. Run it again a few seconds later before concluding anything. `scripts/check-environment.ps1` does that retry itself.

### 7.3 Models and the 5-hour limit

List with `opencode models` (95 entries on 2026-11-25). Eco mode uses:

| Level | Model | Use |
|---|---|---|
| N1 mechanical | `opencode-go/glm-5.3-flash` | Copy, formatting, comments, renames, searches |
| N2 logic and tests | `opencode-go/kimi-k2.7-code` | Tests, a bounded refactor with a contract |
| Trivial or while quota is short | `opencode-go/hy4-flash-free` (any `*-free`) | Costs no Go quota |

Never for authorization, SQL that writes, migrations or commits: that goes to Claude Team.

The Go plan has a **5-hour usage window**: after a busy round a model answers `OpenCode Go 5 hour usage limit reached` and does nothing. The limit is an amount in dollars per model per month. Fall back to Claude Team on sonnet, or to a `*-free` model for something trivial.

### 7.4 Using it

```powershell
opencode run -m opencode-go/<model> "<prompt>"
```

`--agent <name>` selects an agent and `--auto` approves permissions that are not explicitly denied. The reference machine also has 13 agent files in `~/.config/opencode/agents/` (the Undercrew); how they were generated was not recorded, and `opencode run` works without `--agent`, so treat them as optional **(unverified)**.

### 7.5 Smoke tests

| Command | Expected output |
|---|---|
| `opencode --version` | `opencode v2.0.28` (any 2.x) |
| `opencode auth list` | One line per integration, for example `OpenCode  Personal  stored`; never a secret |
| `opencode run -m opencode-go/hy4-flash-free "Reply with exactly: OK"` | `> build · hy4-flash-free` then `OK` (free) |
| `opencode run -m opencode-go/glm-5.3-flash "Reply with exactly: OK"` | `> build · glm-5.3-flash` then `OK` (a paid model: proves the Go plan) |

---

## 8. WebKit for captures

Automated **Chromium, Chrome and Edge are forbidden** on this machine: each launch logs a failed Windows sign-in, and the account policy locks the account after ten in ten minutes. It happened three times in one morning. The only automated browser allowed is **Playwright WebKit**, through the launcher in [`docs/reference/webkit.cjs`](reference/webkit.cjs), or the built-in browser of the Claude desktop app.

### 8.1 Install

The reference layout keeps the launcher in the notes folder (`~/Documents/GitHub/md/6-laboratorio/capturas-webkit/`); any folder works. **Install WebKit only**:

```powershell
$dir = "$HOME\Documents\GitHub\md\6-laboratorio\capturas-webkit"
New-Item -ItemType Directory -Force $dir | Out-Null
Set-Location $dir
npm init -y
npm install playwright-core@1.60.0
npx playwright-core install webkit
Copy-Item "$HOME\repos\claude-config\docs\reference\webkit.cjs" $dir
```

The last three lines install the same Playwright version as the reference machine, whose WebKit build is `webkit-2359`; this recipe was **not** run on a clean machine (**unverified**), and `webkit.cjs` itself was run here. The browser lands in `%LOCALAPPDATA%\ms-playwright\webkit-<number>\Playwright.exe`. Never run a bare `npx playwright install`: it also downloads Chromium (the reference machine has `chromium-1243` folders from an earlier one; they are never launched).

If you keep the launcher elsewhere, set `WEBKIT_LAUNCHER` so `check-environment.ps1` finds it.

### 8.2 Rules

- Only the launcher. Never `chromium`, `firefox`, `chrome`, `msedge`, or another project's Playwright. `chromium.launch` throws on purpose.
- One browser per process: open it once, take all the captures, close it with `closeWebkit()`. If it fails to start, do not retry in a loop: report it.
- Only local pages (`localhost`, `127.0.0.1`).
- WebKit is not Chrome. It is good for layout; what looks different only in WebKit is confirmed by the user in their own Chrome.
- The Security event log is the user's to read: if the account locks, look for event 4625 (type 2) and `chrome.exe` first.

### 8.3 Smoke test

Save as `smoke.cjs` next to `webkit.cjs` (Git Bash on the reference machine cannot run `node -e`, use a file):

```js
const { withPage, closeWebkit } = require('./webkit.cjs');
(async () => {
  await withPage({ width: 400, height: 200 }, async (page) => {
    await page.goto('data:text/html,<h1>webkit-ok</h1>');
    console.log(await page.textContent('h1'), await page.evaluate(() => navigator.userAgent.includes('AppleWebKit')));
  });
  await closeWebkit();
})().catch((e) => { console.error('ERR', e.message); process.exit(1); });
```

```powershell
node smoke.cjs        # webkit-ok true
```

---

## 9. The Foreman's rules

The generic rules already live in the skills that section 3 linked: `undercrew-eco` (the eco mode playbook, with its launchers, prompt kit, blockers and lessons), `git-conventions`, `code-standards` and `lead-protocol`. Nothing to copy for those.

What the skills do not carry are the Foreman's standing preferences, kept in its project memory: the trigger phrase, the hierarchy, "tell me when a hand is blocked", "no automated Chromium", who may accept a trust dialog, model choice and the shortcut standard. Those memories also sit next to company data on the old machine, so **do not copy the memory folder**. The repository holds the clean extract in [`docs/foreman-memory/`](foreman-memory/README.md), with the import commands and the rule for what may travel.

Then fill in the machine-specific settings of section 9 of the skill (topic notes root, worktree root, trusted launch folder, Codex binary, forbidden hosts, reserved ports, browser launcher) in a local note outside any repository.

---

## 10. Final verification

Run the read-only check. It installs nothing and prints no secret:

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\check-environment.ps1" -Smoke
```

Expected on a finished machine: every row `✓`, `0 failed`, exit code 0. A `!` row works but could not be confirmed from the script (for example the Desktop app's own sign-in). Each `✗` row prints the fix under it. `-Smoke` adds two free tests (the Codex sandbox echo and one call to an OpenCode free model); `-Ascii` prints `[ok]`, `[!!]` and `[XX]` for consoles that cannot show the marks.

Then the live smokes that cost a few tokens, one per hand (sections 4.2, 5.3, 6.5 and 7.5): `claude -p ... --model haiku`, the Codex launcher with a one-line prompt, `agy --model gemini-4-hydrogen-low -p ...` and `opencode run -m opencode-go/glm-5.3-flash ...`. All four should answer `OK`.

Finally, open Claude Desktop in the working folder and say **"modo eco"** followed by a small task: the Foreman should announce the eco mode, show a dispatch table and wait for your approval before launching anything **(unverified on a new machine; the behaviour comes from the skill and the memory of section 9)**.

---

## 11. What you do by hand

None of these can be automated, on purpose:

- [ ] Sign in to six accounts: GitHub (`gh auth login`), Claude Pro (Desktop), Claude Team (`claude auth login`), ChatGPT (`codex login`), Google (`agy`, first run), OpenCode (`opencode auth login`).
- [ ] Accept the Windows administrator prompt of any installer that asks (Git, Docker).
- [ ] Install the Store apps (Claude Desktop, Codex) and approve their prompts.
- [ ] Open Claude Code once in the working folder and **accept its trust dialog yourself**. The same for any new folder it asks about.
- [ ] Decide whether Antigravity's folder trust may be accepted by the Foreman, and whether `--dangerously-skip-permissions` is allowed for it.
- [ ] Decide on the optional Windows Defender exclusions that `codex doctor` suggests.
- [ ] Read the Windows Security event log yourself if an account locks: the Foreman cannot.
- [ ] Never copy between machines: `~/.codex/auth.json`, the OpenCode `service.json`, any `.env`, `settings.json` or the memory folder.

---

## 12. Symptom index

| You see | Go to |
|---|---|
| `CreateProcessWithLogonW 267`, `CreateProcessAsUserW 5`, a hung `workspace-write` | [5.4](#54-troubleshooting-the-sandbox) |
| `Not inside a trusted directory and --skip-git-repo-check was not specified.` | [5.4](#54-troubleshooting-the-sandbox), row 4 |
| `Database is not empty and has no session table` | [7.1](#71-install-version-2x-only) |
| `OpenCode Go 5 hour usage limit reached` | [7.3](#73-models-and-the-5-hour-limit) |
| `AI: Out of credits` in Antigravity | [6.2](#62-models): pass `--model` |
| `You've hit your 5-hour limit` from `claude` | The Team quota is spent: wait for the reset, or route the step per the skill |
| The Windows account locks | [8](#8-webkit-for-captures): look for automated Chromium first |
| A skill is missing in Claude | Run `scripts/install.ps1` again ([3](#3-claude-config-and-the-undercrew)) |
| `codex` or `agy` not recognised | Open a new terminal; check the PATH entries of section 0 |
