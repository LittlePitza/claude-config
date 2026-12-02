---
name: dragon-bg
description: "Use when working on the LittlePitza/dragon-bg repo (El Dragón platform). Map, conventions, workflows, pitfalls."
---

# dragon-bg — El Dragón Board Games Grill platform

Private repo `LittlePitza/dragon-bg`, package name `eldragon`. One Next.js app = public site + player PWA + admin, for a board-game café/grill in Juriquilla, Querétaro. Replaces WordPress/WooCommerce and GloriaFood (GloriaFood dies **2027-04-30** — Phase 2 must ship before).

Local clone: `~/repos/dragon-bg`. Default branch `main`.

## 0. Access (private repo)

`gh` has two accounts; the active one (`lhernandez-8`) can NOT see this repo. Use the `LittlePitza` token per command:

```bash
GH_TOKEN=$(gh auth token -u LittlePitza) gh repo view LittlePitza/dragon-bg
GH_TOKEN=$(gh auth token -u LittlePitza) gh pr list -R LittlePitza/dragon-bg
cd ~/repos/dragon-bg && git fetch && git log --oneline HEAD..origin/main
```
If `git fetch` asks for credentials or says `Repository not found` (the cached credential is the other account), pass the token per command without storing it:
```bash
T=$(gh auth token -u LittlePitza); git -c credential.helper= -c "http.extraHeader=Authorization: Basic $(printf 'x-access-token:%s' "$T" | base64 -w0)" fetch origin # same for push
```

## 1. Sources of truth (read these, don't guess)

| Need | File |
|---|---|
| Product goals, phases, original data-model intent | `docs/architecture.md` (Postgres/Supabase mentions = old plan) |
| How every built feature actually works (very detailed, ~76 KB) | `docs/development.md` — sections: Database, Hostinger, Media, Mail, Google sign-in, SEO, Search, Legacy URLs, Menu, CSV imports, Product sheets, WooCommerce import, Events, Reservations, Preventas y pedidos, Accounts, Ordering from the table, Home |
| Deploy, env vars, cron, secrets rotation, domain cut-over | `docs/hostinger.md` |
| Table QR ordering spec | `docs/phase-2a-table-ordering.md` |
| Shop cart/checkout spec (rules R1–R23) | `docs/phase-4-shop-checkout.md` |
| Open game tables «Únete a la mesa» (`/jugar`) | `docs/game-tables.md` |
| Admin UI design | `docs/admin-design.md` |
| Schema (source of truth) | `prisma/schema.prisma` (~1100 lines) + `prisma/migrations/` |
| CI | `.github/workflows/ci.yml` |

`docs/development.md` is long; grep it for the feature name instead of reading it all (`grep -n "^## \|^\*\*" docs/development.md`).

## 2. Stack

Next.js 16 (App Router, Turbopack, `cacheComponents`, `"use cache"` + `cacheTag`/`revalidateTag`), React 19, TS strict (no `any`), Prisma 7 + `@prisma/adapter-mariadb` (pool 5), Better Auth 1.7 (roles `player`/`staff`/`admin`, access control in `src/lib/permissions.ts`), next-intl 4 (es default no prefix, `/en`), Tailwind 4 (`@theme` tokens in `src/app/tokens.css`), Zod 4 at every boundary, nodemailer (`MAIL_DRIVER` smtp|memory|file), sharp (AVIF masters on disk), qrcode, read/write-excel-file, papaparse. Tests: Vitest (projects `unit`, `integration` w/ Testcontainers MariaDB), Playwright + axe, Lighthouse CI (≥95 every category).

Node 24 locally (`.nvmrc`), pnpm 12 via Corepack. **Hostinger builds with Node 22 + npm**, so `package-lock.json` must stay in sync with `pnpm-lock.yaml`.

## 3. Layout

```
src/app/[locale]/(site)/ public: /, menu, ludoteca, juegos/[slug], eventos, tienda, carrito, jugar, reservar, contacto, preventas, pedidos-especiales, aviso-de-privacidad
src/app/[locale]/(account)/ entrar, registro, recuperar, verificar, perfil, completar-perfil, eliminar-cuenta, cuenta-eliminada
src/app/[locale]/admin/ dashboard, cocina, caja, menu, ludoteca, tienda (+pedidos, importar, woocommerce), eventos, reservaciones, mensajes, mesas (+qr), preventas (+registro, distribuidores, importar), negocio, usuarios
src/app/[locale]/m/[token] table QR ordering; pedir/, pedir/[label] ordering from the site
src/app/api/ auth/[...all], uploads, media, cron/[job], health, m/[token]/status, pedir/[label]/status, staff/live, preorders/export|register, account/export, ops/request-info
src/features/<module>/ queries.ts · actions.ts · schema.ts · rules.ts (pure) · components/
   modules: account, catalog(games, products), dashboard, events, game-tables, home, inquiries, menu, ordering, preorders, privacy, reservations, shop, uploads, users, venue
src/lib/ env (Zod), prisma, auth/auth-config/auth-client, permissions, result, form, rate-limit, form-quota, client-address, audit, cache, media, storage, mail/, money, time, phone, csv, spreadsheet, search, seo, og, video, cron/
src/proxy.ts i18n routing + optimistic redirect only (NOT authorization)
messages/{es,en}/*.json copy per namespace (e.g. ordering.json, shop.json, preorders.json, admin.json)
prisma/seed.ts + seed-data/ real menu, 40 games, 4 products, tables M1–M8, admin/staff accounts
tests/unit | integration | e2e
```

URL paths are Spanish (SEO); every identifier is English.

## 4. Engineering rules (enforced by review — follow them)

1. Code/comments/docs/commits in English; UI copy Spanish (MX) via next-intl messages. Transactional emails are Spanish only (outside next-intl).
2. Server Components by default; `"use client"` only on interactive leaves.
3. **Server Action shape:** `requireRole()`/session check FIRST → Zod parse → Prisma (transaction when invariants) → `ActionResult` from `src/lib/result.ts` (`ok(data)` / `fail(code, fieldErrors?, values?)`). Errors are **codes** (`forbidden`, `validation`, `notFound`, `illegalTransition`, `stale`, `rateLimited`, …); the client maps them to messages (`<Namespace>.errors.*`). Add a message for every new code in both `es` and `en`.
4. Authorization lives in code: admin layout + every action check the real session/role. `proxy.ts` is cosmetic. Export routes re-read the session without cookie cache (`mayExport`).
5. Money = integer cents MXN. Timestamps UTC; display/reports in `America/Mexico_City` (`src/lib/time.ts`, `todayInVenue`). Venue-calendar dates as `YYYY-MM-DD` strings.
6. Snapshots: order lines keep name + unit price (+ modifiers JSON); customer orders keep name/email/phone.
7. Every admin/staff write records an `AuditLog` row **in the same transaction**. Never log secrets (e.g. table QR tokens).
8. **Lock-first transactions:** when a transaction depends on current values, the FIRST statement is `SELECT … FOR UPDATE` (`tx.$queryRaw`), then read. MariaDB REPEATABLE READ snapshots at the first plain read. Examples: `lockTable` (game-tables), `lockOrder` (preorders), listing lock in `requestPreorder`, tab lock in ordering. Racy creates use `withRetry` (`features/preorders/create-order.ts`).
9. Guarded transitions: status changes via `updateMany` where status = the one the screen saw (`expected`); 0 rows → `stale`/`illegalTransition`.
10. Ids from the client: validate as string 1–64 before querying.
11. Public forms: honeypot `website` field, per-client quota (`allowSubmission`, salted SHA-256 of right-most `X-Forwarded-For`; never store raw IPs), keep typed `values` on failure, DB calls inside `try`.
12. Emails after the response with `after()`; failures logged, never surfaced. Use `sendAfter(label, id, build)` from `src/lib/mail/send-after.ts` (don't copy it per module). Mails a user can trigger in a loop (e.g. join/leave) get a `FORM_LIMITS` entry gated with `consumeFormQuota` inside the build, keyed by account when friends may share an IP.
13. Schema portability (MySQL/MariaDB ↔ Postgres): `uuid(7)` app-generated string ids, `@db.Text` never indexed, join tables not scalar lists, no `dbgenerated()`, no provider-specific attrs. After `npx auth@latest generate`, replace any `gen_random_uuid() @db.Uuid` with `@default(uuid(7))`.
14. Caching: public reads `"use cache"` + `cacheTag`; mutations `revalidateTag`. Runtime data (clock, cookies, tokens) inside `Suspense` / `connection()` so pages keep prerendering.
15. Hostinger constraints: `next.config.ts` exports a plain object, never sets `output`; no Edge runtime; `proxy.ts` has no `runtime` export; scheduled work = `/api/cron/<job>` with `CRON_SECRET` bearer; nothing persists on disk except `MEDIA_DIR` (absolute in prod).
16. WCAG 2.2 AA (axe runs on every public page — add new pages to `tests/e2e/accessibility.spec.ts`; never disable a rule), 44 px targets, Lighthouse ≥ 95.
17. Privacy (LFPDPPP): any new personal data must be added to the account export (`features/account/export.ts`), the anonymization on delete (`anonymize.ts`, `databaseHooks.user.delete.before`) and the privacy notice.
18. No speculative abstractions, no unused deps, no commented-out code. Conventional Commits with scope = module (`feat(game-tables): …`, `fix(shop): …`), small PRs, `main` protected.

## 5. Commands

```bash
pnpm dev | build | lint (eslint + prettier --check) | format | typecheck (next typegen && tsc)
pnpm test # unit (jsdom)
pnpm test:integration # Testcontainers MariaDB, or TEST_DATABASE_URL
pnpm test:e2e # Playwright on a prod build
pnpm db:migrate | db:deploy | db:seed | db:generate
pnpm import:woocommerce | icons
```
Local DB: `docker run --name dragon-mariadb -e MARIADB_ROOT_PASSWORD=dragon -e MARIADB_DATABASE=dragon -p 3307:3306 -d mariadb:11`, `DATABASE_URL=mysql://root:<pw>@localhost:3307/dragon`. Dev table QR tokens: `/m/dev-table-m1` … `m8`.

CI order: lint → prisma generate → typecheck → unit → migrate deploy → integration → build → e2e → Lighthouse.

## 6. Feature cheat-sheet (details in docs/development.md)

- **Ordering (Phase 2A)** `features/ordering`: `VenueTable`(qrToken) → `Tab` (one open per table via unique `openTableId`) → `Order` (#number; placed→preparing→ready→delivered|cancelled) → `OrderItem`; `StaffRequest` (call_staff/bill/explain_game). Server always prices (`pricing.ts`); client never sends prices. Guest cookie `dragon-guest` (hash stored). Polling with version/ETag/`If-None-Match` (`use-live.ts`, staff 5 s, guest 10 s). `/pedir/[label]` = same page without QR, `Order.source = web` ("Sin QR" badge). Kitchen `/admin/cocina`, counter `/admin/caja`.
- **Shop** `features/shop`: `ShopOrder` "T-1001", received→ready→delivered|cancelled; stock reserved by conditional decrement, restored once; 5-day pickup hold, cron `expire-shop-orders`; `priceChanged` when cart total differs. Cart `localStorage` `dragon:shop-cart`.
- **Preventas y pedidos** `features/preorders`: `Distributor`, `Preorder` (phase computed by `preorderPhase`, no cron), `CustomerOrder` (preorder|special; folio `PV-`/`PE-YYMMDD-NICK-NN`), `CustomerOrderPayment`. Pure `workflow.ts` state machine. Excel import/export with campaign/restock slug rules (`import-targets.ts`, `slug.ts`). Costs/profit admin-only.
- **Game tables** `features/game-tables` (`/jugar`): `GameTable` + `GameTablePlayer` (host is never a row). Limits in `rules.ts`: start ≥1 h & ≤60 days ahead, ≤8 h, venue open, ≤3 open per host, seats 2–20. Emails in `notify.ts`/`emails.ts` (host on join/leave, players on cancel, host too when staff cancel; no time-change mail since the schedule freezes once someone joins). Visibility for host/players (open until end, cancelled until start) is ONE builder `shownTo` in `queries.ts`, shared by `/jugar` and «Mis mesas» (`/perfil#mis-mesas`, `listOwnGameTables`, PR #19); `PublicGameTable.left` carries seats left. Slice 2 pending (status in `docs/game-tables.md`): admin screen, `gamePassNote` (not in schema yet), floor map (needs owner's «MÓDULO DE MESAS DE JUEGO» doc).
- **Reservations** `features/reservations`: public rules in `rules.ts` (≥1 h, ≤60 d, ≤20 people, venue open +1 h, 15-min steps); staff skip rules. Statuses pending→confirmed→seated→completed.
- **Accounts**: Better Auth over HTTP for public auth forms (rate limits); players need nickname + WhatsApp (`/completar-perfil`); `safeNextPath`; deletion via emailed token + anonymization hook. Client address header `x-dragon-client-address` (Hostinger sends multi-entry XFF; right-most is the visitor).
- **Media**: `/api/uploads` (staff), sharp decodes bytes, AVIF master ≤1600 px under `MEDIA_DIR`, served `/media/<key>` immutable.
- **Catalog**: games (ludoteca) and products; CSV imports with preview + one transaction + `ImportJob`; search `rankBySearch` in app code (accent/plural folding, typo tolerance ≥6 letters).
- **Home builder** `features/home` (`/admin/inicio`, decisions in `docs/home-builder.md`): `HomeLayout` (draft JSON + `version`, lock-first, audited) → published `HomeRevision`. Each `blocks/*.tsx` is `defineBlock({ fields })` with `field.text | textarea | link` (`fields.ts`); copy is stored only when it differs from the default and resolves owner-locale → owner-Spanish → next-intl default. Stored documents are read with the lenient `readConfig`: a field that stops validating renders its default and the block stays (so never shrink a `max` or drop a link target without that in mind). Save/publish answer `fieldErrors` keyed `blocks.<i>` / `blocks.<i>.<field>` (`tooLong`, `link`, `invalid`, `hero`, `max`…). Link targets: closed list in `links.ts` (`isHomeHref`; https only, never `javascript:`/`//host`/`/admin`). Owner copy is always a React text child, and every element that renders it carries `wrap-anywhere` (per element, never on a page wrapper or the shared `Button`), else one long word scrolls `/` sideways at 390 px. The editor form (`block-form.tsx`) replaces the list while open, so `list "Secciones"` locators only work in list view. The registry is `server-only`: the admin page hands the client plain `EditorField` descriptors. The home OG card follows the published hero (`hero-copy.ts`).
- **SEO**: `SITE_INDEXABLE=true` only in prod; `alternatesFor`; JSON-LD Restaurant/Event/Product; OG images via `src/lib/og.tsx`; legacy WooCommerce URLs → 308.

## 7. Pitfalls

- Windows `pnpm build` "Failed to load native binding … DACL" → `SWC_NATIVE_BINDING_CACHE=<repo>\.swc-cache` in `.env.local`.
- A manual `pnpm build` fails at "Collecting page data … EnvError: MEDIA_DIR" because production mode needs an absolute `MEDIA_DIR`; set it for the shell (`$env:MEDIA_DIR = "<worktree>\.media"`). Playwright's webServer already passes one.
- Local `pnpm test:e2e`: the Playwright process does not read `.env`, so export only `DATABASE_URL` in the shell (never the whole `.env`: its `NODE_ENV` breaks `next build`). With `E2E_PORT` ≠ 3000, mailed links (`BETTER_AUTH_URL`/`NEXT_PUBLIC_SITE_URL` = :3000) break account.spec, while overriding them breaks seo.spec (expects :3000); 10 workers on a loaded machine flake admin-tables/table-ordering-staff (pass with `--workers=2`). Filtering files still runs every desktop/mobile test when the `venue-closed` spec is included (it depends on those projects).
- With `cacheComponents`, a `notFound()` after the site shell streamed answers 200 + noindex (the 404 UI renders, no content leaks); `export const instant = false` does NOT change that. Gate inside `Suspense` like `/perfil` and test the 404 UI, not the status.
- `prisma format` rewrites alignment across the whole (unformatted) schema: never run it; hand-align only the models you add. `prisma migrate dev --create-only --name x` against a scratch DB generates the SQL.
- Never set `NODE_ENV` on Hostinger. `NEXT_PUBLIC_*` and `SITE_INDEXABLE` need a rebuild; others a restart. Hostinger replaces env vars as a whole set.
- App connects to DB at `127.0.0.1:3306` on Hostinger, never the `srvNNNN.hstgr.io` host.
- `next.config.ts` sets `turbopackPluginRuntimeStrategy: "workerThreads"` (Hostinger kills child processes) → requires Node 22 there.
- Integration tests reset tables with child-first `DELETE` (no cascading TRUNCATE in MySQL).
- E2E ordering depends on venue hours: `venue-open` project writes `SpecialHours` for yesterday/today/tomorrow; `table-ordering-closed.spec.ts` runs alone last.
- Adding a dependency? Update both lockfiles (`pnpm install` then `npm install --package-lock-only`) or Hostinger's npm build diverges.
- Fresh clone: run `pnpm db:generate` before `typecheck` (else `Cannot find module '@/generated/prisma/enums'`), and unit tests need a `.env` (else `EnvError`); dummy dev values are enough, `.env` is gitignored. If `pnpm` isn't on PATH, use `npx pnpm` / `corepack pnpm`.
- In the bash terminal `corepack pnpm` fails with `MODULE_NOT_FOUND`; `npx pnpm <script>` works.
- Integration tests that call an action which mails via `after()` must mock `next/server` (`after` pushes the task into a `background` array, see `shop-checkout.test.ts`) or the action hits its catch and returns `error`. `sessionCookieFor`/`playerCookie` send a sign-up confirmation mail: drain `memory.sent` after creating sessions before asserting mails.
- Changing an auth/schema field: migration + seed + export + anonymize + privacy notice + tests.
- Fonts: `next/font/google` writes an `@font-face` for every subset Google serves (Archivo Black: latin and latin-ext) and preloads only `subsets`; the others download when a page uses their characters. A glyph check must accept all the ranges in the built CSS (`.next/static/chunks/*.css`), see `features/home/glyphs.ts`.
- The package is ESM (`"type": "module"`): an e2e spec that imports JSON (messages) needs `import x from "…json" with { type: "json" }`, or Playwright finds "No tests" (import attribute error).
- E2E on another port (3000 busy): `E2E_PORT=<port>`; load env with `node --env-file=<.env copy without NODE_ENV, plus SWC_NATIVE_BINDING_CACHE, BETTER_AUTH_URL/NEXT_PUBLIC_SITE_URL on that port>`. To run several spec groups against one build, start the webServer command yourself once (same extra env as `playwright.config.ts`: `AUTH_RATE_LIMIT_ENABLED=false`, `MAIL_DRIVER=file`, absolute `MEDIA_DIR`, test Google ids) and let `reuseExistingServer` pick it up; never run `home-editor` alongside `desktop`/`mobile` (it publishes the shared home).
- Framing: `next.config.ts` sends `X-Frame-Options: DENY`, CSP `frame-ancestors 'none'` and a `frame-src` list without `'self'` on every path, so no page can frame another of ours. A same-origin iframe needs `'self'` in `frame-src` plus a path-specific `headers()` entry placed after the global one (Next: the last matching entry wins per key; bundled docs `node_modules/next/dist/docs/.../headers.md`).
## 8. Workflow for a change

1. `git fetch`; branch from `origin/main` (`feat/<module>-<thing>`).
2. Read the module's `rules.ts`/`schema.ts`/`actions.ts` and the matching `docs/` section; find the closest existing pattern and copy it.
3. Pure logic → `rules.ts`/domain file with unit tests; DB invariants → integration tests; user flow → e2e.
4. Messages in both `messages/es` and `messages/en`.
5. Update `docs/development.md` (or the phase doc) in the same PR — the docs describe built behavior precisely.
6. `pnpm lint && pnpm typecheck && pnpm test` (+ integration when Docker is up). Report real output.
7. Commit following `~/.claude/skills/git-conventions/SKILL.md` (Conventional Commits, scope = module), open PR with `GH_TOKEN=$(gh auth token -u LittlePitza) gh pr create`. Never push to `main` without being asked.

## 9. Team and worktrees

The **Brood**, four agents (`~/.claude/agents/dragon*.md`), shares this repo. The main session (the **Foreman**) hands out the work, checks what comes back and reports to the user:

| Subagent | Model | Owns |
|---|---|---|
| **dragon** (Dragon) | Opus | Repo expert: backend, data, business rules, schema, auth, deploy. Tech lead. |
| **dragon-ux** (Scale) | Opus | Frontend, design, UX/UI, a11y, perf. |
| **dragon-qa** (Claw) | Opus | Code review, judging, simplification. |
| **dragon-jr** (Hatchling) | Sonnet | Light, bounded tasks: copy/translations, one-component tweaks, typos, dead imports, one test case, running lint/tests, lookups, mechanical steps. |

Subagents can't message each other. Seniors: when a piece is mechanical or low-risk, finish your part and tell the Foreman to hand it to **dragon-jr** with exact instructions (files, expected change, how to verify). Junior: stop and hand back to the Foreman anything touching transactions, auth, schema, multiple modules, >~50 lines, new design or unclear causes, saying who should take it.

When you learn something new and stable about the repo, edit the matching skill file (`~/.claude/skills/dragon-bg/SKILL.md`, `dragon-ux/SKILL.md`, `dragon-qa/SKILL.md`).

The main clone `~/repos/dragon-bg` stays on `main` and is for reading. To edit, each agent uses its own worktree so branches never collide:

```bash
cd ~/repos/dragon-bg && git fetch
git worktree add "../dragon-bg-wt/<branch>" -b <branch> origin/main # e.g. feat/ui-cart-empty-state
cd "../dragon-bg-wt/<branch>" && pnpm install
# ...work, test, commit...
git worktree remove "../dragon-bg-wt/<branch>" # when merged/abandoned
```
Copy `.env` / `.env.local` from the main clone into the worktree if it needs the DB (never print them).
