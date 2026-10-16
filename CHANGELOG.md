# Changelog

All notable changes to this repository are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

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
