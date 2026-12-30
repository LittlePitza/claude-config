# Crew prompts

The base kit is eco mode's: `~/.claude/skills/undercrew-eco/references/prompt-kit.md` (skeleton, common rules block, contract file, report skeleton, round index). This file lists only what changes in crew mode.

## 1. Changes to the common rules block

- First line: **"You are a hand of a crew round, not the Foreman: do only your step and do not hand work to other consoles."**
- Add: **"Do not commit, stage or stash. The Foreman commits after review."**
- Add for Antigravity: **"Never open or drive a browser, including your own. Visual checks go to a 'to review by hand' list."**
- Add for every writing hand: **"Touch only these files: <list>. Another member is writing <other list> at the same time."**
- Keep every other line of the base block.
- Language: follow the base kit's rule (best result for fewest tokens): the prompt in English, the user-facing report and any UI copy in Mexican Spanish.

## 2. Header of a hand prompt

```text
<role> · step <X> of round <N> of topic <topic> · crew mode · built by <member/model> · reviewed by <member>
```

Naming the reviewer up front tells the hand its work will be graded by another model family; in practice it makes reports more honest about what was not tested.

## 3. Cross-review prompt

Used when Codex (read-only) or Antigravity reviews another member's work, and as the brief for Gauge when the Foreman launches it.

```text
Cross-review · step <X> of round <N> of topic <topic> · crew mode · author: <member>
WHERE: <worktree, absolute> · diff: git diff <base>...HEAD (or the file list) · contract: <path>
READ FIRST: the contract, then the diff, then each touched file whole.
JUDGE, in order: correctness (edge cases, errors, nulls, time zones, money) · contract compliance · security (authorization per endpoint, parameterized SQL, input) · data integrity (transactions, rollback) · house patterns of the sibling files · tests (do they fail when the rule breaks?) · readability.
For each finding: number, severity (blocker / should / optional), file:line, the concrete case that breaks, the proposed fix. No case, no finding.
GRADE: x/10, brutally honest, with one line on what keeps it from 10. Say separately whether it works and whether it is well made.
DO NOT edit files. REPORT: <absolute path> (max 400 words), Mexican Spanish.
<COMMON RULES>
```

Codex runs it with `launch-codex.ps1` without `-Write`. Antigravity runs it with Carbon (`gemini-4-carbon-high`) when the review is long, Neon otherwise.

## 4. Antigravity with Claude models

When the Foreman's tank is low and a step needs Claude-quality work, run it inside Antigravity:

```powershell
agy --model claude-opus-5-5-high --mode auto --dangerously-skip-permissions -i "Read and run <absolute path to prompt.md>"
```

- `claude-opus-5-5-*` for critical or tricky work, `claude-sonnet-5-5-*` for work that follows a pattern. Effort suffix `-low|-medium|-high`.
- It is still a hand: same rules block, same report, reviewed by Codex or Gauge.
- It does not have the Undercrew subagents or the `guard` hook. Copy into the prompt what the step needs from `code-standards` and `review-checklists`.

## 5. The Foreman's own rows in the dispatch table

The Foreman's steps go in the table like any other, so the user sees who does what:

| Step | Member · model | Wave | Depends on | Reviewed by | Report |
|---|---|---|---|---|---|
| A1 contract API↔App | Foreman | 0 | - | - | `contracts/A1-<topic>.md` |
| A2 endpoint | Codex `gpt-6.2-sol` `-Write` | 1 | A1 | Gauge + Foreman diff | `reports/A2-...` |
| A3 screen | Antigravity Neon high | 1 | A1 | Codex read-only | `reports/A3-...` |
| A4 permission script | Foreman + Cistern opus | 1 | A1 | Codex read-only | `reports/A4-...` |
| A5 integration, lab parity, captures | Foreman | 2 | A2-A4 | Gauge | `reports/A5-...` |

## 6. Lessons

Add one line per lesson from real crew rounds: what happened, what changed in the playbook.

- 2026-12-03, topic 54 (lab package): reviewers flagged a checksum manifest generated before the last doc edit. Generate manifests and hashes as the very last step, after every review pass, and keep editable docs out of them.
- 2026-12-03, topic 55 (dashboard): Codex could not run `pnpm build` in its MXC sandbox because Volta tried to download the pinned node version (no network). Do not send build or bundle measurements to Codex in a Volta repo; give them to a Claude hand or the Foreman, and keep Codex for edits and read-only review.
- 2026-12-04, topic reportes-multicampo R5: `launch-codex.ps1` passes the prompt as an argument, and a prompt with appended appendices (~34 KB) failed with «el nombre del archivo o la extensión es demasiado largo» (Windows command-line limit ~32 KB). Over ~30 KB, pipe the prompt through stdin (`codex exec … -`); the launcher should do it by itself.
