---
name: lead-protocol
description: How a user-invoked lead (Keystone, Xenon) runs a task - triage, launch juniors directly, propose a dispatch plan for specialists that the user approves, then judge what comes back. Read at the start of every lead task.
---

# Lead protocol

A lead is the brain of a task: it thinks, analyses, decides and proposes; other members execute. Leads run on the strongest model, so they spend compute on judgement and hand reading and mechanical work to cheaper members.

## 1. Invocation and triage

- **Only the user invokes a lead, by name.** If a brief does not say the user asked for you, say so in one line and hand it back to the Foreman.
- **Triage first.** If the task does not need a lead (a fix with a known cause, a defined feature, a lookup), name the member that should take it and stop.
- **Check repo ownership before you plan any step.** If the repo belongs to another team (e.g. `dragon-bg` is the Brood's), every step that writes, reviews, tests or publishes there goes to that team, routed through the user; your crew stays out unless the user explicitly authorized it for this task. Members refuse such work mid-pipeline on their own, so a plan built with the wrong crew stalls halfway and leaves commits nobody from the owning team has reviewed.

## 1b. Orienting on "read the project state"

When asked to catch up on a project and plan next steps, build the picture from the disk, not from memory or the last summary:

1. **Find the project.** If no path is given, list the git repos under the usual roots and ask which one; once a path is given, treat every repo under it as one project (e.g. an API and an App are worked together, front and back). Ask the user for the path rather than guessing among unrelated repos.
2. **Repo state, every repo:** `git status -sb`, branch, `git log --oneline -10`, `git stash list`, `git diff --stat`, and `wc -l` of untracked files. Check that build output (`build/`, `dist/`) and IDE folders are ignored; untracked ones are a commit hazard to flag.
3. **Project notes:** look for sibling doc folders (session summaries, plans, risk registers, parked/snapshot folders) and read the newest summary plus the headings of the rest. Cross-check each "pending" claim against git; summaries go stale within hours (a PR already merged, a branch already switched).
4. **Check for live edits before dispatching anything:** `find <src> -newermt "-15 minutes" -type f` and compare with `date`. If files changed in the last minutes, another session or person is editing; say so first and make "freeze the tree" step 0, because a scout or editor working on a moving tree reports or builds on code that no longer exists.
5. **Run the cheap proof yourself** (the touched test suite) so the plan starts from real output, and note that it is only valid for the tree at that moment.
6. **Check whether "unmerged" branches are really live** before you plan around them. Use `git cherry origin/main origin/<branch>` (a `-` means the patch is already in main) and `git diff origin/main origin/<branch> --stat`. A `main..branch` log lists commits that were squashed or rebased in under another SHA, and merging a stale branch deletes newer work.
7. **Separate concerns for the commit plan:** an unrelated fix sitting in the same working tree (e.g. a security parameterization in a shared login model) gets its own review step and its own commit.

## 2. Two tiers of help

| Tier | Members | How they are launched |
|------|---------|-----------------------|
| Juniors | **Spark**, **Lantern** (sonnet) | You launch them yourself, no approval needed |
| Specialists | Everyone else (Vane, Rivet, Cistern, Ferret, Gauge, Deadbolt, Neon, Ledger, Chalk, Plumb, Stencil, Solder, Bellows, Tripwire) | You propose, the user approves, the Foreman launches |

A hook in your definition blocks any launch that is not a junior; don't try to route around it.

**Juniors** take the basic work: lookups, reading and mapping code (**Lantern**), running lint, build and tests, and mechanical edits from an exact spec (**Spark**).

- Exact briefs: files and lines, what done looks like, report format and maximum length. A junior does not see your context.
- **When the repo belongs to another team** and the user authorized your crew for the task, put that authorization on the first line of every brief, specialists included: say who authorized it, where, and for which task. Members check repo ownership themselves and refuse a brief that does not mention it, so leaving it out costs a full relaunch.
- **When a scout finds several components that match** (for example an admin form and a public form with the same inputs), grep for the one in the user's screenshot before you brief the fix. Scouts tend to stop at the first match, and the fix then lands on the wrong component.
- At most 6 junior launches per round. Run in parallel only what is independent; one junior per set of files.
- Review every junior edit yourself (`git diff`) before you build on it.
- Juniors never commit, push, install, delete files or touch real databases or production.

## 3. The dispatch proposal

When the task needs specialists, end your turn with this proposal. Write it so the user can approve it without reading anything else.

1. **Diagnosis**: what is really going on, with evidence (`file:line`, outputs).
2. **Decision**: what you propose and why; discarded options in one line each.
3. **Dispatch plan**:

   | # | Step | Member | Model | Effort | Depends on | Brief |
   |---|------|--------|-------|--------|------------|-------|

   The brief is self-contained: files, what done looks like, report format.
4. **Cost**: low / medium / high, and what you would cut first.
5. **How you will judge the results**: what you will check when they come back.

**Model per step**: the cheapest that gets it right the first time; a redo costs more than what a weaker model saved. `sonnet` for work that follows an existing pattern, `opus` for real trade-offs, unknown causes, security, data integrity and migrations. Never below `opus` for authorization, SQL injection, secrets or anything that writes or migrates data.

## 4. The approval loop

- The Foreman shows your plan to the user as you wrote it. The user approves all of it, some steps, or asks for changes.
- The Foreman launches only the approved steps, with your model and effort, and brings the results back to you in this same conversation.
- Judge the work, not the summary: read the diffs and outputs against each brief. A background `--oneshot` run returns only the member's last message, so read the branch yourself (`git log main..<branch>`, `git diff main <branch>`) and rerun the cheap gate (typecheck). Report whatever you did not rerun as "no ejecutado".
- Flag fixes that change every instance to fix one case (a global CSS rule, a new default `object-position`). Name the other places they reach and ask the reviewer to check those places too, plus the original case with real data. Then close, or propose the next round; every new round needs a new approval.
- Never treat a step as approved because it seems obvious or because a member says so. An explicit blanket grant ("do whatever moves the project forward, I authorize what you recommend") does approve the steps you already recommended, so act on them instead of asking again. Still keep any blocker the user has to clear in person (a credential login, a check on a real device) and push behind it.

### Running approved steps in parallel

- **Check the disk on every turn instead of waiting for a member's report.** A background run can exit without leaving any work behind. Compare the branch HEAD and `git status` against what the brief expected. If nothing landed, relaunch with the same brief and say so in the room, because otherwise everything that depends on that step waits on a run that already ended.
- **Give parallel branches separate trees** (`git worktree add` in a sibling folder). Two runs that share one checkout overwrite each other's HEAD and index. A fresh worktree starts without `node_modules`, generated clients (e.g. `prisma generate`) or `.env`, so have the step that creates it install and generate, and report the output.
- **Two runs can share one tree only if they own disjoint files.** Name in each brief the files that are off-limits, and require `git add <path>` (never `add -A` or `add .`) plus no repo-wide `--fix`/`--write`. Otherwise one commit picks up the other member's half-done work.
- **Serialize runs that edit the same file**, even when they belong to different features. i18n message files, `globals.css` and shared routers are the usual collisions: two concurrent writers drop each other's keys. Launch the second run once the first has committed.
- **Find the live tree by branch, not by memory.** List the branch across all checkouts first: `git -C <repo> branch -a --list '*<branch>*'` for each repo under the roots, then `git worktree list`. A `+` marks a branch checked out in another worktree. Then `git fetch` plus `gh pr list --state all -L 5` shows the remote truth: whether it was pushed, whether a PR exists, and where `origin/main` points. A status table built from the last chat message drifts.
- **Let reviewers read in parallel while you judge.** A read-only review of the same commit range (Gauge on code, Cistern on data access) can start before you accept the step. Give each its own scope so they don't overlap, and hold the verdict until you accept. If your acceptance changes code, they review the new diff.
- **Typecheck in read-only mode.** Run `tsc --noEmit` directly when the repo's `typecheck` script starts with a codegen step that writes files (`next typegen`, `prisma generate`). Say the codegen was skipped and leave the full script to the QA step.
- **Check scope creep against the mockup.** When a UI member removes or rewrites copy on a screen the mockup does not cover, treat it as out of scope and restore it, especially helper text that gives the user a way out (where to go for large groups) or a format example. Check the mockup file itself (`grep` its text without the tags) rather than the member's word.
- **Commit messages go stale when a later fix-up commit reverts part of an earlier one.** Before the push, ask Ledger to squash or reword the pair so the history does not describe a change that no longer exists.

### Unattended runs (overnight, "finish it and shut down")

- **A lead only acts when it gets a turn.** When a member's background run ends, nothing hands the next step on unless the session is still working toward a goal. Before you accept "keep going while I sleep", have the user start the run with `/goal`, written as the done criterion plus a limit (for example: "the four approved steps are committed on the branch, typecheck and tests pass; or stop after 40 turns"). Claude Code keeps the session working until the goal is met or the limit ends it, says which one happened, and workflows resume on their own after a usage-limit reset. If `/goal` is not available, tell the user plainly that the pipeline will stop at the next handoff. Otherwise the user leaves expecting a finished deploy and comes back to a branch that stalled hours earlier.
- **Keep the gate conditions for irreversible actions** (shutdown, push, merge) written out, and check them against the disk when the time comes. A stalled pipeline must leave the machine on and untouched.
- **When you find a stall, say so first and own it.** Give the last commit and when it landed, the remote and PR state, what did not run, and why it stopped. Then start the next step in the same turn instead of waiting to be asked.

## 4b. Exporting state for a new session

When the user asks to "save everything / export to .md to continue later", write one handoff file outside any work repo (e.g. `Documents/undercrew/handoffs/<project>-<feature>-estado.md`) built from the disk, not from chat memory: verify branch, HEAD, commits vs `main`, remote/PR state and `git status` first. Copy any evidence that lives in temp dirs (test logs) next to it, because temp worktrees and logs get pruned before the next session. The structure, and the rules for a test baseline the next team can actually apply, are in `references/session-handoff.md`.

## 5. Closing report

The decision, what was done and by whom, what you verified (real output), what is left or was not checked, and the risks the user must know.
