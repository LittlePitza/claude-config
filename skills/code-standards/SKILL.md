---
name: code-standards
description: Shared coding standards for every member that writes or reviews code - scope and the smallest complete change, clean code, React/frontend layout, Node/Express API layering, SQL scripts, diff hygiene, reviewing and a definition of done. Read before writing, refactoring or reviewing code in any repository.
---

# Code standards

One way of writing code for the whole crew, so that a file written by Rivet, Neon, Xenon or Ferret looks like it was written by the same careful developer. Short version: **follow the house, keep each file to one job, make the diff small and readable, handle every state and every error, and prove it works.**

## 0. Precedence

1. **The repository's own rules win**: its CLAUDE.md, README, CONTRIBUTING, lint and format config, and the skill dedicated to that repository (for example `dragon-bg`).
2. **Then the house pattern**: what the closest sibling module already does. Read two or three neighbours before creating anything.
3. **When the house is inconsistent** (half the modules do A, half do B), pick the option that is closer to these standards, apply it consistently inside the module you are building, and say so in your report.
4. Otherwise, the defaults below.

Never "fix" the whole repository to match these standards as a side effect. Apply them to what you build or touch; propose wider changes separately.

## 1. Scope first, then the smallest complete change

**Scope before code.** Read the task and the code it touches, then list every place the change must reach: callers, tests, fixtures, config, exports, and the other repository when a contract between API and App changes. When a signature, return value or behaviour changes, grep every caller. That list is the scope; extra features are not.

**Take the first option that fully works:**

1. **Does it need to exist?** Skip options and flexibility nobody asked for, and name what you skipped in one line. A vague request gets the smallest version that does the core job.
2. **Already in this codebase** (helper, component, service, pattern)? Use it the way the surrounding code does.
3. **The standard library or the platform does it?** Use it, unless the project has its own: a house component beats a native widget.
4. **An installed dependency does it?** Use it. Never add a dependency for a few lines; a new one needs a reason the user agrees with.
5. Otherwise, the minimum code that works.

- **Lazy about the solution, never about the change.** Finish every part the task needs, including the callers, tests and fixtures your change breaks.
- **Deletion beats addition.** Between fixes that work, prefer the one that removes code.
- **Short means readable.** A one-liner that needs decoding is not short. Between options of equal size, take the one that is correct on edge cases.
- **Bugs are fixed at the root, once:** in the shared code, not in the one caller that reported it.
- **Code you move or merge keeps its error handling and validation.**
- **Risky logic leaves a test.** New or fixed logic with a branch, a parser, money, permissions or data writes gets one test that fails when it breaks; without a test setup, an assert-based self-check or exact manual steps. One good test, not coverage; trivial changes need none.
- **Known limits are written down.** A deliberate shortcut gets a comment in the house style with the form `shortcut: <the limit>, <when to upgrade>`, so it is a decision on record, not hidden debt.
- **Never cut** to make a change smaller: validation at trust boundaries, error handling that prevents data loss, security, accessibility, anything the user asked for.

## 2. Clean code, everywhere

- **One job per unit.** A file, component, function or class does one thing you can name in one sentence. If the name needs "and", split it.
- **Size as a signal, not a law.** Around 300 lines for a component or module, 40 for a function, is where you stop and ask whether it does more than one job. Split by responsibility, never by line count alone, and never into helpers that exist only to make a function shorter.
- **Names that explain.** Domain words from the codebase (`reservation`, `idStatusReservation`), verbs for functions (`getReservationRow`, `assertReservationAccess`), booleans as questions (`canConfirm`, `isLoading`). No abbreviations the team does not already use.
- **No magic values.** Status ids, permission codes, limits and module ids live in a constants file with a comment that says which table or rule they mirror.
- **Guard clauses over nesting.** Validate and return or throw early; keep the happy path flat.
- **No duplication.** The second time logic appears, extract it (helper, hook, shared query fragment). Shared between modules owned by others: propose it, don't move their code.
- **Pure where possible.** Formatting, mapping and validation as pure functions in their own file; side effects (I/O, state) at the edges.
- **Comments say why, not what.** Explain intent, a constraint or a trap. Follow the house comment style (for example `// ?:` notes). Delete commented-out code.
- **Language.** Code, identifiers and comments in English unless the repository clearly uses another; user-facing text in the users' language (Spanish for our projects).
- **Errors are explicit.** Never swallow an error silently; never show internal error messages to users; log with enough context to debug.

## 3. Frontend (React)

Default layout for a page or feature folder; match the house if it differs:

```
FeatureName/
  index.js            composition only: wires hooks, layout and components
  Services.js         API calls for this feature (the project's HTTP helper)
  constants.js        statuses, permission codes, options, limits
  hooks/              useFeatureData.js, useFeatureActions.js ... (state, data, side effects)
  utils/              pure helpers: formatters, mappers, validators
  styles/styles.js    page-level styles, when the house keeps them in a styles folder
  Components/         presentational pieces, each with its own small colocated styles
```

- **`index.js` composes, hooks think.** Data loading, filters, request bookkeeping and action flows live in custom hooks; the page reads like a description of the screen.
- **Styles.** Page-level styles follow the house location (a `styles/` folder when sibling pages use it). Small component styles stay colocated with their component. Use the project's styling system and theme tokens (spacing, palette, typography); no hard-coded colours or sizes when a token exists. Do not migrate styling systems inside a feature.
- **Shared components are read-only.** Reuse them as they are; if one blocks you, propose the change and its blast radius.
- **State.** Keep it as local as possible; derive instead of duplicating (`useMemo`); stable references for props that heavy children compare (`useMemo`/`useCallback` where it matters, not everywhere); stable `key`s.
- **Every state is designed.** Loading, empty, error (with a way out), success, permission-limited and disabled-with-reason.
- **Async safety.** Ignore stale responses, don't set state after unmount, never show a change as done before the server confirms it.
- **Accessibility.** Semantic elements, labelled inputs, visible focus, keyboard path, 44 px targets, colour never the only signal.

## 4. Backend (Node / Express style APIs)

- **Layering.** routes → controller → model. Routes only wire middleware and handlers. Controllers validate input, check permission and access, orchestrate and shape the response. Models only talk to the database.
- **New feature, own files.** Add `featureRoutes/Controller/Model` and a constants file instead of growing another team member's large files; the only shared touch is registering the router.
- **Input.** Allowlist the fields you accept; coerce and validate types (ids to positive integers, dates to a strict format, strings trimmed and length-limited). Never trust scope flags sent by the client.
- **Authorization.** A permission per action, plus an access check on the specific record. Check before opening a transaction.
- **Writes.** Inside a transaction; guard the expected state in the `WHERE` and read the affected-row count; record the audit/timeline entry in the same transaction; roll back safely on any error.
- **Queries.** Parameters only (`@param` or the driver's equivalent); never interpolate client values. Explicit column lists. Check the query helper's success flag if it does not throw.
- **Errors.** Use the project's error types (for example business vs. process errors) and let the central handler shape the response; no raw `error.message` to the client.
- **Responses.** Follow the house contract exactly (status codes, envelope, field names); return the fresh record after a change so the client doesn't refetch everything.

## 5. SQL scripts and migrations

- Header: what changes, locks/impact, how to verify, how to roll back (with real values, ready to paste).
- Idempotent: safe to run twice; check existence before inserting.
- Guards that abort with a clear error when the target database is not in the expected state.
- One transaction, `XACT_ABORT ON`, `TRY/CATCH` with `THROW`, and clean up session settings in the `CATCH`.
- Test data and local helpers never go in the versioned migration.

## 6. Diff hygiene

- **Minimal diff.** Touch only what the task needs. Never reformat a whole file you edit partially; respect its indentation, quotes and line endings (CRLF/LF).
- **Prove it is unused before deleting.** Grep the whole tree first, including tests, fixtures, config and string or dynamic references.
- **No noise.** No editor settings, lock files changed by accident, debug logs or stray files.
- **No tool attribution** in code, comments or commits.
- For commits and pull requests, follow the `git-conventions` skill.

## 7. Reviewing

For every review of a diff, branch or module:

- **Read past the diff.** The callers of every changed function, what it calls, and its tests. A change can break code it does not touch.
- **Know the expected load.** Find it in the repository (README, deploy config, how it is used): one person running a script, or many users and processes at once. Judge scale against it and say which load you assumed. Typical breaks at scale: check-then-write races, the same work done by every process, lists or memory that only grow, a query per item, O(n²) on large input, per-process state that must be shared.
- **No concrete case, no finding.** Every finding names the input or situation that produces the wrong result. Re-read the lines to confirm it: the caller exists, the value can really be empty, the code is really unused.
- **A marked `shortcut:` is a decision**, not a finding, unless the expected load already crosses its limit.
- **Smallest fix that works**, preferring fixes that delete code. Never add layers, frameworks or config the problem does not need.
- **No style taste, no "consider", no vague worries.**
- **Every finding says** what the code does, the problem, the fix and what happens if it is skipped. Number findings across all severities so the user can answer "fix 2 and 5". Close with what you could not check.

## 8. Definition of done

Before reporting a coding task as finished:

- [ ] Every caller, test, fixture and config the change reaches was updated.
- [ ] Follows the house pattern of the closest sibling, or the deviation is explained.
- [ ] Each new file has one job; no function or component is doing several.
- [ ] No magic values, duplication, dead code or commented-out code.
- [ ] Inputs validated, permissions and access checked, errors handled (backend).
- [ ] Loading, empty, error and permission states handled (frontend).
- [ ] Syntax check, lint and build pass for the touched files (report what you could not run).
- [ ] Exercised for real: requests, screens or tests, including at least one failure path.
- [ ] Risky logic has a test that fails when it breaks, or a self-check or manual steps.
- [ ] Diff reviewed line by line: only intended changes, line endings preserved.
- [ ] The report names what was skipped or not checked, and any risk the user must know.
