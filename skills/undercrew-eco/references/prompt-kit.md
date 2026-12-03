# Prompt kit

Every prompt is self-contained: the hand has none of the Foreman's context.

**Language: pick whatever gives the best result for the fewest tokens (user's rule, 2026-12-03).** By default that means:
- **Prompts, briefs, contracts and the rules block in English.** English costs fewer tokens than Spanish for the same text, and every model in the crew (Claude, Codex, Gemini, OpenCode's models) follows English instructions most reliably.
- **Spanish where the user reads it or where it ships:** reports and notes that land in the user's notebook, interface copy, commit messages and comments in repos whose convention is Spanish. Ask for those "in Mexican Spanish" explicitly, and quote fixed UI strings verbatim in Spanish inside the English prompt.
- **Identifiers always in English.**
- A hand-to-Foreman report that only the Foreman reads may be English. Anything the user will open stays Spanish.
- If a model clearly does better in another language for a given task, use that one and note why in the round index.

## Prompt skeleton

```text
<one-line role> · step <X> of round <N> of topic <topic> · level <N1|N2|N3>
WHERE: <worktree / repo / branch, absolute paths> · read first: <1-3 files, already summarised>
CONTEXT: <what the Foreman already knows, in a few lines; corrections to earlier reports>
WHAT TO DO: <numbered list, decisions already made>
CONTRACT: <if any: the file both sides point to>
VERIFICATION: <exact commands and the expected result>
REPORT: <absolute path> (max <N> words)
<COMMON RULES>
```

Order of work for the writer: say where first, then what is already decided, then the task. Name the files to touch and say "nothing else". A hand that must not stop gets "do not stop to ask: choose the most conservative option and note it in the report" plus the list of what is pre-authorized.

## Common rules block

Copy it inside every prompt, and inside every subagent prompt a Team lead writes. Lines marked `[adapt]` depend on the project.

```text
RULES (mandatory):
- You are a hand of an eco round, not the Foreman: do only your step and do not hand work to other consoles.
- Reply and report in Mexican Spanish.
- Never read, print or copy .env* files. Never print tokens or passwords.
- Databases: ONLY the lab the task names. [adapt: forbidden hosts and ranges]
- Never automate Chromium, Chrome, Edge, Playwright or Puppeteer, or the IDE browser (it locks the Windows account). Visual checks go to a "to review by hand" list. [adapt: or the one allowed WebKit launcher]
- No commit, push, PR or merge unless this prompt asks for it. Never push.
- No traces in the repos: no attribution trailers, no "generated with" lines, no mentions of the tools, no agent files.
- No notes, lab files, risks or agent files inside the repos. [adapt]
- Do not kill processes you did not start; [adapt: the user's ports] are theirs. Use free ports and stop yours when done.
- Never `git stash` without a unique label.
- Touch only what the task asks; write the rest down in the report.
- Do not stop to ask when these rules settle the question: pick the most conservative option and note it in the report. [adapt: pre-authorized actions, e.g. a script reads the lab password in memory from the access notes, never printed]
- When done, write your report (max <N> words) at the path given: what you did, files, verification with its real result, what you could not test, risks.
```

For the round lead, replace the first line with: "You are a Claude Team session. You work with YOUR Undercrew subagents (you may launch them); do not hand work to other consoles."

## Round lead prompt (Claude Team closes a round)

```text
Round lead · step <X> of round <N> of topic <topic> · level N3 (Claude Team)

You are a Claude Team session. You work with YOUR Undercrew subagents (<list>); do not hand work to other consoles. Do the steps in order; each subagent gets a complete prompt that includes the RULES below. Do not stop to ask: what is foreseeable is decided here; if a doubt remains, choose the option that takes nothing away from the user and note it in the report.

WHERE
- <repo A>: <absolute worktree path> (branch, uncommitted state, files touched)
- <repo B>: ...
- Context: <notes folder>: <files to read, in order>
- Lab: <servers already running, ports that are not yours, how to read credentials without printing them>

STEPS
1. <step> (<subagent>, <model>): <what, constraints, what done looks like>
2. <step> (...)
...
n. Review (gauge, opus) against the contract, the approved design and the code standards. Grade out of 10, brutally honest, mandatory vs optional; target <score>. Mandatory fixes by the right subagent, at most 2 passes; optional ones go to the report.
n+1. Walkthrough with captures (neon, sonnet) at <viewport>, dark and light, naming `<STEP>-NN-<state>-<theme>-<width>.png`; check the console for errors.

REPORT: <path> (max <N> words): per step what was done and its real result; Gauge's grade and what stays open; captures with one line each; `git diff --stat` per repo; proposed commit messages (atomic, subject only, in the repo's own format); risks. Do not commit.

RULES (mandatory, copy them into every subagent prompt): <the block above>
```

## Contract file (two hands in parallel)

```text
# Contract <side A> <-> <side B> · <topic>, round <N>

> Fixed by the Foreman on <date>. No hand changes it; if something cannot be done, note it in the report and flag it.

## Principle
<what is allowed to change and what never does, e.g. "only ADD fields to two existing endpoints; same routes, methods, envelope and fields">

## 1. <Endpoint or interface>
Route, method, body: unchanged / <new>. Each row keeps today's fields and adds:
| Field | Type | Rule |
|---|---|---|
| ... | ... | exact rule, including null cases |
Order and limits: <...>

## 2. <Next interface> ...

## 3. How the consumer uses it
<fallbacks when the new fields are missing, grouping rules, empty states>

## Revisions
<date> · <what changed and why> (kept here so the hands and the verifier read the same truth)
```

## Report skeleton for the hand

```text
# <STEP> · <topic> · <date>
What I did: ...
Files: ...
Verification (real results, not intentions): command → output summary
Not tested: ...
Risks / open: ...
Suggested commit messages (if asked): ...
```

## Index of a round

A table at `prompts/ROUND-<N>-<date>.md`:

| Step | Prompt | Hand · model | Level | Depends on | Report |
|---|---|---|---|---|---|

followed by the launch commands (cwd: the trusted folder) and the fallback per hand. Note in the index any change of plan the user asked for, such as "use more Team".
