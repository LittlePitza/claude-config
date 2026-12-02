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
   - **Finding the repo by name on this machine turns up decoys.** A broad filename search for a repo (e.g. `find / -iname "<repo>*"`) also matches skill-bundled copies under `skills/`, backup snapshots and handoff docs that share the repo's name but are not the working tree. Filter candidates to paths that are an actual git repo or worktree (`git -C <path> rev-parse --is-inside-work-tree`, or just look for a live `.git`) before reading or editing anything in them; editing a skill's bundled copy instead of the real worktree silently produces no effect on the real repo.
   - **A record's current state is not proof a code path produces it.** Before assuming a status, flag or field is set by some flow you haven't found, grep the whole `src/` for every write of that value (the enum/constant, not just its name). If no controller or model writes it, check `local-db/seed-*.sql` or fixtures: seeded demo rows can sit in states no running code ever produces, and building a feature to match one is building on a fiction.
   - **A handoff or plan's suggested test path is a guess, not the house.** Before creating `*.test.ts` where a design doc says to, read the test runner's own config (`vitest.config.ts`/`jest.config.*` `include`/`testMatch` globs) and list the existing test files for that feature. A flat `tests/unit/<feature>-<topic>.test.ts` convention with dozens of siblings beats a colocated `src/.../file.test.ts` the handoff proposed if the runner doesn't even index that path; follow the runner and the siblings, and note the deviation from the handoff in your report.
3. **Design in five lines.** Before the first edit, list the files you will create or change and the one job of each. A file that would get a second job is split now; logic that two files would need is given one home now. Name the risky part (a write, a permission, a race, a state transition, a stale response) and how you will prove it.
4. **Build in thin slices.** A pure helper with its test, then the data access, then the orchestration, then the screen. Run what exists after each slice (syntax check, test, request, screen) instead of writing everything and debugging at the end.
5. **Self-review** (section 11) with the diff in front of you, as if someone else had written it. Fix what you find before anyone else sees it.
6. **Prove and report.** Exercise the change for real, including a failure path, and report with real output. What you did not run is "no ejecutado". When Jest cannot import the touched module (an ESM-only dependency it can't transform, e.g. `node-fetch` pulled in through Firebase), don't call it untestable: `references/node-esm-verification.md` has the native-Node workaround.
   - **Verifying a `.ps1` edit on Windows**: `powershell.exe -File` reliably hangs this terminal tool waiting on an approval that never comes, no matter the flags. `references/powershell-verification.md` has the `pwsh`-based workaround, plus a balance-diff fallback for when no invocation is reachable.
   - **Asked to report on or confirm work you have no memory of doing** (a teammate or lead asks for "your phase N report", your lint results, your test accounts): never answer from the claim alone. Open the real repo (`git status`, `git diff --stat`, file `stat`/mtimes against the dates you were told) and re-derive the report from what is actually there; state plainly that you verified now rather than recalled. A missing `.env`/`.eslintrc`/seed file is the repo's state, not something to invent plausible values for.
   - **A dev server refuses to start with `EADDRINUSE`/"address already in use"**: that is not a failure, it means an instance is already running (often left up by the work you are verifying). Hit the port directly (`curl`, open it in the browser) and use that live instance instead of fighting to bind a second one.
   - **A fresh worktree/clone has no `.env`** when the repo gitignores it and nothing checks one in: an integration suite that imports auth/mail/env validation (directly or through a chain like `db.ts` → `auth.ts` → `mail`) throws `EnvError` before a single test runs. This is a local setup gap, not a broken test or a broken tool: write a local `.env` with dummy, non-secret values shaped like `.env.example` (e.g. `MAIL_DRIVER=memory`, a 32+ char placeholder for any `min(32)` secret, drop optional keys with an empty-string value instead of leaving them blank since `z.string().min(1).optional()` rejects `""`) and rerun. Never put a real credential in it, and don't report the missing `.env` as a product defect. **Reviewing read-only** (no writes inside the repo): pass the same dummy values inline instead (`DATABASE_URL=... BETTER_AUTH_SECRET=... pnpm test`) and report both runs, the failing one and the green one, so the failure is shown to be environment-shaped.
   - **Before running an integration suite, read its global setup.** Suites that call `resetDatabase` wipe whatever database the env points at; when the setup spins a throwaway container (testcontainers) unless a `TEST_DATABASE_URL`-style variable is set, run the single relevant file with that variable unset (`env -u TEST_DATABASE_URL pnpm vitest run --project integration <file>`, needs Docker) so it can never touch the dev database.
   - **A full test-suite run fails somewhere you didn't touch**: don't report it as caused by your change, and don't silently drop it either. Run the single failing file on its own, then again with your new files absent (a fresh worktree has none of your untracked files yet, so a first run before you add anything is the cleanest proof; otherwise check that the failure is environment-shaped, e.g. a missing `.env`/`DATABASE_URL` that every file in that suite would also hit). Report it by name as pre-existing and unrelated, with the real output, instead of staying silent about a suite that isn't fully green.
   - **Local-only lab credentials committed in a seed script or local-dev README** (a comment like "password for all test accounts: X, local lab only, never reuse") are fixtures, not secrets: type them directly to log in and verify a screen. This is different from a real account's password, which always goes through the vault and is never typed or guessed.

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
- **Prove the test can fail.** For the risky rules (auth gate, personal-data deletion, a scope filter), back up the file, break the rule on purpose (drop the `deleteMany`, skip the `banned` check), run only that test file, confirm exactly those cases go red, then restore from the backup and re-check `git diff --stat`. A green test that never failed proves nothing; report the mutation in one line.
- **Write actions take the final state, not a toggle** (`setX(id, wanted: boolean)`, not `toggleX(id)`): a double click or a late retry cannot flip the result the wrong way, and both branches are idempotent. For an insert guarded by a unique key, treat the unique violation (Prisma `P2002`) as success instead of check-then-insert, and test it with two `Promise.all` calls that must leave one row.
- **When logic splits between a query and a pure helper, the query's own filter/dedup rules need their own test.** A unit test that hand-builds rows and feeds them to the pure helper proves the helper's math, not that the query selected the right rows in the first place (an `OR` across two relations, a status exclusion, a date cutoff). If the test setup has an integration tier with a real or containerized database, add a case per rule there (one row that should match each way, one that should not), named for what it proves; a reviewer should be able to say "this rule has no test" and have it be false.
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
- **Authorization.** A permission per action, plus an access check on the specific record. Check before opening a transaction. **Read access is not write access.** When a shared access-check helper (the one every write route calls) needs to widen for a read-only convenience ("also let me see what I created"), add an explicit mode/option with a safe default that keeps the old, narrower behavior (e.g. `{ mode = 'write' }`, `{ includeCreated = false }`) instead of broadening the one function every write path shares — a read convenience must never silently become a write privilege. Grep every caller of that helper (chat gates, sockets, dashboards, attention trays) before widening it; it is reused far past the two call sites you were told to touch.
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
- Prove it in a local/Docker database before reporting: run it twice (idempotency), trip each guard on purpose, run the rollback, then re-apply. Report that real output; never run it on a shared database.
- Prove a data/catalog script through the application's own read path (call the model or permission function the API uses, against the local DB), before and after: a row that exists is not proof the app sees it.
- **A new table that holds personal data reaches every privacy path in the same change:** the account export, the account deletion/anonymization (explicit delete inside its transaction, with the FK cascade as backup), the integration suite's table-reset list (children first), and every hand-rolled mock of the DB client in unit tests (they enumerate models and break on the new call). Grep for an existing per-user table (e.g. its model name) to find all of them, and cover export + deletion + the other user's rows untouched in an integration test.
- **ORM-managed migrations (Prisma etc.)**: generate the SQL from the tool against a disposable DB, never hand-write it, and still prove apply / no drift / rollback / re-apply. Recipe: `references/sql-migrations.md` (section "Prisma + MySQL/MariaDB").
- Schema changes (DDL) and permission/catalog data scripts have their own traps: Sch-M locks that queue behind NOLOCK reads, compile-time column resolution, backfills that must stay reversible, grants that need a module link to be visible. Recipes, guard-tripping and the local Node harness: `references/sql-migrations.md`.

## 9. Diff hygiene

- **Minimal diff.** Touch only what the task needs. Never reformat a whole file you edit partially; respect its indentation, quotes and line endings (CRLF/LF).
- **A fuzzy patch tool retried on a mixed-tab/space line compounds instead of replacing.** If a patch-style edit on a line with leading tabs comes back with the old prefix still there (or duplicated), do not retry the same old_string again — each retry can re-match the already-broken line and prepend another copy of the prefix. Re-read the line after the first odd result; if it is corrupted, fix it with a direct script (e.g. Python reading the file as bytes, splitting on the real line ending, replacing the exact line by index, and rewriting with the original line ending) instead of a third or fourth patch attempt.
- **Prove it is unused before deleting.** Grep the whole tree first, including tests, fixtures, config and string or dynamic references.
- **No noise.** No editor settings, lock files changed by accident, debug logs or stray files.
- **Shared worktree, someone else mid-edit:** when a teammate has uncommitted changes in the same working tree (parallel agents, same worktree, different files), stage and commit only your own files by explicit path (`git add path/to/file1 path/to/file2`), never `git add -A`/`git add .`. The other side's unfinished edit is not yours to snapshot or touch. For the same reason, before reporting a lint/typecheck error as pre-existing-and-not-mine, run `git status --short` and confirm the flagged file is not in your own change set.
- **No tool attribution** in code, comments or commits.
- For commits and pull requests, follow the `git-conventions` skill.

## 10. Reviewing

For every review of a diff, branch or module (the delivery bar, architecture principles and scoring live in `references/quality-bar.md`; apply it in full):

- **Read past the diff.** The callers of every changed function, what it calls, and its tests. A change can break code it does not touch.
- **Know the expected load.** Find it in the repository (README, deploy config, how it is used): one person running a script, or many users and processes at once. Judge scale against it and say which load you assumed. Typical breaks at scale: check-then-write races, the same work done by every process, lists or memory that only grow, a query per item, O(n²) on large input, per-process state that must be shared.
- **No concrete case, no finding.** Every finding names the input or situation that produces the wrong result. Re-read the lines to confirm it: the caller exists, the value can really be empty, the code is really unused.
- **A new permission-gated action:** check whether the permission helper has a superuser bypass before claiming "only admins can use it until the grant ships"; without one, nobody can, and the deploy-order note must say so.
- **Tightening a guard on a write path:** grep every route that writes the same state (old duplicated endpoints often skip the guard entirely). When you add an access/scope check to a route, open the screen that lists the rows for it and confirm that list uses the same scope filter; if it shows more, users get a button that now fails, and that is a finding.
- **Widening a listing filter (the reverse case):** when a list query gains an OR/UNION clause for read convenience, every pure action-builder that turns a listed row into UI flags (`canConfirm`, `canEdit`...) was written assuming a listed row already passed the write-scope filter — permission plus status is not enough once rows can appear without it. The action-builder needs an explicit per-row write-access signal (or a superuser override), or the UI offers a button that fails at the real write-time check. The same filter builder is usually shared by more than the one screen in the task (dashboards, attention trays, counters): check each of them, not just the screen named in the brief.
- **Reproduce the bug on the base before trusting a verification of the fix.** Run the same measurement on `main` and on the branch: if `main` already passes, the harness cannot see the bug and proves nothing either way (Playwright's WebKit on Windows, for example, does not draw iOS's native date/time controls, so their intrinsic min-width never shows). Say so and name the environment that can (real iPhone, iOS simulator), instead of passing the fix.
- **Check that the fix touches the branch that actually renders.** A component with several render paths (photo vs. brand fallback, collage vs. single image) only changes where the diff lands; confirm from the user's screenshot and the seed/fixture data which path the reported screen takes. A change on the other path has no concrete case: recommend reverting it.
- **Responsive text fixes: measure at every target width and just past each breakpoint.** `clamp()` with `vw` plus `break-words` can trade a clip for a mid-word break at the narrowest width, and a new `sm:` clamp can make the text shrink when you cross the breakpoint. Measure line count (height vs. `line-height`) at the widths you checked, not just whether it overflows.
- **Frontend review without a runnable app** (no `.env`/DB): an isolated harness in `$TMPDIR` with the component markup, the repo's own CSS compiled by its own Tailwind and real fonts, measured in Playwright for `main` vs. the branch. Recipe: `references/mobile-css-verification.md`.
- **Read-only review of a commit range, the procedure:** `git log --format='%h %an <%ae>%n%B' A..B` (authors, trailers, body format), `git diff --stat A..B`, then dump the full diff to a file and read it in pages instead of printing it. Run the gates on only the touched files, all read-only: `git diff --name-only A..B -- '*.ts' '*.tsx' > list; tr '\n' '\0' < list | xargs -0 npx eslint` (NUL-separated, because paths like `src/app/[locale]/(site)/...` carry brackets and parentheses that break a plain `$(...)` expansion), `npx prettier --check $(git diff --name-only A..B)`, and the unit project. Never pipe the linter into `tail` and report `$?`: that is `tail`'s exit code, not the linter's. On git-bash, `$TMPDIR` inside the terminal may resolve to `/tmp` (the Windows `%LOCALAPPDATA%/Temp`), which native file tools can't open by that name: get the Windows path with `cygpath -w` before reading it.
- **Dead props hide behind JSX spreads.** `<Card {...view.cardProps} />` does not excess-property-check, so a builder can keep computing fields the component never declares (and a component can keep declaring fields it never reads) with typecheck green. For every `xxxProps` object a view-builder returns, diff its keys against the component's prop type and against what the component body actually reads. A hand-written `satisfies {...}` that copies a component's local prop type is a second source of truth: drop it or export the type.
- **A disclosure that swaps a button for the content drops focus.** A `useState` toggle that unmounts the trigger sends focus to `<body>`, so keyboard and screen-reader users must start the form again from the top. Prefer native `<details>/<summary>` (check whether the house already uses it): no state, focus stays on the summary, and the field stays in the DOM, so a value typed and then collapsed still submits.
- **Copy removed in a UI rework is a behaviour change.** A hint that told users what to do past a limit ("for larger groups, contact us") leaves that case with no path once deleted; flag it for whoever owns the mockup instead of passing it as a text edit.
- **Two branches headed to the same `main`:** before recommending a merge order, prove they merge clean together with `git merge-tree --write-tree <branchA> <branchB>` (read-only; exit 0 and a tree id means no conflict). Shared files such as a global stylesheet are the usual collision.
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
