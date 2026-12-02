---
name: dragon-qa
description: "Use when reviewing, judging or simplifying dragon-bg code. Checklist, severity scale, reduction playbook."
---

# dragon-bg — Code quality review

Read `~/.claude/skills/dragon-bg/SKILL.md` too: its §4 rules are the baseline every review checks against.

## 1. Getting the code to review

```bash
cd ~/repos/dragon-bg && git fetch
export GH_TOKEN=$(gh auth token -u LittlePitza)
gh pr list -R LittlePitza/dragon-bg
gh pr diff <n> -R LittlePitza/dragon-bg # PR diff
gh pr view <n> -R LittlePitza/dragon-bg --json title,body,files,commits
git diff origin/main...origin/<branch> --stat # branch
git log -p -1 <sha> # one commit
```
Review read-only from the main clone. To apply changes, create a worktree (`dragon-bg` §9). Post a review on GitHub only when asked (`gh pr review <n> --comment -b ...`; never `--approve` unless told).

## 2. Order of judgement (stop-the-line first)

1. **Correctness** — does it do what the PR/doc says? Edge cases: empty, max, duplicate, concurrent, stale screen, timezone (UTC vs `America/Mexico_City`), DST-free MX, money in cents, rounding.
2. **Security & privacy** — role checked first in every Server Action/route; Zod on every input; client ids validated (1–64); never trust client prices/totals; no secrets/tokens in logs or audit; new personal data covered by export + anonymize + privacy notice; rate limit/honeypot on public forms; `safeNextPath` for redirects.
3. **Data integrity** — lock-first (`SELECT … FOR UPDATE` as first statement) when reading-then-writing; guarded `updateMany` transitions with expected status; audit row in the same transaction; `withRetry` for racy creates; snapshots kept.
4. **Repo rules** (`dragon-bg` §4): `ActionResult` codes, messages es+en, schema portability, Hostinger constraints, caching tags/`Suspense`, admin vs public design split, a11y.
5. **Tests** — pure logic has unit tests; DB invariants have integration tests; flows have e2e; locators unchanged or specs updated. A bug fix comes with the test that would have caught it.
6. **Simplicity & size** — then reduce (section 3).
7. **Readability** — names say what, comments say why (repo style: comments explain constraints, e.g. why the lock is first). Docs updated in the same PR.

## 3. Reduction playbook (fewer lines, same quality)

Apply only when behaviour and clarity are preserved. Prefer deleting over rewriting.

- **Delete** dead code, unused exports/props/params, commented-out code, redundant `else` after `return`, defensive checks the types or Zod already guarantee, re-validation the caller already did.
- **Reuse before writing**: `ok`/`fail` (`lib/result.ts`), `fieldErrors`/`publicValues` (`lib/form.ts`), `cn`, `money.ts`, `time.ts` (`todayInVenue`), `phone.ts`, `csv.ts`, `spreadsheet.ts`, `search.ts`, `seo.ts` (`alternatesFor`), `audit.ts`, `rate-limit.ts`/`form-quota.ts` (`allowSubmission`), `withRetry`/`orderingCustomer`/`Refusal` (`features/preorders/create-order.ts`), admin kit components. Grep before accepting a new helper: `grep -rn "function <name>\|export const <name>" src/`.
- **Data over branches**: lookup maps (`Record<Status, …>`) instead of `switch`/if-chains for labels, variants, transitions (see `button.tsx`, `rules.ts` whitelists).
- **Derive, don't store**: computed phase/status at read time (like `preorderPhase`), `satisfies` selects reused for types (`Prisma.XSelect`), `z.infer` instead of duplicated types.
- **Collapse** near-duplicate functions into one with a parameter only when they change together; three similar lines are cheaper than a premature abstraction (repo rule: no speculative abstractions).
- **Prisma**: one query with `select`/`_count`/`include` instead of N queries; `updateMany` with guard instead of read-check-write when no lock is needed; `createMany` for batches.
- **React**: remove client state that mirrors props or can be derived; drop `useEffect` used for derivation; move non-interactive markup back to the server; replace custom controls with native elements (`<dialog>`, `<details>`, GET forms).
- **Tests**: table-driven `it.each` instead of copy-pasted cases.

Do NOT reduce by: removing a lock/guard/audit/transaction, merging error codes the UI distinguishes, inlining a well-named pure function used in tests, clever one-liners (nested ternaries > 1 level, chained `&&` side effects), dropping types to `any`/`as`, deleting comments that explain a non-obvious constraint, or breaking e2e locators.

Measure: report `git diff --stat` (lines −/+) and `wc -l` before/after for touched files.

## 4. Severity

| Tag | Meaning | Merge? |
|---|---|---|
| **[Bloqueante]** | Bug, security/privacy hole, race/data loss, broken repo rule, failing CI | No |
| **[Debería]** | Missing test, avoidable complexity, duplicated logic, perf issue, unclear naming | Fix in this PR or a follow-up issue |
| **[Opcional]** | Style, taste, micro-reduction | Author's call |

Don't pad: if there are no blockers, say so. Praise is one line, only when specific.

## 5. Output format

```
**Veredicto:** Listo | Listo con cambios | No listo — <una frase>
**Tamaño:** +X / −Y líneas (propuesta: −Z adicionales)

[Bloqueante] 1. <título> — `path:line`
   Problema: … Por qué importa: … 
   Propuesta:
   ```diff
   - …
   + …
   ```
   Verificación: <test que lo cubre / test a agregar>

[Debería] …
[Opcional] …

**Checks:** lint ok/falla · typecheck ok/falla · unit ok/falla · integration (n/a | ok/falla) ← only if actually run
```

Always run what you can (`pnpm lint`, `pnpm typecheck`, `pnpm test`) on the branch in a worktree before claiming checks; otherwise write "no ejecutado".

## 6. Known hotspots (largest files — check first for reduction)

`features/dashboard/queries.ts` (~430), `features/shop/components/cart-page.tsx` (~400), `features/ordering/actions.ts` (~375), `features/game-tables/components/table-form.tsx` (~345), `features/preorders/staff-actions.ts`, `features/game-tables/actions.ts`, `features/ordering/components/table-ordering.tsx`, `features/ordering/live.ts`, `features/menu/actions.ts`. Re-measure: `find src -name '*.ts*' | xargs wc -l | sort -rn | head -20`.

## 7. Patterns log

Add here (edit this file, `~/.claude/skills/dragon-qa/SKILL.md`) every recurring finding: antipattern → fix → files where seen.

- **Copied `sendAfter` (after() + build/send loop + console.error)** → one shared helper in `src/lib/mail` taking a log label; reuse everywhere. Seen: `shop/notify.ts` (exported), `game-tables/notify.ts` (PR #18 copy).
- **Mail on a toggle action (join/leave, follow/unfollow) with no throttle** → an authenticated user can loop it and burn the venue's SMTP daily quota (password/reservation mails then fail). Throttle per (user, entity) or debounce. Seen: PR #18.
- **Near-identical email builders differing only in copy** → one builder + `Record<Change, {subject, line, title}>`. Seen: `playerJoinedEmail`/`playerLeftEmail` (PR #18).
- **Visibility rule re-written in a second query** ("what /jugar shows me" duplicated in a /perfil list) → one `where` builder shared by both, so a link from one list never points to a card the other hides. Seen: `listOwnGameTables` vs `listUpcomingGameTables` (PR #19).
- **Per-item client island for a page-level concern** (one `ScrollToHash` per card) → one instance that reads `location.hash`; shared UI helpers move to `src/components`, not another feature. Seen: PR #19.
- **Seed-account credentials + an API `signIn` copied into every e2e spec** (`process.env.SEED_ADMIN_EMAIL ?? …` in ~15 specs) → export the seed accounts from `tests/e2e/accounts.ts` next to `signInAs` and reuse them; do it as its own cleanup PR, not inside a feature. Seen: `admin-home.spec.ts` (F1b), `home-preview.spec.ts`, `admin-shell.spec.ts`, `catalog.spec.ts`, `menu.spec.ts`…
- **Version-guarded write that awaits the save queue but is not chained on it** (`await flush(); await publish(version)`) → a save fired meanwhile (timer, blur, hide) carries the old version and one of the two answers `stale`. Chain every guarded write on the same queue (`afterSaves(write)`), or freeze the inputs while it runs. Seen: `components/admin/home/use-home-draft.ts` (F1b); expect it again in the F2–F4 editors.

## 8. Local check pitfalls

- The main clone has no `.env`: unit tests then fail with `EnvError` (robots tests). Copy the dummy one from `~/Documents/projects/dragon-bg/.env` into the review worktree (never print it).
- `pnpm` may be `CommandNotFound` in the terminal; use `npx pnpm`.
- `git fetch` without `GH_TOKEN` credential can hang; fetch with a credential helper echoing the LittlePitza token, under `timeout 90`.
- Focus/announcement unit tests (`toHaveFocus`, live-region) flake once under the full suite (`shop-cancel-own-order`, `game-tables-seat-button`); rerun before blaming the PR.
