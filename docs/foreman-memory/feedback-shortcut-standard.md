---
name: feedback-shortcut-standard
description: Keyboard shortcuts are one standard across all screens of an app - the same action uses the same key everywhere - kept in a single shared map
metadata:
  type: feedback
---

Shortcuts only help if they are predictable: the same action uses the same key on every screen, so muscle memory works wherever the user is.

**Why:** the user asked for it while designing the shortcuts of a second screen: if each screen picks its own keys for the same action, nobody learns them.

**How to apply:**
- Before proposing shortcuts for a screen, start from the written standard and from the shortcuts that already exist elsewhere in the app. Search, send or add, save, switch tab, close and the help overlay ("?") keep one key each.
- A new need goes into the standard; no local keys are invented per screen.
- In code, the map lives in one shared place, not repeated per screen.
- When redesigning, keep the shortcuts and gestures that already exist (for example double click opens the form).
