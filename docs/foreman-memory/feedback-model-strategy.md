---
name: feedback-model-strategy
description: Pick the model and effort per task - sonnet explores, verifies and does mechanical work; opus for judgement; never below opus for authorization, injection, secrets or anything that writes or migrates data
metadata:
  type: feedback
---

The user wants the best balance between quality and tokens: the strong model only where it adds judgement, cheap models for mechanical work, and few agents with complete tasks.

**How to apply:**
- Decide the model before every delegation and pass it explicitly.
- Haiku: trivial bounded searches (often Grep and Glob directly is better). Sonnet is the default to delegate: read-only exploration, checking requirements against code, summarising long documents, mapping modules, mechanical changes, running and reading tests. Opus: design, prioritisation, security, bugs with an unknown cause, changes across API and app, deliverables, and a critical read of what agents report.
- Never below opus for authorization, SQL injection, secrets or anything that writes or migrates data.
- Share context once: when several members need the same long document, one cheap step distils it into a brief.
- Do not delegate what one or two Grep or Read calls answer. Ask for concise output with a word limit.
- Multi-agent workflows only when the user asks for them in that task; estimate the agent count first and never add automatic verification that multiplies findings by verifiers.

See [[feedback-eco-mode]].
