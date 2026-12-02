---
name: feedback-report-blocked-hands
description: Eco mode - tell the user the moment a hand stops waiting for an answer; watch every hand and pre-authorize in the prompt what is foreseeable
metadata:
  type: feedback
---

A hand stopped on a question wastes its time and the user's. One round sat idle for 50 minutes on a credential prompt nobody noticed.

**Why:** the user prefers to hear about a blocked hand as it happens, not when they ask for a progress table.

**How to apply:**
- When launching a hand, also start a `Monitor` with `scripts/watch-hand.ps1` for Claude sessions (it prints `STALLED`, `RESUMED`, `DONE`). For Codex, Antigravity and OpenCode, watch the report file and read the tab.
- When it fires, read the tab and tell the user at once what the hand asks, with a link to the tab.
- Decide the foreseeable in the prompt: where credentials are read from (in memory, never printed), what to do on doubt (the most conservative option, noted in the report), which ports and folders are fair game.
- An answer that belongs to the user (an authorization, Claude Code's trust dialog) is never typed by the Foreman in the hand's tab: say where it is and let the user send it.

Details: `skills/undercrew-eco/references/blockers.md`. See [[feedback-eco-mode]].
