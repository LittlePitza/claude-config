# Blockers: watching the hands

A hand that stops to ask a question looks identical to a hand that is working, until nobody has seen output for an hour. Three layers keep that from happening.

## 1. Decide it in the prompt

Before launching, list what a hand will predictably need and answer it inside the prompt:

- credentials: which script or file supplies them, read in memory, never printed;
- ports and processes: which are the user's, which are free to use;
- doubts: "choose the most conservative option, the one that takes nothing away from the user, and note it in the report";
- scope: the exact files and folders it may touch;
- tools that ask for approval (for example a trust dialog): launch from a folder where it does not appear.

## 2. Watch the Claude Team session

`scripts/watch-hand.ps1` follows the session transcript and prints one line per event. Run it under the `Monitor` tool right after launching the tab:

```powershell
& ~/repos/claude-config/scripts/watch-hand.ps1 `
    -Report "<absolute path of the report the hand must write>" `
    -PromptName "<file name of the prompt, e.g. R7-build.md>" `
    -IdleMinutes 5
```

| Output line | Meaning | What the Foreman does |
|---|---|---|
| `STALLED: ...` | The transcript has not changed for `-IdleMinutes` and the report does not exist | Read the tab, tell the user at once what the hand is asking, link the tab |
| `RESUMED: ...` | It moved again | Nothing |
| `DONE: ...` | The report exists | Verify by level |
| `GAVE UP: ...` | `-MaxMinutes` (default 180) passed with no report | Read the tab; decide whether to relaunch one level up |

How it finds the session: a `.jsonl` under `~/.claude/projects` created after `-Since` (default: one minute before the call) whose first lines mention the prompt's file name. The Foreman's own transcript is older, so it is never picked. One monitor per hand; launch the monitor after the tab, not before.

## 3. Watch the others

Codex, Antigravity and OpenCode leave no transcript there. Check the report path and read their tab (`read_terminal`) on a schedule that matches the step: Codex finishes in minutes, an Antigravity UI step in about ten, a long Team round in much longer. Codex runs headless and never waits for input; Antigravity and OpenCode can.

## When the hand asks something that is the user's to answer

An authorization, a trust dialog for Claude Code, a cost decision: do not type the answer in the hand's tab. Tell the user where the question is and let them answer it. After the answer, add it to the prompt template so the next round decides it up front.
