# Launching each hand

Verified on Windows with the versions noted. Paths are examples: see "Local settings" in `SKILL.md`. Every hand runs in its own Terminal tab, visible to the user, from a folder that is already trusted. Prompts always carry absolute paths.

## Claude Team

```powershell
claude --model sonnet "Read and run <absolute path to prompt.md>"
```

- Account: the company's Team plan. The CLI shares `~/.claude` (agents, deny rules, memory) with the Foreman, so a Team session sees the same memory: the prompt must open with "You are a hand of an eco round, not the Foreman".
- Starts in auto mode.
- The session lead runs on `sonnet`. The prompt names which Undercrew subagents to launch and at which model: **opus** for Rivet, Cistern, Ferret and Gauge (and Deadbolt for security); **sonnet** for Ledger, Neon and Lantern. Never below opus where data or authorization is at stake.
- The session shows up in the agent list under its tab's name. To be told when it is idle: `SendMessage {to: <session>, notify_when_idle: true}`.
- Launch it with cwd on a folder Claude Code already trusts. The trust dialog is the user's to answer, never the Foreman's.

## Codex

```powershell
& ~/repos/claude-config/scripts/launch-codex.ps1 -Dir <folder> -Prompt <prompt.md> -Out <report.md> [-Write] [-Model gpt-6.2-sol]
```

`-DryRun` prints the exact command and starts nothing.

| Item | Detail |
|---|---|
| Binary | `codex-cli` under `%LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe`; not on the PATH of sessions opened before the install. Override with `-CodexPath` or `CODEX_BIN` |
| Login | ChatGPT account (`codex login status`) |
| Models | `gpt-6.2-sol` (default), `gpt-6.2-astra`, `gpt-6.1-terra`, `codex-auto-review` (for `codex review`). Also listed: `gpt-6-luna`, `gpt-5.6-*`. Sol did the writing and reviewing so far; Astra and Terra are alternates to try when Sol is over quota or a different read is wanted; tune after a few rounds |
| Without `-Write` | `-s read-only`: reviews and reading |
| With `-Write` | `-s workspace-write`: creates and edits files **only inside `-Dir`** |
| Sandbox | MXC (`-c windows.sandbox="mxc"`): no administrator setup. `~/.codex/config.toml` should hold `[windows]` `sandbox = "mxc"`, set once with the user's OK |
| What it cannot do | Read or write outside `-Dir` (the `-o` report file is the exception), run `git add` or commit (`.git` is blocked; in a worktree `index.lock` is denied), use a browser |
| Speed | About 25-40 s per task and ~10 s per command: good for bounded edits, poor for long loops of commands |
| PATH | The script removes `WindowsApps` for its own process: the sandbox cannot open the Store PowerShell and Codex then uses Windows PowerShell 5.1 |
| Disabled | The `node_repl` MCP and the browser, computer-use and unified-computer-use plugins |

Why not `elevated`: on the verified machine its setup could not grant read access on the user profile (error 267) and the sandbox profile fell back to `C:\Users\Default`; `unelevated` failed with error 5 under the Store PowerShell and hung in `workspace-write`. MXC avoids both.

Useful commands:
- Test the sandbox without spending a model call: `codex -c windows.sandbox="mxc" sandbox --permission-profile :workspace -C <dir> -- cmd.exe /d /c <command>`
- Code review: `codex review "<instructions>"`
- `codex doctor` suggests Defender exclusions that may cut the per-command delay; apply only with the user's OK.

Where Codex fits: bounded code in a worktree (logic, tests, refactors with a contract), and a read-only second opinion from a different model family beside Gauge. Put the worktree path in `-Dir`; the commit is someone else's job.

## Antigravity

```powershell
agy --model <id> --mode auto --dangerously-skip-permissions -i "<prompt>"
```

- The permission-skip flag only where the user has allowed it (so they do not approve one permission at a time). The prompt always forbids the browser.
- **Interactive (`-i`) only.** In `-p` it cannot ask for permissions and refuses to read files. There is no `chat` subcommand.
- **Always `--model`.** The default (Gemini 3.8 Flash) is being retired and reports "Out of credits" even with quota left. List ids with `agy models`.
- Other flags: `--mode accept-edits|auto|plan`, `--sandbox`.
- Trust dialog "Do you trust the contents of this project?": the Foreman may accept it (Enter on "Yes, I trust this folder") where the user authorized that.
- Quota: IDE, View Usage. Gemini and "Claude and GPT" have separate pools.
- It can drive a browser. That is forbidden here: say so in every prompt.

| Model | id | Strong at | Use for |
|---|---|---|---|
| Gemini 4 Hydrogen | `gemini-4-hydrogen-medium` (also low, high, xhigh) | Fast daily execution: one component, styles, a well-specified screen tweak | **Default for N2 UI** with a clear contract |
| Gemini 4 Neon | `gemini-4-neon-medium` / `-high` | Middle ground between Carbon and Hydrogen | UI across several files with some decisions; mockups |
| Gemini 4 Carbon | `gemini-4-carbon-medium` / `-high` | The hardest, long-running work | Full-screen redesigns, long flows |
| Orchestrator | `gemini-pro-orchestrator*` | Carbon or Neon plan, Hydrogen executes | Large UI jobs for one hand |
| Claude Sonnet / Opus inside Antigravity | see `agy models` | Separate quota | Fallback when Team is out |
| Gemini 3.8 Flash, Gemini 4 Argon | "Leaving Soon" | | **Do not use** |

Public benchmarks are mixed; adjust by how rounds turn out.

## OpenCode Go

```powershell
opencode run -m opencode-go/<model> [--agent <agent>] "<prompt>"
```

- Provider `opencode-go` (paid plan, 10 USD a month, about 33 models). Provider `opencode` offers free `*-free` models for trivial work. The Undercrew agents are available under `~/.config/opencode/agents/`.
- Models used: `glm-5.3-flash` for N1, `kimi-k2.7-code` for N2 logic. Others on the plan include `kimi-k3.1-pro`, `glm-5.3`, `deepseek-v4-pro`, `qwen4-max`, `minimax-m3`.
- **5-hour usage window.** Past the limit a model answers "OpenCode Go 5 hour usage limit reached" and does nothing. Fall back to Claude Team on sonnet. The cap is a dollar amount per model per month; the next plan up (40 USD) keeps the same models.
- Never for auth, permissions, SQL that writes, migrations or commits. Its output is checked more closely than the others (in one round it contradicted itself on a SQL condition), so when it is a toss-up between OpenCode and Team, pick Team.
- Check that the binary works before a round (`opencode --version`); a stale second install of the CLI once failed on its own database.
