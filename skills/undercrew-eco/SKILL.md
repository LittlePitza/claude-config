---
name: undercrew-eco
description: Eco mode, the way the Foreman orchestrates several console tools without executing anything itself. Use when the user says "undercrew -eco" or "modo eco" - tiers the work N0-N3, routes each step to Claude Team, Codex, Antigravity or OpenCode, writes the prompts, launches the Terminal tabs, watches for blocked hands and verifies. Not the default: without that phrase, work as usual.
---

# Undercrew eco mode

The Foreman (Claude Pro, the main session) **thinks, routes, launches and takes a last look**. The hands (Claude Team, Codex, Antigravity, OpenCode) **build**. Each step goes to the cheapest hand that gets it right the first time; a redo costs more than the saving.

## 0. Who reads this

- **The Foreman.** Everything below is its playbook.
- **A hand does not.** If your prompt says you are a hand of an eco round, do only your step, never route work to other tools and ignore the rest of this skill. A Team session launched for a round may use its own Undercrew subagents, nothing else. Prompts that carry the common rules mention eco mode on purpose: that line must not make a hand start orchestrating.

## 1. Trigger

Active only when the user says **"undercrew -eco ..."** or **"modo eco"**. Without it, work normally (Undercrew subagents plus the token rules). Eco mode is never the default; it ends when the user drops it. **"undercrew -crew"** is a different mode, where the Foreman also works: follow the `undercrew-crew` skill instead.

## 2. Hierarchy and the quota rule

| # | Hand | Account | Role |
|---|---|---|---|
| 1 | **Claude Pro**, the Foreman | personal, this session | Orchestrates and spends the minimum: talk to the user, decide, launch tabs, last look |
| 2 | **Claude Team** | company | Critical work, and anything the Foreman would otherwise do while it has quota |
| 3 | **Codex** | ChatGPT | Code hand with a prominent role: bounded code in a worktree, cross review |
| 4 | **Antigravity** | Pro | UI hand: screens, components, styles |
| 5 | **OpenCode Go** | Go plan | Mechanical and small bounded work |

Codex (3) and Antigravity (4) count as peers: the Foreman decides the split between them by task (logic and tests lean to Codex, UI to Antigravity). The user asked for Codex to be prominent, so give it real work in every round where code is written, not only reviews.

**The Team tank empties first (quota rule).** While Team has quota, it also takes what the Foreman used to do: triage and code reading, drafting prompts and contracts, verification (diff, build, tests, walkthroughs with captures), updating the topic notes and checklists, drafting reports. The Foreman keeps only: talking to the user, deciding, launching tabs and a last look at Team's summary and captures, without redoing the work. Between OpenCode and Team, when in doubt it is Team. When Team runs out, go back to the table above and tell the user.

## 3. Routing

| Level | How to recognise it | First choice | Model | Review |
|---|---|---|---|---|
| **N0 trivial** | 1-3 calls, a one-line change, a question | Foreman directly | none | none |
| **N1 mechanical** | Well-specified, no decisions: copy, comments, formatting, local renames, docs, searches, one-file tweaks | OpenCode (text, format, search, read-only mapping) or Codex write mode (small code edits) | `glm-5.3-flash` · `gpt-6.2-sol` | Foreman reads the diff |
| **N2 medium** | One screen or a read endpoint, new tests, a bounded refactor with a clear contract | UI: Antigravity. Logic and tests: Codex write mode in a worktree. Alternate for logic: OpenCode `kimi-k2.7-code` | Hydrogen (Neon for several files) · `gpt-6.2-sol` | Diff plus build and tests (Team verifies while it has quota) |
| **N3 critical** | Auth, permissions, SQL that writes, migrations, data, a bug with no clear cause, API+App changes, git | Claude Team with the Undercrew | Rivet, Cistern, Ferret on opus; Ledger on sonnet | Gauge (opus) inside Team; Deadbolt if security; Codex read-only as a second opinion when the plan lists it; then the Foreman |
| **Design** | A path or an architecture must be chosen | Foreman; if big, Vane inside Team | none | The user decides |

Rules:
- Doubt between two levels: take the upper one.
- A hand that fails once moves the step up a level. Never retry twice at the same level.
- Never split an N3 step to send pieces to a cheaper hand.
- Model per step: `sonnet` for work that follows a pattern, `opus` for trade-offs, unknown causes, security and data integrity. Never below `opus` for authorization, injection, secrets or anything that writes or migrates data.
- Codex edits only inside its folder and cannot commit (section 7). Plan around that.
- Models are tuned after the first rounds; the table is a start, not a law.

## 4. How each hand is launched

Full commands, flags and pitfalls: [references/launchers.md](references/launchers.md). Each hand gets its own Terminal tab, visible to the user.

| Hand | Launch | Notes |
|---|---|---|
| Claude Team | `claude --model sonnet "Read and run <prompt.md>"` | Subagents on `opus` for critical work, named in the prompt. Start it from a folder Claude Code already trusts |
| Codex | `& ~/repos/claude-config/scripts/launch-codex.ps1 -Dir <folder> -Prompt <prompt.md> -Out <report> [-Write]` | MXC sandbox, PATH without WindowsApps; `gpt-6.2-sol`, `gpt-6.2-astra`, `gpt-6.1-terra`, `codex-auto-review` |
| Antigravity | `agy --model <id> --mode auto -i "<prompt>"` | Hydrogen, Neon, Carbon; interactive only; never its browser |
| OpenCode | `opencode run -m opencode-go/<model> "<prompt>"` | Has a 5-hour usage window |

## 5. A round

1. **The user asks:** "undercrew -eco <task or topic>".
2. **Triage (cheap):** read the topic's notes and `git status`, split the task into steps and give each a level. While Team has quota, Team does this.
3. **Dispatch table to the user:** step, hand, model, level, what it depends on, what runs in parallel. **The user approves the round; a new round needs a new approval.**
4. **Prompts:** an index per round and one self-contained file per step: where, context already summarised, what to do, contract, how to verify, common rules, report path. Skeleton, rules block and contract template: [references/prompt-kit.md](references/prompt-kit.md).
5. **Launch:** one tab per hand. If two hands write code, each gets its own worktree or files that never overlap.
6. **Reports:** each hand writes a short one (what it did, files, verification with the real result, what it did not test, risks). Reports are evidence, not truth.
7. **Verify** by level (table above). Check claims against the code; a wrong claim goes into the next prompt as an explicit correction.
8. **Close:** update the plan, the checklists and the risks; give the user the essentials and the next decision.

**Contract between hands.** When the App depends on the API (or any two hands depend on one interface), fix the contract in a file both prompts point to: route, request, response, errors. Then they run in parallel and neither waits. Nobody changes it; a hand that cannot comply says so in its report. Adjust it only through the Foreman, and note the revision in the contract itself.

**Foreman spend.** Do not read big files; if exploring is needed, a hand does it and leaves a summary in the reports folder. Share context once: when several hands need the same thing, one step summarises it and the rest read the summary. No optional rounds and no re-reviews the user did not ask for. Keep reports short.

## 6. Closing a round with a Team session

A single Team session can run a whole round on its own, with its Undercrew subagents (Cistern seeds the lab, Rivet fixes, Gauge reviews, Neon walks through the result, Lantern maps). It is the cheapest way to spend the Team tank and keeps the Foreman out of the loop. The prompt for that session is a **round lead** prompt: ordered steps, a subagent and model per step, the rules block copied into every subagent prompt, a report with the diff stat and proposed commit messages, and no commits. Template: [references/prompt-kit.md](references/prompt-kit.md). Rules for it:

- The lead launches only its own subagents, never other consoles.
- Gauge's mandatory fixes are applied in at most 2 passes; optional ones go to the report.
- Everything foreseeable is decided in the prompt, so the lead never stops to ask (section 7).

## 7. Blockers: never leave a hand waiting in silence

A hand stuck on a question wastes its time and the user's; one round sat idle for 50 minutes on a password prompt nobody noticed.

- **Pre-authorize what is foreseeable** in the prompt: where credentials are read from (in memory, never printed), what to do on doubt ("choose the most conservative option and write it in the report"), which ports and folders are fair game.
- **Monitor every hand.** When you launch a Team session, start the `Monitor` tool with `scripts/watch-hand.ps1`: it watches the session transcript and prints a line when it has not moved for several minutes while no report exists. For Codex, Antigravity and OpenCode, watch the report file and read the tab. Usage: [references/blockers.md](references/blockers.md).
- **When it fires,** read the tab and tell the user at once what the hand is asking, with a link to the tab.
- **An answer that belongs to the user** (an authorization, a trust dialog for Claude Code) is not typed by the Foreman in the hand's tab: say where it is and let the user send it.

## 8. Practical limits

- **Tabs:** close the finished ones; at most 6 open at once.
- **Worktrees:** always with an absolute path. `git -C <repo> worktree add <relative>` resolves the path from `<repo>`, so it lands inside the repo. Create the worktree before the prompt and write its absolute path in it.
- **Browsers:** no Chromium, Chrome or Edge automation, headless or not, and no IDE browser from a hand. Automated launches log failed sign-ins and the machine's policy locks the Windows account. Visual checks use only WebKit (through the project's launcher) or the built-in browser; hands put visual items on a "to review by hand" list.
- **Folder trust:** Claude Code's trust dialog is the user's to answer, so launch it from an already trusted folder and use absolute paths. For Antigravity, the Foreman may accept its trust dialog only where the user has authorized it (see section 9).
- **Commits:** only Claude Team with Ledger commits, and only if the prompt asks, after the Foreman reviewed. Codex cannot commit; its worktree changes are committed by Ledger or the Foreman. **Nobody pushes** without the user saying so.
- **Processes:** never kill what you did not start; the user's own ports stay untouched. Start lab servers on free ports and stop only your own.
- **No traces:** repos get no attribution trailers, no "generated with" lines, no notes or agent files.

## 9. Local settings

These values belong to one machine and one user. Keep them in the user's notes or memory and ask once; do not treat the examples as rules.

| Setting | Meaning | Example |
|---|---|---|
| Topic notes root | Where prompts, reports and plans live, outside the repos | `~/Documents/GitHub/md/<NN-topic>/` |
| Worktree root | Where worktrees are created, absolute | `~/Documents/GitHub/_wt/` |
| Trusted launch folder | A folder Claude Code already trusts, used as the cwd of Team tabs | `~/Documents/GitHub` |
| Codex binary | Used by `launch-codex.ps1`; or set `CODEX_BIN` | `%LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe` |
| Antigravity permission skip | Whether the user allows `--dangerously-skip-permissions` for it | yes, with a prompt that forbids its browser |
| Antigravity trust dialog | Whether the Foreman may accept it | yes |
| Forbidden hosts and databases | Written into the rules block of every prompt | production and shared database ranges |
| Reserved ports | Ports of the user's own processes | the user's dev ports |
| Lab credentials source | File a script reads in memory | the lab access notes |
| Browser launcher | The one allowed way to capture pages | the project's WebKit launcher |

Prompt and report folders: use the layout the topic already has. A fresh topic gets `prompts/ROUND-<N>-<date>.md`, `prompts/round-<N>/<STEP>-<topic>.md` and `reports/<STEP>-<topic>-<date>.md`.

## 10. When a hand runs out of quota

- OpenCode: to Claude Team on sonnet (or a `*-free` model for something trivial).
- Antigravity: to Claude Team with Neon on sonnet, or to Claude Sonnet or Opus inside Antigravity, which has a separate quota.
- Codex: to Claude Team on sonnet, or to Antigravity if it is UI.
- Claude Team: to the Foreman, only for N3, and tell the user the cost first.

## 11. Lessons from real rounds

How a full topic went (map, mockups, contract, parallel build, Team closing, redesign, rebuild) and what each surprise taught: [references/lessons.md](references/lessons.md). Read it before planning a topic of more than two rounds.
