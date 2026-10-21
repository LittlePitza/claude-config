---
name: code-standards
description: Shared coding standards for every member that writes or reviews code - the working method, scope and the smallest complete change, clean code and readability, comments, the English/Spanish split, React/frontend layout, Node/Express API layering, SQL scripts, diff hygiene, self-review, reviewing and a definition of done. Read before writing, refactoring or reviewing code in any repository.
---

# Code standards

One way of writing code for the whole crew, so that a file written by Rivet, Neon, Xenon or Ferret looks like it was written by the same careful developer. Short version: **understand before you write, follow the house, keep each file to one job, make the code read top to bottom without help, handle every state and every error, review your own diff, and prove it works.**

Real examples, good and bad, live next to this file: `references/comments.md` (open it before writing the first comment of a task) and `references/readability.md` (open it when a rule below is not clear enough to apply).

## 0. Precedence

1. **The repository's own rules win**: its CLAUDE.md, README, CONTRIBUTING, lint and format config, and the skill dedicated to that repository (for example `dragon-bg`).
2. **Then the house pattern**: what the closest sibling module already does. Read two or three neighbours before creating anything.
3. **When the house is inconsistent** (half the modules do A, half do B), pick the option that is closer to these standards, apply it consistently inside the module you are building, and say so in your report.
4. Otherwise, the defaults below.

Never "fix" the whole repository to match these standards as a side effect. Apply them to what you build or touch; propose wider changes separately.

## 1. The method

Every coding task, however small, goes through these steps. Skipping one is how clear rules turn into messy code.

1. **Understand.** Restate the task in one sentence: who needs what, and what "done" looks like. If you cannot, the brief is incomplete: report what is missing instead of guessing.
2. **Map the house.** Read the two or three closest siblings (same layer, same kind of screen or endpoint), the shared helpers they use and the recent commits. Write down, for yourself, the pattern you will copy: file layout, naming, how input is validated, how errors and responses are shaped, how data is loaded, how styles are done.
3. **Design in five lines.** Before the first edit, list the files you will create or change and the one job of each. A file that would get a second job is split now; logic that two files would need is given one home now. Name the risky part (a write, a permission, a race, a state transition, a stale response) and how you will prove it.
4. **Build in thin slices.** A pure helper with its test, then the data access, then the orchestration, then the screen. Run what exists after each slice (syntax check, test, request, screen) instead of writing everything and debugging at the end.
5. **Self-review** (section 11) with the diff in front of you, as if someone else had written it. Fix what you find before anyone else sees it.
6. **Prove and report.** Exercise the change for real, including a failure path, and report with real output. What you did not run is "no ejecutado".

## 2. Scope first, then the smallest complete change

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

## 3. Clean code and readability

- **One job per unit.** A file, component, function or class does one thing you can name in one sentence. If the name needs "and", split it.
- **Size as a signal, not a law.** Around 300 lines for a component or module, 40 for a function, is where you stop and ask whether it does more than one job. Split by responsibility, never by line count alone, and never into helpers that exist only to make a function shorter.
- **Names that explain.** Domain words from the codebase (`reservation`, `idStatusReservation`), verbs for functions (`getReservationRow`, `assertReservationAccess`), booleans as questions (`canConfirm`, `isLoading`), handlers as `handleX` in React. No abbreviations the team does not already use. A name is wrong when the reader needs the comment next to it to understand it.
- **No magic values.** Status ids, permission codes, limits and module ids live in a constants file with a comment that says which table or rule they mirror.
- **Guard clauses over nesting.** Validate and return or throw early; keep the happy path flat.
- **No duplication.** The second time logic appears, extract it (helper, hook, shared query fragment, style recipe). "The second time" includes your own new files: before reporting, grep your diff for repeated blocks (section 11). Shared between modules owned by others: propose it, don't move their code.
- **Pure where possible.** Formatting, mapping, rules and validation as pure functions in their own file, with no I/O imports, so they can be tested without a database or a browser; side effects (I/O, state) at the edges.
- **Errors are explicit.** Never swallow an error silently: a deliberate "continue anyway" has a log line with context and a comment saying why it is safe. Never show internal error messages to users. Log with enough context to debug.
- **Parse and validate at the boundary**, once (request body, database JSON, storage, environment, API response in the front), and pass clean values inward. Code further in never re-checks what the boundary guaranteed, and never trusts what it didn't.

**Readable means these, and each one is checkable:**

- Lines up to 110 characters; one statement per line. A condition, a ternary or an arrow body that needs the full width goes on several lines or into a named helper.
- `===` and `!==` in new code, even where the house uses `==`.
- No nested ternaries, no `&&` chains used for side effects, no `else` after a `return`.
- A condition with more than two parts gets a name: `const canFinish = isActive && isAllowed && !hasPendingCards;`.
- Order inside a file: imports, constants, small private helpers, the main export, then helpers exported for others. A reader goes top to bottom without jumping.
- Consistency inside a file beats preference: quotes, semicolons, trailing commas, comment markers and import order match the neighbouring lines, even when the house is inconsistent elsewhere.
- No side effects during render (React) and nothing at module load that can fail (Node), other than building constants.
- Never read a library's private or undocumented members (`transaction._acquiredConnection`). Track the state you need yourself (`let begun = false;`) or use the documented API.

## 4. Comments

A comment is for a reader who is not you and does not have your context. It earns its place only when the code cannot say it.

**Write a comment when:**

- The *why* is invisible: a business rule, a constraint from another system or table, a trap you hit, a deliberate deviation from the obvious.
- A unit has a contract the caller must know: what an exported function, hook or module expects and returns, and what the caller must do (mount a dialog, reload, read `affectedRows` right away).
- A value mirrors something elsewhere (a table, a constant in the other repository, a rule in another module): say where, so both change together.
- A shortcut was taken: `shortcut: <the limit>, <when to upgrade>`.

**Never write a comment that:**

- Narrates what the next line does. If the code needs narration, rename or restructure it.
- Is longer than the code it explains, unless it is the contract of an export.
- Repeats the task brief, the plan step, the commit message or the ticket.
- Is commented-out code, a `TODO` without an owner and a trigger, or a note to yourself.

**Shape:**

- English. One or two lines, full sentences ending with a period. Up to four lines only for a contract comment above an export.
- Use the house markers when the house has them. The Helpdesk repositories use `// ?:` for explanations, `// !:` for traps and warnings and `// *:` for important notes: every explanatory comment in a file carries the same marker; never mix plain `//` and `// ?:` for the same purpose in one file. Without a house marker, plain `//`.
- Where the house writes JSDoc for exports, write JSDoc (`@param`, `@returns`, `@throws`); otherwise a contract comment in prose.
- Immediately above the line or block it explains, never trailing a long line.
- When you change the code, change or delete the comment. A stale comment is worse than none.

Examples from real code: `references/comments.md`.

## 5. Language

| What | Language | Rule |
|---|---|---|
| New identifiers, file names, comments, commit messages, test names, log messages | English | Logs are for developers: a Spanish log in an English file is noise. |
| User-facing text: UI labels, dialogs, validation messages, the `message` an API returns for users | Spanish (Mexico) | Short, specific, the words the product already uses for the same thing. |
| Identifiers that mirror a database column, an API field, a shared component's props or a house helper you call | The house name, as is (`idProyecto`, `fechaInicio`, `logedUser`) | Mirroring means the value really crosses that boundary. Copying a local name from a sibling file (`const Servicios`) is not mirroring: use the English name. |
| Domain words without a good English equivalent (`folio`, `condominio`) | The domain word | One spelling across both repositories. |

## 6. Frontend (React)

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

- **`index.js` composes, hooks think.** Data loading, filters, request bookkeeping, focus management and action flows live in custom hooks; the page reads like a description of the screen.
- **Shared mechanics live once.** The machinery every data hook needs (latest request wins, mounted guard, silent reload) is one hook in `hooks/` that the feature hooks use, not a block copied into each of them. The same for style recipes (`styles/`: surfaces, link hover, truncation) and formatters (`utils/`).
- **API names stop at one mapping function** per response (`toWorkspace`, `toItem`): components read the page's own names, so a field renamed in the API changes one line.
- **Refs hold DOM nodes and values that must not trigger renders.** Assigning `ref.current = fn` during render to get "the latest callback" is a hidden effect: wrap it in one small `useLatest` hook with a comment, or give the callback the right dependencies.
- **Styles.** Page-level styles follow the house location (a `styles/` folder when sibling pages use it). Small component styles stay colocated with their component. Use the project's styling system and theme tokens (spacing, palette, typography); no hard-coded colours or sizes when a token exists. Do not migrate styling systems inside a feature.
- **Shared components are read-only.** Reuse them as they are; if one blocks you, propose the change and its blast radius.
- **State.** Keep it as local as possible; derive instead of duplicating (`useMemo`); stable references for props that heavy children compare (`useMemo`/`useCallback` where it matters, not everywhere); stable `key`s.
- **Every state is designed.** Loading, empty, error (with a way out), success, permission-limited and disabled-with-reason.
- **Async safety.** Ignore stale responses, don't set state after unmount, never show a change as done before the server confirms it.
- **Accessibility.** Semantic elements, labelled inputs, visible focus, keyboard path, 44 px targets, colour never the only signal, async results announced (`aria-live`).

## 7. Backend (Node / Express style APIs)

- **Layering.** routes → controller → model. Routes only wire middleware and handlers. Controllers validate input, check permission and access, orchestrate and shape the response. Models only talk to the database.
- **Pure rules in their own module, I/O in another.** A module that can be unit tested without a database (permission decisions, business rules, formatting) imports no models. A module that reads or writes the database says so in its name. No modules that only re-export another module's functions: the import tells the reader where a function lives.
- **New feature, own files.** Add `featureRoutes/Controller/Model` and a constants file instead of growing another team member's large files; the only shared touch is registering the router.
- **Input.** Allowlist the fields you accept; coerce and validate types (ids to positive integers, dates to a strict format, strings trimmed and length-limited). Never trust scope flags sent by the client.
- **Authorization.** A permission per action, plus an access check on the specific record. Check before opening a transaction.
- **Writes.** Inside a transaction; guard the expected state in the `WHERE` and read the affected-row count right after; record the audit/timeline entry in the same transaction; track whether the transaction began yourself to decide on rollback; after a commit, a failed re-read is logged and never reported as a failed action.
- **Queries.** Parameters only (`@param` or the driver's equivalent); never interpolate client values. Explicit column lists. Check the query helper's result after every call when it does not throw, and turn a failure into the project's error type with a user-safe message.
- **Errors.** Use the project's error types (for example business vs. process errors) and let the central handler shape the response; no raw `error.message` to the client.
- **Responses.** Follow the house contract exactly (status codes, envelope, field names); return the fresh record after a change so the client doesn't refetch everything.

## 8. SQL scripts and migrations

- Header: what changes, locks/impact, how to verify, how to roll back (with real values, ready to paste).
- Idempotent: safe to run twice; check existence before inserting.
- Guards that abort with a clear error when the target database is not in the expected state.
- One transaction, `XACT_ABORT ON`, `TRY/CATCH` with `THROW`, and clean up session settings in the `CATCH`.
- Test data and local helpers never go in the versioned migration.

## 9. Diff hygiene

- **Minimal diff.** Touch only what the task needs. Never reformat a whole file you edit partially; respect its indentation, quotes and line endings (CRLF/LF).
- **Prove it is unused before deleting.** Grep the whole tree first, including tests, fixtures, config and string or dynamic references.
- **No noise.** No editor settings, lock files changed by accident, debug logs or stray files.
- **No tool attribution** in code, comments or commits.
- For commits and pull requests, follow the `git-conventions` skill.

## 10. Reviewing

For every review of a diff, branch or module (the delivery bar, architecture principles and scoring live in `references/quality-bar.md`; apply it in full):

- **Read past the diff.** The callers of every changed function, what it calls, and its tests. A change can break code it does not touch.
- **Know the expected load.** Find it in the repository (README, deploy config, how it is used): one person running a script, or many users and processes at once. Judge scale against it and say which load you assumed. Typical breaks at scale: check-then-write races, the same work done by every process, lists or memory that only grow, a query per item, O(n²) on large input, per-process state that must be shared.
- **No concrete case, no finding.** Every finding names the input or situation that produces the wrong result. Re-read the lines to confirm it: the caller exists, the value can really be empty, the code is really unused.
- **A marked `shortcut:` is a decision**, not a finding, unless the expected load already crosses its limit.
- **Smallest fix that works**, preferring fixes that delete code. Never add layers, frameworks or config the problem does not need.
- **No style taste, no "consider", no vague worries.** The checkable rules in sections 3 to 5 are not taste: a violated one is a finding with its line.
- **Every finding says** what the code does, the problem, the fix and what happens if it is skipped. Number findings across all severities so the user can answer "fix 2 and 5". Close with what you could not check.

## 11. Self-review, before reporting

With the full diff in front of you (`git diff` plus the new files), answer each question honestly. Fix; don't explain away.

- Can a reader understand each file top to bottom without opening another one? Where not: is it a name, a missing contract comment or a split that is needed?
- Did I write the same block twice? Grep the new files for the lines you remember typing more than once (`grep -n "lastRequest\|mounted.current" hooks/*.js`).
- Is there a line over 110 characters, a `==`, a nested ternary, a side effect during render, a private member of a library, a swallowed error without log and comment?
- Does every comment say something the code does not? Does every explanatory comment in a file use the same marker?
- Is every new identifier English, every user-facing string Spanish, every log English?
- Does each file still have one job? Is any function over ~40 lines doing two?
- Did I check the result of every call that can fail silently (query helper, `affectedRows`, response status)?
- Does the change follow the pattern of the closest sibling, or does my report say where and why it deviates?
- What did I not run? It goes in the report as "no ejecutado".

## 12. Definition of done

Before reporting a coding task as finished:

- [ ] Every caller, test, fixture and config the change reaches was updated.
- [ ] Follows the house pattern of the closest sibling, or the deviation is explained.
- [ ] Each new file has one job; no function or component is doing several.
- [ ] No magic values, duplication (including inside the new files), dead code or commented-out code.
- [ ] Comments follow section 4; language follows section 5.
- [ ] Inputs validated, permissions and access checked, errors handled (backend).
- [ ] Loading, empty, error and permission states handled (frontend).
- [ ] Syntax check, lint and build pass for the touched files (report what you could not run).
- [ ] Exercised for real: requests, screens or tests, including at least one failure path.
- [ ] Risky logic has a test that fails when it breaks, or a self-check or manual steps.
- [ ] Self-review (section 11) done; diff reviewed line by line: only intended changes, line endings preserved.
- [ ] The report names what was skipped or not checked, and any risk the user must know.
