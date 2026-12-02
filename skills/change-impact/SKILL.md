---
name: change-impact
description: Evidence-backed impact analysis before a change that crosses modules, touches both API and App, changes a contract, a permission, the database or a deployment step - and the check after it is built that the real diff matches what was planned. Use in Vane's plans, a lead's triage, and Gauge's review of cross-module work. Read-only.
---

# Change impact

Before building something that reaches beyond one file, prove **what it touches** from the code, not from folder names or memory. After building it, prove the diff touched **only that**, and nothing that was planned was left behind.

Small, local changes don't need this: one module, no contract, no data, no permission.

## When it applies

- The change touches **both API and App** (a route, a response field, a permission code, an enum).
- A shared helper, middleware, component or stored procedure changes behaviour or signature.
- The database changes: tables, columns, procedures, seed or catalog rows, permissions of a login.
- A permission is added, renamed or checked in a new place.
- Deployment order matters: a script must run before the API, or the API before the App.

## Before the change

Answer each line with evidence (`file:line`, a `git grep`, a query, a route) or mark it **sin verificar**:

1. **Code:** entry points, direct callers (`git grep` the function, the route path, the stored procedure name), shared code, other screens that use the same endpoint.
2. **Contract:** request and response shapes, status codes, field names, error shape. Who consumes it: which screens, which other repositories, which external system (CRM, billing, integrations).
3. **Data:** schema, existing rows that won't fit the new rule, catalogs and seeds, history that reports read, time zones.
4. **Permissions:** which codes guard it, who has them today, which script grants new ones, what users see when they lack them.
5. **Tests and checks:** what will prove it works, including the user who must not be able to do it.
6. **Release:** order (database script → API → App), what happens in the window between steps, how to roll back, and anything **irreversible** (deleted rows, sent emails, external calls). An irreversible step without a recovery plan is a blocker.
7. **Both repositories:** if API and App both change, say it at the top of the plan, list the steps of each, and keep them deployable in the right order.

Output for the plan: a short table (area · what changes · evidence · risk) plus the release order and the unknowns.

## After the change

Compare the real diff (`git diff --stat <base>...HEAD` on each repository) with the plan:

- **Out of scope:** files or behaviours changed that the plan didn't list. Either justify them or take them out.
- **Left behind:** planned callers, screens, scripts or docs that the diff didn't touch.
- **Evidence:** the checks that prove the success criteria actually ran (real output), not just that a command exists.
- **Leftovers:** temporary code, debug logs, compatibility branches, follow-up work that needs its own task.
- **Release notes for whoever deploys:** the scripts, the order and the checks after each step.

Report the alignment in a few lines in the delivery: `Alcance: igual al plan / cambió en <x> (motivo)`, `Pendiente: ...`.

## Anti-patterns

- Inferring who uses something from the folder name instead of grepping the call.
- Declaring a database or permission change done without the script that applies it and the order to run it.
- A plan that lists only the happy path of the release.
- Turning the impact table into a second requirements document; it only lists what is touched and the proof.
