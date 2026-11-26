---
name: reference-console-tools
description: How each console hand is launched on a Windows machine (claude, Codex, agy, opencode), where the binaries live and the traps that already cost time; versions are those of the reference machine on 2026-11-25
metadata:
  type: reference
---

Reference versions (2026-11-25): Claude Code 2.1.332, Codex CLI 0.172.0, Antigravity `agy` 1.5.17, OpenCode 2.0.28. Full commands and flags: `skills/undercrew-eco/references/launchers.md`. Install and repair steps: `docs/INSTALL-ENVIRONMENT.md`.

- **Claude Team:** `claude --model sonnet "Read and run <prompt.md>"` in a Terminal tab whose cwd is a folder Claude Code already trusts. The CLI is signed in to the company Team account; the Desktop app (the Foreman) to the personal Pro account.
- **Codex:** only through `scripts/launch-codex.ps1`. MXC sandbox, `WindowsApps` out of the PATH, browser plugins off. It writes only inside `-Dir`, which must be a Git repository or a trusted folder, and it cannot commit.
- **Antigravity:** `agy --model <id> --mode auto -i "<prompt>"`. Always pass `--model` (the default Gemini 3.8 Flash reports "Out of credits"). Hydrogen for well-specified UI, Neon for several files, Carbon for long redesigns. Never its browser.
- **OpenCode:** `opencode run -m opencode-go/<model> "<prompt>"`. Version 2.x only: the old `opencode-ai` 1.x package fails with "Database is not empty and has no session table". The Go plan has a 5-hour usage window.
- Ask the user once for the machine-specific settings listed in section 9 of the skill and keep them in a local note, not in this repository.

See [[feedback-eco-mode]] and [[feedback-no-automated-chromium]].
