# Evals: measure before changing the crew

Every change to how the crew works (a member, a rule, a mode, a review step) is judged by the same three tasks run before and after. No number, no change. The guidance behind this: Anthropic's [Unhobbling agent harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/) asks for evals before and after any harness change, and its numbers come from a toy benchmark, so ours have to come from our own work.

## What lives where

| What | Where | Why |
|---|---|---|
| This method and the templates | `evals/` in this repository | Shared by every machine |
| The filled task files and the results | `~/Documents/undercrew/evals/` | They describe real company work: never commit them here |
| The before and after totals of a change | `CHANGELOG.md`, in the entry of that change | So every change carries its proof |

## The baseline (one afternoon)

1. **Audit the prompts.** In a Claude Code session opened in this repository, run `/doctor prompt-audit` and save its output as `~/Documents/undercrew/evals/prompt-audit-<date>.md`. It checks CLAUDE.md, skills and saved memories, including writing-style rules that make output worse.
2. **Pick three finished tasks** you know the answer to: one ticket or lookup, one bug, one small screen or endpoint. Copy [`task-template.md`](task-template.md) once per task into the evals folder and fill it in. The done criterion is the important part: three lines a reviewer could check without asking you.
3. **Run each task the way you work today**, on a fresh branch or worktree from the commit before the real fix. Fill one row of [`results-template.md`](results-template.md) per run.
4. **Run each task the new way** (one session with the skills, `/goal` with the done criterion, Lantern to explore and one Gauge review at the end; see `docs/foreman/CLAUDE.md`). One more row per run.

## What to record

| Column | How to get it |
|---|---|
| Quota | `/usage` before and after the run: the change in the 5-hour window, in percentage points. For Codex, Antigravity or OpenCode, the change in their meters |
| Your minutes | Minutes you spent: writing prompts, answering questions, approving, reviewing. Not the time the agents ran alone |
| Rounds | How many times the work went back for another pass |
| Passed | Yes only if the result meets every line of the done criterion, checked by you |

One run per task is enough to see a large difference. Run a task twice only when the two ways land close to each other.

## Reading the result

The new way replaces the old one when it passes as often and costs at least 30% less quota or 40% less of your time. Anything else stays as it is until a better idea has its own numbers. When the default model changes, run the baseline again: a level of effort or a rule that helped one model can hurt the next.
