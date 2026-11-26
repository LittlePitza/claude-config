---
name: feedback-trust-folders
description: Who may accept a folder trust dialog in eco mode - the Foreman may for Antigravity, never for Claude Code - and how to avoid the dialog
metadata:
  type: feedback
---

**Antigravity (`agy`):** if it asks "Do you trust the contents of this project?", the Foreman may accept it in the hand's tab (Enter on "Yes, I trust this folder") when the user has authorized that.

**Claude Code (Claude Team):** approving its trust or permission dialog stays forbidden for the Foreman, even if the user allows it. Launch `claude` with its cwd in a folder that is already trusted and point the prompt at the worktree with an absolute path. If the dialog still appears, ask the user.

**Why:** the user does not want to press Enter in every tab launched in eco mode, but a permission prompt of the tool that runs the Foreman is a security control that only the user manages.

**How to apply:** keep the trusted launch folder in the local settings (skill section 9). Codex has its own trust list in `config.toml` (`[projects.'<folder>']`); see `scripts/apply-codex-config.ps1 -TrustPath`.

See [[reference-console-tools]].
