<div align="center">

# claude-config

**Home of the Undercrew and the Brood: the agents, the shared skills and the rules they work by.**

Every machine reads from here. Every change lands here.

[![CI](https://github.com/LittlePitza/claude-config/actions/workflows/ci.yml/badge.svg)](https://github.com/LittlePitza/claude-config/actions/workflows/ci.yml)

</div>

---

## Contents

- [Overview](#overview)
- [The teams](#the-teams)
  - [Undercrew](#undercrew)
  - [Brood](#brood)
  - [Who takes what](#who-takes-what)
- [How it works](#how-it-works)
- [Getting started](#getting-started)
- [Daily workflow](#daily-workflow)
- [Working with the teams](#working-with-the-teams)
- [Eco mode](#eco-mode)
- [Crew mode](#crew-mode)
- [Setting up a new machine](#setting-up-a-new-machine)
- [Git conventions](#git-conventions)
- [Code standards](#code-standards)
- [Quality gates](#quality-gates)
- [Adding an agent or a skill](#adding-an-agent-or-a-skill)
- [Repository layout](#repository-layout)
- [Uninstall](#uninstall)

---

## Overview

This repository is the single source of truth for two development teams and the knowledge they share.

- **Agents** (`agents/`) are team members. Each one has a role, a personality, a model size and a set of rules.
- **Skills** (`skills/`) are shared knowledge: project maps, review checklists, design systems and the Git rulebook.
- **The Foreman** is the main session. It does most of the work itself with the shared skills, and delegates only when the context gains from it: Lantern to explore, independent parallel work bound by a contract, and a fresh review at the end (Gauge, Deadbolt, Cistern). Its rules live in [`docs/foreman/CLAUDE.md`](docs/foreman/CLAUDE.md). Team members never talk to each other; every hand-off goes through the Foreman. The one exception: the leads (Keystone, Xenon) launch the juniors (Spark, Lantern) directly.
- **Evals** (`evals/`) measure every change to how the crew works: three real tasks, before and after.

Members report in Mexican Spanish. Code, commits and documentation are always in English.

---

## The teams

### Undercrew

> Workshop people from the pipes and the smog of the Undercity. They fix things with what's at hand and leave them running.

The general-purpose team, for any project except `dragon-bg`.

| Member | Role | Model | Access |
|---|---|---|---|
| **Keystone** | Lead for complex work: holds the task end to end, decides, launches juniors directly and proposes a dispatch plan for specialists that the user approves. **User-invoked only**. | Fable | Read-only + web, launches juniors only |
| **Vane** | Architect and dispatcher. Options, trade-offs and phased plans; picks the member, model and effort for each step to save tokens. Never implements. | Opus | Read-only + web |
| **Rivet** | Developer. Features, endpoints, screens, integrations, refactors. | Sonnet | Full |
| **Ferret** | Bug hunter. Reproduce, isolate, root cause, minimal fix with proof. | Opus | Full |
| **Cistern** | Databases. Modelling, SQL, indexes, migrations, transactions. | Opus | Full, never writes to real databases |
| **Gauge** | Quality. Verdict ✅ / ⚠️ / ❌ and findings 🔴 🟠 🟢. | Opus | Read-only |
| **Neon** | Frontend and UX/UI. Screens, accessibility, browser checks. | Sonnet | Full |
| **Xenon** | Design lead and UX/UI expert on the strongest model: triages, designs and reviews; Neon builds from its handoff once the user approves. **User-invoked only**. | Fable | Full, launches juniors only |
| **Deadbolt** | Defensive security. Risk, location and fix; never how to exploit. | Opus | Read-only |
| **Ledger** | Git. Atomic commits, branches, conflicts, PR descriptions, history. | Sonnet | Full, pushes only with approval |
| **Lantern** | Scout. Maps an existing module end to end before anyone works on it, in a fixed format so parallel scouts can be merged. | Sonnet | Read-only |
| **Chalk** | Teacher. Keeps a learning logbook while the work happens: what changed, why, how it works, exercises. | Sonnet | Writes only the logbook, outside repos |
| **Spark** | Junior. Mechanical, bounded tasks; escalates everything else. | Sonnet | Full |
| **Plumb** | Tests. Finds what a change leaves untested, writes the tests in the house runner, turns every fixed bug into a regression test. | Sonnet | Full, tests only |
| **Tripwire** | Silent failures. Sweeps a module for swallowed errors, lying fallbacks, lost context and half-done writes. | Sonnet | Read-only |
| **Bellows** | Performance. Measures first, finds where time and memory go in Node, React, the bundle or the network; SQL stays with Cistern. | Sonnet | Read-only + browser |
| **Solder** | Build fixer. Broken builds, installs, type and lint errors, with the smallest diff and never by weakening a config. | Sonnet | Full |
| **Stencil** | Repository docs. README, setup, environment variables, API reference, changelog; every claim checked against the code. | Sonnet | Full, docs only |
| **Turnstile** | User testing. Builds a cast of personas (age, personality, tech skill, goal) who use the app in a lab without knowing the code, and consolidates what got hard, what they liked and what they would change. Never completes a payment. | Sonnet | Lab browser (WebKit) + notebook only |

**Leads and juniors.** Keystone and Xenon are leads: only the user invokes them, and they follow the `lead-protocol` skill. They launch the juniors (Spark, Lantern) themselves; a hook in their definition blocks any other launch. Every other member reaches the work through a dispatch plan the user approves and the Foreman launches. No other member can launch agents (`disallowedTools: Agent`).

### Brood

> The dragon's own. They guard one hoard: `LittlePitza/dragon-bg`, the platform of El Dragón Board Games Grill.

Dedicated to `dragon-bg` (Next.js 16, Prisma 7/MariaDB, Hostinger). They read the `dragon-bg`, `dragon-qa` and `dragon-ux` skills and commit their own work following `git-conventions`.

| Member | Name | Role | Model |
|---|---|---|---|
| **dragon** | Dragon | Tech lead. Backend, data, schema, auth, deploys. | Opus |
| **dragon-ux** | Scale | Frontend, UX/UI, accessibility, Lighthouse. | Opus |
| **dragon-qa** | Claw | Review and code reduction. Proposes; applies only when asked. | Opus |
| **dragon-jr** | Hatchling | Copy, translations, typos, one test, running checks. | Sonnet |

### Who takes what

| The task is about… | Team | Member |
|---|---|---|
| Anything in `dragon-bg` | Brood | `dragon` routes it inside the team |
| Complex work across modules or repositories, when the user asks for it | Undercrew | Keystone leads, the user approves each round |
| Planning, architecture, "how should we build this?" | Undercrew | Vane |
| Building a feature or a screen | Undercrew | Rivet, Neon for the interface |
| A screen or flow that must be exceptional, when the user asks for it | Undercrew | Xenon designs and reviews, Neon builds |
| Something broken | Undercrew | Ferret |
| Queries, schema, migrations, performance of the database | Undercrew | Cistern |
| Reviewing a change before it ships | Undercrew | Gauge |
| Security review, hardening | Undercrew | Deadbolt |
| Commits, branches, conflicts, history, PRs | Undercrew | Ledger |
| Learning how an existing module works | Undercrew | Vane splits it, Lantern scouts each slice |
| Learning from the work as it happens | Undercrew | Chalk, after each finished step |
| Small mechanical fixes and lookups | Undercrew | Spark |
| Missing tests, regression tests for a fixed bug | Undercrew | Plumb |
| Errors that vanish, data left half-written | Undercrew | Tripwire sweeps, Rivet or Ferret fixes |
| A slow screen, endpoint or job | Undercrew | Bellows measures (Cistern for SQL), Rivet or Neon builds |
| The build, install or type check is broken | Undercrew | Solder |
| README, setup guide, API reference out of date | Undercrew | Stencil |
| "How would real customers live this screen?" | Undercrew | Turnstile tests with personas; Neon or Xenon fix |

These are the members to name when you want one. When the Foreman delegates, it announces the team and the member: *"Undercrew → Vane plans, Rivet builds, Gauge reviews, Ledger commits."*

---

## How it works

Agents and skills are read from `~/.claude/agents/` and `~/.claude/skills/`. The installer does not copy anything: it links those folders to this repository (junctions on Windows, symlinks on macOS and Linux).

```
~/.claude/agents                  ──►  ~/repos/claude-config/agents
~/.claude/skills/<each skill>     ──►  ~/repos/claude-config/skills/<each skill>
```

So every edit, whether you make it or a team member records something new in a skill, shows up in `git status` here. Review it, commit it, push it, and every other machine gets it with `git pull`.

Other folders already in `~/.claude/skills/` are left alone: only the skills that exist in this repository are linked.

---

## Getting started

**Requirements:** Git, access to the `LittlePitza` GitHub account, Node.js (for the validator) and the `claude` CLI.

**Windows (PowerShell)**

```powershell
git clone https://LittlePitza@github.com/LittlePitza/claude-config.git "$HOME\repos\claude-config"
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\install.ps1"
```

**macOS / Linux**

```bash
git clone https://LittlePitza@github.com/LittlePitza/claude-config.git ~/repos/claude-config
bash ~/repos/claude-config/scripts/install.sh
```

The account name in the URL makes Git use `LittlePitza` even when another account is active. The first clone may ask you to sign in through the browser.

The installer:
1. Moves any existing `~/.claude/agents` folder, or a skill folder with the same name, to `~/.claude/backups/claude-config-<timestamp>/`. Nothing is deleted.
2. Links the agents folder and each skill.
3. Enables the commit-message hook for this repository.

It is safe to run again: links that are already correct are left as they are. Run it again whenever a new skill is added.

**The Foreman's rules.** Add this line to `~/.claude/CLAUDE.md` (create the file if it does not exist) so every session loads them:

```
@~/repos/claude-config/docs/foreman/CLAUDE.md
```

Since Claude Code 2.1.348, saved memories are context, not strict instructions, so rules that must hold go here or in the guard hook, not in `docs/foreman-memory/`.

**Verify:** open a new session and run `/agents`, or ask which agents are available.

> The Brood expects `dragon-bg` at `~/repos/dragon-bg`. Clone it there, or adjust the path in `agents/dragon.md` and `skills/dragon-bg/SKILL.md`.

---

## Daily workflow

| I want to… | Command |
|---|---|
| Get changes made on another machine | `git -C ~/repos/claude-config pull` |
| See what changed here (by me or a team member) | `git -C ~/repos/claude-config status` and `diff` |
| Check everything before committing | `node scripts/validate.mjs --commits` |
| Share a change | commit and `git push` from `~/repos/claude-config` |
| Pick up a new skill after pulling | run the installer again |

Read the diff before every push: team members can write into their skills, and no secret may ever land here.

---

## Working with the teams

Ask normally: the Foreman does the work itself and brings in a member only for exploring, independent parallel work or a final review. Write what done looks like in the request, or let the Foreman propose it; for long or unattended work, start it with `/goal` and that criterion.

```
Review PR #18 in dragon-bg                      → Brood · dragon-qa
Why does the users module crash on save?       → Undercrew · ferret
```

Name a member when you want someone specific:

```
Have Deadbolt review the login flow before the release.
```

Chain members only when you want that split; for most tasks one session that builds and one review at the end costs less:

```
Vane plans how to harden the permissions, Rivet implements it, Gauge reviews it and Ledger prepares the commits.
```

Run members in parallel:

```
Deadbolt reviews the API while Neon reviews the frontend.
```

Good to know:
- Each member starts fresh on every task: it knows its own file, its skills and what the Foreman tells it.
- Reports go to the Foreman, which summarizes them. Ask for the full report when you want it word for word.
- Nobody pushes, merges, deploys or touches production or real databases without your explicit approval.

---

## Eco mode

Say **"undercrew -eco ..."** or **"modo eco"** and the Foreman stops executing: it tiers the work (N0-N3), shows a dispatch table for your approval, writes self-contained prompts and launches one Terminal tab per hand, then verifies. The hands are Claude Team (the company account, with the Undercrew as subagents), Codex, Antigravity and OpenCode Go. Without the phrase, everything works as above.

| Rank | Hand | Takes |
|---|---|---|
| 1 | Claude Pro, the Foreman | Orchestration only: decide, launch, last look |
| 2 | Claude Team | Critical work (N3), and what the Foreman would do while its quota lasts: the Team tank empties first |
| 3 | Codex | Bounded code in a worktree, cross review |
| 4 | Antigravity | UI (Hydrogen, Neon, Carbon) |
| 5 | OpenCode Go | Mechanical work, within its 5-hour window |

The playbook is the [`undercrew-eco`](skills/undercrew-eco/SKILL.md) skill: routing, launch commands, prompt kit, blocker monitoring and the lessons of a real topic. Two scripts support it: `scripts/launch-codex.ps1` (Codex headless with the MXC sandbox, optional write access to one folder) and `scripts/watch-hand.ps1` (alerts when a Team session stalls).

---

## Crew mode

Say **"undercrew -crew ..."** and three plans work as one crew, with the Foreman inside the work: it splits the task, launches the hands in parallel, builds and reviews its own share meanwhile, has every result cross-reviewed by a different model family, integrates and commits. Trust decides who owns the critical work and how deep each review goes.

| Trust | Member | Plan | Takes |
|---|---|---|---|
| 1 | The Foreman and its Undercrew subagents | Claude Max | Design, contracts, critical steps (auth, permissions, SQL that writes, migrations, data), integration, verification, commits |
| 2 | Antigravity | Gemini AI Pro | Interfaces, mockups, second opinions; its Claude models are the overflow for Claude-quality work on the Gemini quota |
| 3 | Codex | ChatGPT | Bounded code in a worktree, tests, mechanical batches, read-only cross-review; reviewed the most |
| - | Claude Team | company | Only when the user names it |

Nothing passes below 8.5/10 from two reviewers of different families. Eco mode stays as it was, for rounds where the Foreman only orchestrates. The playbook is the [`undercrew-crew`](skills/undercrew-crew/SKILL.md) skill, with its prompt changes and quota tanks under `references/`. It reuses eco mode's launchers and prompt kit; `scripts/watch-hand.ps1` without `-PromptName` watches a Codex or Antigravity report.

---

## Setting up a new machine

[`docs/INSTALL-ENVIRONMENT.md`](docs/INSTALL-ENVIRONMENT.md) rebuilds the whole eco mode environment on a new Windows machine, step by step: base tools, this repository and its junctions, Claude Code (Pro as Foreman, Team as a hand), Codex with its sandbox troubleshooting, Antigravity, OpenCode 2.x with OpenCode Go, WebKit for captures and the Foreman's rules. Every tool has a smoke command with its expected output; anything not run on a clean machine is tagged **unverified**.

| Script | What it does |
|---|---|
| `scripts/check-environment.ps1` | Read-only health check: versions, paths, signed-in yes/no (no secret printed), the Codex sandbox, the browser plugins off. Prints a ✓ / ! / ✗ table with the suggested fix; `-Smoke` adds two free smoke tests |
| `scripts/apply-codex-config.ps1` | Writes only the Codex keys eco mode needs (MXC sandbox, browser plugins off), after a backup; safe to run again; `-DryRun` previews |

The Foreman's standing preferences travel as the clean memory extract in [`docs/foreman-memory/`](docs/foreman-memory/README.md): method only, never the company data that sits beside it in the original memory.

---

## Git conventions

The full rulebook lives in [`skills/git-conventions/SKILL.md`](skills/git-conventions/SKILL.md) and applies to every repository the teams touch. Ledger owns it. The short version:

- **The repository's own convention wins.** The defaults below apply only where none exists.
- **Branches:** `<type>/<short-kebab-summary>` from a freshly fetched base; never commit straight to `main`.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/): `type(scope): subject`, imperative, 72 characters max, one logical change per commit.
- **Staging:** read the diff, stage explicit paths, never stage secrets or noise.
- **History:** no force-push to shared branches, no skipped hooks; fix pushed mistakes with `git revert`.
- **Pushing:** only with explicit approval, every time.
- **No attribution trailers** and no "generated with" lines, anywhere.

In this repository the scope is the agent or skill being changed: `feat(ledger): ...`, `fix(dragon-bg): ...`, `docs(readme): ...`.

---

## Code standards

Everyone who writes or reviews code reads [`skills/code-standards/SKILL.md`](skills/code-standards/SKILL.md), so the whole crew builds the same way. Rivet, Neon, Xenon, Ferret, Cistern and Spark follow it; Gauge reviews against it; Vane plans with it; Chalk teaches it; Lantern reports where a house differs from it. The Brood uses it as a baseline under the `dragon-bg` skills. The short version:

- **Precedence:** the repository's own rules, then the closest sibling module, then these defaults.
- **Method:** understand, map the house, design in five lines, build in thin slices, self-review, prove.
- **Clean code:** one job per file and function, no magic values, guard clauses, no duplication (including inside the new files), and checkable readability rules: lines under 110 characters, `===`, named conditions, no private members of libraries.
- **Comments:** only what the code cannot say (the why, a contract, a mirror, a shortcut), one marker per file, in English; real examples in `references/comments.md` and `references/readability.md`.
- **Language:** new identifiers, comments, logs and tests in English; user-facing text in Spanish; house names only where a value really crosses that boundary.
- **Frontend:** `index.js` composes, hooks hold data and actions, pure helpers in `utils/`, page styles where the house keeps them, shared components untouched, every state designed.
- **Backend:** routes → controller → model, new features in their own files, allowlisted input, permission and access per action, guarded writes in transactions, parameters only.
- **Diffs:** minimal, no whole-file reformatting, line endings preserved, no noise.
- **Done** means the self-review questions were answered and the definition-of-done checklist passes, including a real failure-path check.

---

## Quality gates

| Gate | Where | What it checks |
|---|---|---|
| Commit-message hook | `.githooks/commit-msg`, enabled by the installer | Conventional Commits format, 72-character subject, no attribution trailers |
| Validator | `scripts/validate.mjs` | Agent and skill frontmatter: name matches the file, unique names, valid model and colour, non-empty description and body; commit history with `--commits` |
| CI | `.github/workflows/ci.yml` | Runs the validator over the whole history and a secret scan on every push and pull request |
| Dependency updates | `.github/dependabot.yml` | Monthly updates for the actions used in CI |
| Review | `.github/CODEOWNERS`, `.github/pull_request_template.md` | Owner review and a checklist on every pull request |
| Guard hook | `hooks/guard.mjs`, tests in `hooks/guard.test.mjs` | Enforces the machine rules in every session (see below) |
| Consistency | `.editorconfig`, `.gitattributes` | UTF-8, LF line endings (CRLF for PowerShell), final newline |
| History | `CHANGELOG.md` | Every notable change, in [Keep a Changelog](https://keepachangelog.com) format |

### The guard hook

Rules written in a prompt are advice; a hook is a lock. `hooks/guard.mjs` runs before every tool call of every session on the machine (the main session and every agent) and turns the standing rules into decisions:

| Decision | What |
|---|---|
| **Deny** | Launching or automating Chrome, Edge, Chromium or any Chromium-based browser (Playwright without WebKit, Puppeteer, Lighthouse); killing processes by name; `--no-verify` or `core.hooksPath` on git; `Co-Authored-By` or "Generated with" in a commit |
| **Ask** | Recursive deletes outside the temp folders, force pushes, `reset --hard`, `clean -f`, discarding all changes, deleting unmerged branches or stashes, `DROP`, `TRUNCATE`, `DELETE` without `WHERE`, `docker compose down -v`, publishing a package, editing an existing lint/format/type config or git hook, reading or editing a `.env` file |

It fails open: unknown input or an internal error lets the call through. It is not installed by the installer; register it once in `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|PowerShell|Read|Edit|Write|MultiEdit|NotebookEdit",
        "hooks": [{ "type": "command", "command": "node \"C:/Users/<you>/repos/claude-config/hooks/guard.mjs\"" }]
      }
    ]
  }
}
```

Run its tests after any change: `node --test hooks/guard.test.mjs`.

---

## Adding an agent or a skill

**Agent:** create `agents/<name>.md`.

```markdown
---
name: lowercase-name               # must match the file name
description: What it does and when to use it. The Foreman routes work by reading this.
tools: Read, Grep, Glob, Bash      # optional; omit for full access, limit it for read-only roles
disallowedTools: Agent             # when tools is omitted: only leads launch agents
model: sonnet                      # haiku | sonnet | opus | fable | inherit
effort: medium                     # optional; low | medium | high | xhigh | max
color: blue                        # red | blue | green | yellow | purple | orange | pink | cyan
---
Identity, craft, rules, who it hands work to, and the report format.
```

Give it a team: the Undercrew shared block (or the Brood one), so it knows how hand-offs, Git and secrets work.

**Skill:** create `skills/<name>/SKILL.md` with `name` (matching the folder) and `description` in the frontmatter, then run the installer again to link it.

Then validate, add a `CHANGELOG.md` entry under `Unreleased`, and commit following [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Repository layout

```
claude-config/
├── agents/                   team members, one file each
│   ├── keystone.md  vane.md  rivet.md  ferret.md  cistern.md  gauge.md
│   ├── neon.md  xenon.md  deadbolt.md  ledger.md  lantern.md  chalk.md  spark.md
│   ├── plumb.md  tripwire.md  bellows.md  solder.md  stencil.md  turnstile.md   Undercrew
│   └── dragon.md  dragon-ux.md  dragon-qa.md  dragon-jr.md Brood
├── skills/
│   ├── git-conventions/      the Git rulebook for every repository
│   ├── code-standards/       how every member writes and reviews code
│   ├── review-checklists/    what to look for per stack: JS/Node, React, NestJS, PHP, security, errors, performance, tests
│   ├── change-impact/        impact analysis before cross-module work and the scope check after it
│   ├── lead-protocol/        how a lead triages, dispatches and gets approval
│   ├── undercrew-eco/        eco mode: how the Foreman orchestrates console tools
│   ├── undercrew-crew/       crew mode: Claude Max, Antigravity and Codex as one crew, the Foreman works too
│   ├── helpdesk-db/          Helpdesk databases, verified permissions, script rules
│   ├── dragon-bg/            map, rules and pitfalls of dragon-bg
│   ├── dragon-qa/            review checklist, severity scale, reduction playbook
│   └── dragon-ux/            design systems, accessibility, local testing
├── hooks/
│   ├── guard.mjs             PreToolUse guard that enforces the machine rules
│   └── guard.test.mjs        its tests (node --test)
├── scripts/
│   ├── install.ps1           Windows installer
│   ├── install.sh            macOS / Linux installer
│   ├── validate.mjs          repository validator
│   ├── launch-codex.ps1      eco mode: Codex headless on one folder (Windows)
│   ├── watch-hand.ps1        eco and crew modes: alerts when a hand stalls or its report is late (Windows)
│   ├── check-environment.ps1 read-only health check of the whole environment (Windows)
│   └── apply-codex-config.ps1  writes the Codex keys eco mode needs, with a backup (Windows)
├── docs/
│   ├── INSTALL-ENVIRONMENT.md  step-by-step setup of a new machine
│   ├── foreman/CLAUDE.md     the Foreman's way of working, imported from ~/.claude/CLAUDE.md
│   ├── foreman-memory/       clean extract of the Foreman's standing preferences
│   └── reference/webkit.cjs  the only browser launcher allowed for automated checks
├── evals/                    how to measure a change to the crew: method and templates
├── .githooks/commit-msg      commit-message rules
├── .github/                  CI, Dependabot, CODEOWNERS, PR template
├── CHANGELOG.md
└── CONTRIBUTING.md
```

---

## Uninstall

Remove only the links; the repository and your backups stay intact. Never use a recursive delete on a link: on some PowerShell versions it deletes the repository's contents.

**Windows**

```powershell
(Get-Item "$HOME\.claude\agents").Delete()
Get-ChildItem "$HOME\repos\claude-config\skills" -Directory | ForEach-Object { (Get-Item "$HOME\.claude\skills\$($_.Name)").Delete() }
```

**macOS / Linux**

```bash
rm ~/.claude/agents
for d in ~/repos/claude-config/skills/*/; do rm ~/.claude/skills/"$(basename "$d")"; done
```

---

<div align="center">
<sub>Private repository. All rights reserved.</sub>
</div>
