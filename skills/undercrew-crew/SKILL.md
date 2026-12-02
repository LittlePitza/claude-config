---
name: undercrew-crew
description: Crew mode, the way the Foreman (Claude on the Max plan) leads Claude, Antigravity (Gemini AI Pro) and Codex (ChatGPT) as one team and works inside the round itself - splits the task, launches the hands in parallel, builds and reviews its own share meanwhile, cross-reviews every result with a different model family and integrates. Use when the user says "undercrew -crew". Not the default, and not eco mode (in "undercrew -eco" the Foreman only orchestrates).
---

# Undercrew crew mode

Three plans work as one crew. The Foreman is **Claude on the Max plan**: it orchestrates **and** works. While the hands build in parallel, the Foreman builds or reviews its own share, then cross-reviews and integrates. The goal is the most work per unit of every plan's quota, with code that holds up: sound architecture, house patterns, tests and a review from a second model family.

## 0. Who reads this

- **The Foreman.** Everything below is its playbook.
- **A hand does not.** A prompt that says "you are a hand of a crew round" means: do only your step, never route work to other tools, ignore the rest of this skill.

## 1. Trigger and the three ways of working

| The user says | Mode | The Foreman |
|---|---|---|
| nothing special | normal | Works with its Undercrew subagents inside Claude only |
| **"undercrew -crew ..."** | **crew** (this skill) | Orchestrates the three plans **and** takes steps itself |
| "undercrew -eco ..." | eco (`undercrew-eco` skill) | Only orchestrates, launches, reviews results and talks to the user; never builds |

Crew mode lasts until the user drops it. Claude Team (the company plan) joins **only when the user names it** in that request ("con Team"); then it takes the place eco mode gives it.

## 2. The crew

The user's trust order, from most to least: **Claude, then Gemini, then ChatGPT**. Trust decides who owns the critical work and how hard each result is reviewed: the less trusted the author, the deeper the review.

| # | Member | Plan | How it runs | Owns |
|---|---|---|---|---|
| 1 | **Foreman** (this session) and its Undercrew subagents | Claude Max | Here, plus `Agent` subagents (Rivet, Cistern, Ferret, Gauge, Deadbolt, Plumb, Tripwire...) | Triage, design, contracts, critical steps (auth, permissions, SQL that writes, migrations, data, API+App wiring), integration, final verification, commits |
| 2 | **Antigravity** | Gemini AI Pro | `agy` in a Terminal tab | Gemini models: interfaces, mockups, screens with a contract, long UI flows, second-opinion reviews. **Claude models inside Antigravity** (Opus and Sonnet) draw on the Gemini plan's quota, not the Foreman's: the overflow for Claude-quality work |
| 3 | **Codex** | ChatGPT (Team/Business, whatever account the CLI holds) | `launch-codex.ps1` in a Terminal tab, headless | Bounded code in a worktree (logic, endpoints with a contract, tests, refactors), mechanical batches, read-only cross-review |
| - | Claude Team | company plan | `claude` in a tab | Only when the user names it |

How to launch each one: `~/.claude/skills/undercrew-eco/references/launchers.md` (same commands; the OpenCode section does not apply here).

## 3. Routing

Pick the builder by the kind of step, then the reviewer from **another family**. When in doubt between two members, take the more trusted one.

| Step | Builds | Reviews (another family) | Then |
|---|---|---|---|
| Design, architecture, a path to choose | Foreman (Vane as a subagent if big) | Codex read-only or Gemini Carbon as a second opinion, only on real trade-offs | The user decides |
| Contract between two sides | Foreman | - | Both hands' prompts point to it |
| **Critical**: auth, permissions, SQL that writes, migrations, data, a bug with no clear cause, git | Foreman or its subagents on `opus` (Rivet, Cistern, Ferret) | Codex read-only, graded | Gauge, Deadbolt for security |
| Interface: a screen, components, styles, mockups | Antigravity, Gemini Hydrogen (one screen with a contract), Neon (several files), Carbon (redesigns and long flows) | Codex read-only for logic and states; the Foreman checks the captures | Gauge with zoom against the reference |
| Logic with a contract: an endpoint, a service, a refactor | Codex `-Write` in its own worktree | Gauge (Claude), and Gemini for a second opinion when the change is large | Plumb if tests are missing |
| Tests for existing code | Codex `-Write` | Plumb (Claude) checks the tests can fail | - |
| Mechanical batches: copy, renames, formatting, docs, inventories | Codex | Foreman reads the diff | - |
| Claude-quality work when the Foreman's tank is low | Antigravity with `claude-opus-5-5-*` or `claude-sonnet-5-5-*` | Gauge | - |
| Small fixes (one or two lines), glue between pieces | Foreman directly; cheaper than writing a prompt | - | - |

Rules:
- **Never split a critical step** to send pieces to a cheaper hand.
- **A hand that fails once** moves the step one row up in trust. Never retry twice with the same hand.
- **Review depth by author:** Codex output gets a graded review plus a Foreman look at the diff; Gemini output gets a graded review; the Foreman's own output gets a review from Codex (cheap, different family), never a self-review only.
- Models per Undercrew subagent follow `vane.md`: never below `opus` for authorization, injection, secrets or anything that writes or migrates data.

## 4. The Foreman works too

The difference from eco mode is that the Foreman spends its quota on **work that needs Claude**, not on waiting.

**Takes itself:** triage and the split; contracts; critical steps (directly or with subagents); integration where pieces meet; small fixes; data checks in the lab (parity, measurements); final verification; commits.

**Hands off:** anything a hand can build from a clear prompt; long reading (a hand or Lantern maps and summarises); large mechanical batches; first-pass reviews of big diffs.

**Launch first, then work.** Write all prompts of the wave, launch the hands, start their monitors, and only then start the Foreman's own steps. Results arrive while the Foreman works; it never idles waiting for a tab.

## 5. A round

1. **The user asks:** "undercrew -crew <task or topic>".
2. **Triage:** read the topic notes and `git status` of every repo involved; for a module nobody mapped yet, send Lantern (or Codex read-only) first. Run `change-impact` when the task crosses modules or repositories.
3. **Dispatch table to the user:** step, member and model, what it depends on, the wave it runs in, who reviews it. The Foreman's own steps are rows too. **The user approves the round; a new round needs a new approval.**
4. **Contracts and worktrees:** fix every interface two members share in a contract file; one worktree per writing hand, created with an absolute path before its prompt is written.
5. **Prompts:** one self-contained file per hand step, from `~/.claude/skills/undercrew-eco/references/prompt-kit.md` with the crew changes in [references/crew-prompts.md](references/crew-prompts.md).
6. **Wave 1:** launch the hands (one Terminal tab each) and their monitors (section 8), then the Foreman's own steps.
7. **Collect:** each report is evidence, not truth. Check claims that drive the next step against the code.
8. **Cross-review** by the table in section 3, with a grade.
9. **Fix passes:** at most two per step, by the author or, if it failed, by the next member up in trust.
10. **Integrate and verify:** the Foreman joins the pieces, runs build and tests, checks data in the lab and the screens in captures.
11. **Close:** commits (section 7), notes and checklists updated, risks recorded, a short report to the user with the next decision.

Waves: steps that depend on others go in a later wave. Between waves the Foreman integrates, so the next prompts start from the real code, not from the plan.

## 6. Quality gate

- Nothing passes below **8.5/10**. Graded by at least two members of different families (for example Gauge and Codex).
- The Foreman checks that the grade is real: findings resolved in the diff, the same numbers in every report, lab parity kept.
- The repository's own checks (lint, type check, tests, build) run and pass, with real output in the report.
- Visual work is checked against the reference with zoom before the user sees it, never after a complaint.

## 7. Commits, branches and safety

- **Only the Foreman commits**, after the gate, following `git-conventions` and the repository's own conventions. Codex cannot commit (its sandbox blocks `.git`); Antigravity's prompts say "do not commit". **Nobody pushes** without the user.
- Two writers never share files: separate worktrees, or file lists that do not overlap, written in both prompts.
- The `guard` hook covers the Claude sessions only. Codex and Antigravity rely on the rules block of their prompt: never skip it.
- No Chromium, Chrome or Edge automation from any hand, and never Antigravity's own browser. Visual checks: the WebKit launcher or the built-in browser.
- The user's ports and processes are theirs; hands start servers on free ports and stop only their own.

## 8. Blockers and monitoring

Use eco mode's three layers ([undercrew-eco/references/blockers.md](../undercrew-eco/references/blockers.md)): decide the foreseeable in the prompt, monitor every hand, tell the user the moment one stops.

- **Claude sessions** (Team, when used): `scripts/watch-hand.ps1 -Report <report> -PromptName <prompt file>` under the `Monitor` tool.
- **Codex and Antigravity**: `scripts/watch-hand.ps1 -Report <report>` without `-PromptName` watches the report alone and prints a `WAITING` line every `-IdleMinutes`; on each one, read the tab (`read_terminal`). Antigravity can stop to ask; Codex never waits for input.
- A question that belongs to the user is never answered by the Foreman in the hand's tab.

## 9. Quota tanks

Details, how to check each one and the fallbacks: [references/tanks.md](references/tanks.md). In short:

- **Check the tanks at the start of every round** and write the state in the dispatch table.
- Spend in this order for work any member could do: Codex, then Antigravity's Gemini models, then Antigravity's Claude models, then the Foreman. Critical work stays with the Foreman or its subagents regardless.
- When a tank runs dry: the step moves one row up in trust, and the user hears it in one line.

## 10. Local settings and lessons

Notes root, worktree root, trusted launch folder, binaries, ports, forbidden hosts and the lab credentials source are the same as in eco mode: `undercrew-eco` section 9. Its lessons ([undercrew-eco/references/lessons.md](../undercrew-eco/references/lessons.md)) apply here too; add new ones from crew rounds to [references/crew-prompts.md](references/crew-prompts.md), section "Lessons".
