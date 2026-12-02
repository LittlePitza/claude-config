# Quota tanks

Each plan has its own limits and they change often. The facts below were gathered on 2026-12-02 from public pages and forum reports; treat numbers as approximate and check the live meters before a round.

| Tank | What it covers | Known shape of the limit (2026-12-02) | How to check it |
|---|---|---|---|
| **Claude Max** | The Foreman and its subagents | A 5-hour window plus a weekly cap, both about 5x the Pro plan | `/usage` in Claude Code, or the account's usage page |
| **Gemini AI Pro** | Antigravity: Gemini models in one pool, "Claude and GPT" models in another | Multiples of a baseline, refreshed in windows (users report 5 hours); extra AI credits can be bought after the limit | The Antigravity IDE, View Usage |
| **ChatGPT (Team/Business)** | Codex CLI | From December 2026 ChatGPT chats and Codex share one allowance (Instant chats exempt); Standard seats have a 5-hour limit | `codex` interactive status, or the ChatGPT usage settings |
| Claude Team | Only when the user names it | Company plan | `/usage` in that session |

## Order of spending

For work that any member could do well, spend the most expendable tank first:

1. **Codex**: bounded code, tests, mechanical batches, read-only reviews.
2. **Antigravity, Gemini models**: interfaces, mockups, second opinions.
3. **Antigravity, Claude models**: Claude-quality work billed to the Gemini plan.
4. **The Foreman**: judgment, contracts, critical steps, integration, verification.

Critical work (auth, permissions, SQL that writes, migrations, data) stays with the Foreman or its `opus` subagents whatever the tanks say. If the Foreman's tank cannot cover it, stop and tell the user before handing it to anyone else.

## When a tank runs dry

| Dry tank | The step goes to |
|---|---|
| Codex | Antigravity (Gemini for UI, Claude Sonnet inside Antigravity for logic) |
| Antigravity, Gemini pool | Antigravity Claude pool, else Codex for logic or the Foreman with Neon for UI |
| Antigravity, Claude pool | The Foreman |
| Foreman (5-hour window) | Hands keep building from their prompts; the Foreman resumes integration when the window resets. Tell the user the time |
| Foreman (weekly cap) | Stop the round and tell the user; offer Claude Team if they want to name it |

Write the move in the round index and in one line to the user.

## Signals that a tank is dry

- Codex: the run ends with a usage-limit message instead of a report.
- Antigravity: "AI: Out of credits", sometimes shown while the meter still has quota on a retiring model: switch to a current model before calling the tank dry.
- Claude: the session answers with the limit message and the reset time.
