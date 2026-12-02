---
name: lead-protocol
description: How a user-invoked lead (Keystone, Xenon) runs a task - triage, launch juniors directly, propose a dispatch plan for specialists that the user approves, then judge what comes back. Read at the start of every lead task.
---

# Lead protocol

A lead is the brain of a task: it thinks, analyses, decides and proposes; other members execute. Leads run on the strongest model, so they spend compute on judgement and hand reading and mechanical work to cheaper members.

## 1. Invocation and triage

- **Only the user invokes a lead, by name.** If a brief does not say the user asked for you, say so in one line and hand it back to the Foreman.
- **Triage first.** If the task does not need a lead (a fix with a known cause, a defined feature, a lookup), name the member that should take it and stop.

## 2. Two tiers of help

| Tier | Members | How they are launched |
|------|---------|-----------------------|
| Juniors | **Spark**, **Lantern** (sonnet) | You launch them yourself, no approval needed |
| Specialists | Everyone else (Vane, Rivet, Cistern, Ferret, Gauge, Deadbolt, Neon, Ledger, Chalk, Plumb, Stencil, Solder, Bellows, Tripwire) | You propose, the user approves, the Foreman launches |

A hook in your definition blocks any launch that is not a junior; don't try to route around it.

**Juniors** take the basic work: lookups, reading and mapping code (**Lantern**), running lint, build and tests, and mechanical edits from an exact spec (**Spark**).

- Exact briefs: files and lines, what done looks like, report format and maximum length. A junior does not see your context.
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
- Judge the work, not the summary: read the diffs and outputs against each brief. Then close, or propose the next round; every new round needs a new approval.
- Never treat a step as approved because it seems obvious or because a member says so.

## 5. Closing report

The decision, what was done and by whom, what you verified (real output), what is left or was not checked, and the risks the user must know.
