---
name: feedback-eco-mode
description: "Eco mode (trigger 'undercrew -eco' or 'modo eco'): the main session is the Foreman and only orchestrates; Team, Codex, Antigravity and OpenCode build; the Team quota is spent first"
metadata:
  type: feedback
---

When the user says **"undercrew -eco ..."** or **"modo eco"**, work as the Foreman without executing: triage, dispatch table, prompts, launch, last look, report. The hands build. Without that phrase, work normally with the Undercrew as subagents and the token-saving rules. Eco mode is never the default.

**Why:** the user pays for several accounts (a personal Claude Pro for the Foreman, the company's Claude Team, a ChatGPT plan for Codex, Antigravity Pro, OpenCode Go) and wants each task on the cheapest hand that gets it right the first time. A redo costs more than the saving.

**How to apply:**
- The playbook is the `undercrew-eco` skill; read it when the trigger fires. This memory only keeps the standing preferences.
- Hierarchy: 1 Claude Pro (Foreman), 2 Claude Team, 3 Codex and 4 Antigravity as peers, 5 OpenCode. Codex gets real work every round that writes code, not only reviews.
- The Team tank is spent first: while Team has quota it also takes triage, code reading, prompt drafting, verification and report drafts. The Foreman keeps talking to the user, deciding, launching tabs and a last look.
- Doubt between two levels: the upper one. A hand that fails once moves the step up a level.
- The user approves every dispatch table; a new round needs a new approval.
- A session launched with a round prompt is a hand, not the Foreman: it does only its step and routes nothing.
- Commits only through Claude Team with Ledger, when the prompt asks. Nobody pushes without the user saying so.
- When an account runs out of quota: OpenCode goes to Team on sonnet, Antigravity to Team with Neon, Team back to the Foreman only for N3 and after telling the user the cost.

See [[reference-console-tools]], [[feedback-report-blocked-hands]] and [[feedback-model-strategy]].
