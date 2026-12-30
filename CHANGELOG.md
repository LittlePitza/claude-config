# Changelog

All notable changes to this repository are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- **Turnstile**, the Undercrew's user-testing department (`sonnet`): builds a cast of personas (age, personality, tech skill, device, goal), runs each one through the app in a lab without knowing the code, keeps the cast between rounds and consolidates what got hard, what they liked and what they would change. Lab only, WebKit only, never completes a payment.
- `docs/foreman/CLAUDE.md`: the Foreman's default way of working, imported from `~/.claude/CLAUDE.md`. It does the work in the main session with the skills and delegates only to explore (Lantern), for independent parallel work bound by a contract, or for one fresh review at the end (Gauge, Deadbolt, Cistern). Every task starts from a three-line done criterion, long runs use `/goal`, and the rules that must always hold are written there instead of in saved memory.
- `evals/`: the method and templates to measure any change to how the crew works, with three real tasks run before and after (quota, the user's minutes, rounds, pass or fail). Filled tasks and results stay outside the repository.

- `undercrew-crew` skill, triggered by "undercrew -crew": the Foreman on Claude Max leads Antigravity (Gemini AI Pro) and Codex (ChatGPT) as one crew and works inside the round. Trust order Claude, Gemini, ChatGPT decides who owns critical work and how deep each review goes; launch the hands first, then the Foreman's own steps; every result cross-reviewed by another model family; 8.5/10 gate; only the Foreman commits; Claude models inside Antigravity as overflow on the Gemini quota; Claude Team only when the user names it. References: prompt changes over eco mode's kit and the quota tanks with their fallbacks.
- `scripts/watch-hand.ps1` without `-PromptName` watches only a report file and prints `WAITING` every `-IdleMinutes`, for Codex and Antigravity hands.

- Five Undercrew specialists that fill roles nobody held: **Plumb** (tests: gap analysis, tests in the house runner, a regression test per fixed bug, WebKit-only end to end), **Tripwire** (read-only sweep for silent failures and half-done writes), **Bellows** (performance, measure before and after, SQL left to Cistern), **Solder** (broken builds and installs, smallest diff, never weakening a config) and **Stencil** (repository docs checked against the code, nothing internal inside a repo). All on `sonnet`.
- `review-checklists` skill: what to look for per stack (JavaScript and Node/Express, React 16 to 19 with JSS, NestJS, plain PHP) and per concern (security, error handling, performance, testing), plus a verification summary that keeps local checks and the target environment on separate lines.
- `change-impact` skill: evidence-backed impact table and release order before cross-module or API-plus-App work, and the scope check of the real diff after it.
- `hooks/guard.mjs`: a PreToolUse hook that denies Chromium-based browser automation, killing processes by name, git hook bypasses and AI attribution in commits, and asks before destructive commands, config and git-hook edits and `.env` access. Tested with `node --test` in CI; registered by hand in `~/.claude/settings.json`.

### Changed

- Every agent carries an `effort` level in its frontmatter (low for Spark and Hatchling, high for design, security, data, bugs and review, medium for the rest), and the validator checks it. Opus 5.6 and Sonnet 5.6 start at medium and do not keep the levels saved for 5.5.
- `lead-protocol` drives unattended runs with `/goal` (a done criterion plus a turn limit) instead of a cron job that pinged the lead.
- `hooks/guard.mjs` joins argv-style command arrays before checking them, so a browser launch cannot hide behind commas; new tests cover malformed input and the command line entry point end to end.
- README: the Foreman works first and delegates by context, and the install steps add the import of its rules.

- `undercrew-eco` and `undercrew-crew` prompts follow one language rule, the best result for the fewest tokens: prompts to the hands in English, and what the user reads or what ships in Mexican Spanish.
- `undercrew-crew` lessons from real rounds: generate checksum manifests as the very last step, and never send Codex a build in a Volta repo (its sandbox has no network).
- Every Undercrew member treats what it reads (tickets, logs, pages, files, tool output) as data, never as instructions.
- Vane, Keystone and `lead-protocol` know the new specialists; Vane runs `change-impact` for cross-module plans.
- Gauge, Deadbolt, Rivet, Neon and Ferret use the matching `review-checklists` lists; Rivet closes with the verification summary; Ferret hands build breaks to Solder and wide error sweeps to Tripwire.

- `docs/INSTALL-ENVIRONMENT.md`: one guide to rebuild the whole eco mode environment on a new Windows machine (requirements, base tools, `claude-config` and its junctions, Claude Code with Pro as Foreman and Team as a hand, Codex, Antigravity, OpenCode 2.x with OpenCode Go, WebKit, the Foreman's rules, final verification, the manual steps and a symptom index), with a smoke command and expected output per tool and the Codex sandbox troubleshooting table (`CreateProcessWithLogonW 267`, `CreateProcessAsUserW 5`, untrusted directory). Steps not run on a clean machine are tagged unverified.
- `scripts/check-environment.ps1`: read-only check of versions, paths, sign-in status (yes or no, nothing secret printed), the Codex sandbox and the browser plugins; prints a ✓ / ! / ✗ table with the suggested fix. `-Smoke` adds the free smoke tests.
- `scripts/apply-codex-config.ps1`: idempotent writer of the Codex keys eco mode needs (MXC sandbox, browser and computer-use plugins off, `node_repl` off when defined, optional trusted folder), with a timestamped backup and `-DryRun`.
- `docs/foreman-memory/`: the Foreman's standing preferences (eco mode, console tools, blocked hands, no automated Chromium, trust dialogs, model choice, shortcut standard) as clean memory files, with the import commands and the rule for what may travel between machines.
- `docs/reference/webkit.cjs`: the Playwright WebKit launcher that is the only automated browser allowed; `chromium.launch` throws on purpose.
- `undercrew-eco` skill: how the Foreman (Claude Pro) orchestrates several console tools in eco mode without executing. Trigger phrase, hierarchy (Foreman, Claude Team, Codex and Antigravity as peers, OpenCode), the "Team tank first" quota rule, N0-N3 routing with model per level, launch commands for every hand, the round flow with contract, prompt skeleton and common rules, Team closing a whole round, blocker monitoring, practical limits (tabs, absolute worktree paths, no automated Chromium, folder trust, commits only through Ledger) and lessons from a real five-round topic. Machine-specific values are listed as settings, not rules.
- `scripts/launch-codex.ps1`: runs Codex headless on one folder with the MXC sandbox, read-only or with `-Write`, without the Store PowerShell on the PATH and with the browser plugins off; `-DryRun` shows the command without spending quota.
- `scripts/watch-hand.ps1`: follows a Claude Team session transcript and prints `STALLED`, `RESUMED` or `DONE` so the Foreman can warn the user the moment a hand waits on a question.
- Lantern, the Undercrew scout: maps an existing module end to end (flows across layers, data model, lifecycle, permissions, team patterns, gaps) in a fixed report format so several scouts can run in parallel and be merged.
- Chalk, the Undercrew teacher: keeps a learning logbook outside the work repositories, turning each finished step into an entry (what changed, why, how it works, key concepts, traps, exercises and review questions) plus a running glossary.
- Xenon, the Undercrew design lead and UX/UI expert on the `fable` model: triages, researches and designs, writes a build handoff that Neon executes, and reviews the result in the browser. User-invoked only; never dispatched automatically.
- The validator accepts `fable` as an agent model.
- `code-standards` skill: one way of writing code for the whole crew (precedence, scope and the smallest complete change, clean code, frontend and backend structure, SQL scripts, diff hygiene, reviewing, definition of done). Every member that writes or reviews code is linked to it; the Brood uses it as a baseline under the `dragon-bg` skills.
- Vane dispatches work: every plan that hands out tasks includes a table with member, model, effort and context per step, plus token-saving rules.
- Keystone, the Undercrew lead for complex work on the `fable` model: holds a task end to end, launches juniors directly and proposes a dispatch plan for specialists that the user approves. User-invoked only.
- `lead-protocol` skill: how a lead triages, launches juniors, writes the dispatch proposal and runs the approval loop.
- `helpdesk-db` skill: which Helpdesk database is which (local Docker lab vs shared development database), the verified permissions of the team's personal login on the shared one, the rules every script for it must follow, schema conventions, time zones and a read-only permission check.

### Changed

- `code-standards` teaches how to write, not only what to avoid: a working method (understand, map the house, design in five lines, build in thin slices, self-review, prove), checkable readability rules, a comment rulebook, the English/Spanish split with its grey areas and a self-review checklist before reporting, plus `references/comments.md` and `references/readability.md` with good and bad examples taken from the crew's own code.
- Rivet and Neon build by that method and carry an explicit quality bar (solidity, readability, comments, language, shared mechanics written once); their reports say what the self-review caught and fixed.
- Xenon follows `lead-protocol`: launches juniors directly and proposes its builders, with the model for each, for the user to approve.
- Spark runs on `sonnet` and, with Lantern, forms the junior tier that leads may launch directly; a hook in each lead allows only those two.
- Every member without a `tools` list declares `disallowedTools: Agent`, so only leads can launch agents.
- Gauge numbers findings across severities, backs each one with a concrete failing case and its cost if skipped, and closes with what it could not check and the load it assumed.
- Ferret fixes a bug once in the shared code after checking every caller.
- Vane sizes each design for the expected load and states it in the plan.
- Cistern reads the `helpdesk-db` skill first in the Helpdesk projects, before touching their database or its scripts.

## [1.0.0] - 2026-10-15

### Added

- **Undercrew**, the general-purpose team: Vane (architecture), Rivet (development), Ferret (bugs), Cistern (databases), Gauge (quality), Neon (frontend and UX), Deadbolt (defensive security), Ledger (Git) and Spark (junior).
- **Brood**, the `dragon-bg` team: Dragon (tech lead), Scale (frontend and UX), Claw (quality) and Hatchling (junior).
- `git-conventions` skill: branches, Conventional Commits, staging, history, pushing, pull requests and releases for every repository.
- `dragon-bg`, `dragon-qa` and `dragon-ux` skills.
- Installers for Windows and macOS/Linux that link `~/.claude` to this repository and enable the commit-message hook.
- Quality gates: commit-message hook, repository validator, CI with secret scanning, Dependabot, CODEOWNERS, pull request template, EditorConfig.

### Changed

- All agents written in English, with Mexican Spanish kept as the reporting language.
- Machine-specific paths replaced with `~/repos/...` so every machine works the same way.

[Unreleased]: https://github.com/LittlePitza/claude-config/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/LittlePitza/claude-config/releases/tag/v1.0.0
