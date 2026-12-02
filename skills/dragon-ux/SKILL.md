---
name: dragon-ux
description: "Use when doing frontend, UI, UX, design, a11y or perf work in dragon-bg. Design systems, recipes, checks."
---

# dragon-bg — Frontend, UX and UI

Read `~/.claude/skills/dragon-bg/SKILL.md` too (repo map, rules, worktrees). This skill covers how things look and feel.

## 1. Who uses it (design for these, in this order)

| User | Context | Implication |
|---|---|---|
| Player at a table (`/m/[token]`, `/pedir/[label]`) | Phone, one hand, noisy café, shared Wi-Fi, maybe a guest with no account | Big targets, few steps, works on slow net, cart survives reloads, clear "what happens now" |
| Visitor (home, menu, ludoteca, eventos, tienda, reservar) | Phone from Google/Instagram, first impression | Lighthouse ≥ 95, LCP < 2.5 s, local SEO, obvious "Pedir / Reservar / WhatsApp" |
| Member (`/perfil`, `/jugar`, `/preventas`, `/carrito`) | Returning player | Status at a glance, actions where the status is |
| Kitchen / counter staff (`/admin/cocina`, `/admin/caja`) | Tablet, rush hour, greasy fingers | Glanceable columns, sound + highlight for new items, no accidental taps, stale-tap protection |
| Owner/admin (`/admin/**`) | Often from the phone | Dense but quiet, tables become cards, everything editable without a dev |

UI copy is Spanish (Mexico), warm and short, tú form ("Aparta tu lugar", "Tu pedido llegó a cocina"). English mirrors it under `/en`.

## 2. Two design systems — never mix

### Public site: "Brutal" (`src/components/ui/*`, `src/app/globals.css`)
- Tokens: `cream #fff4d6` (page bg), `ink #111` (text/borders), `red #dc030f` / `red-deep`, `yellow #ffd23f`, `green #91bb1d`, `white`.
- Utilities: `border-brutal` (3 px ink), `shadow-hard-4|6|8|red` (offset, no blur), `display` (Archivo Black, uppercase, tight), `label-mono` (JetBrains Mono bold uppercase 12 px), `dot-grid`.
- `Button` (`src/components/ui/button.tsx`): variants `red|ink|white|yellow|green`, sizes `md` (min-h-11) / `lg` / `xl`, `shadow` `ink|red`, `href` → i18n `Link`. Also `Card`, `Tag`, `Field`, `Container`, `Marquee`, `ArrowIcon`.
- Focus ring: 3 px ink, offset 3 px (global `:focus-visible`). `prefers-reduced-motion` kills animations globally.
- Shared menu pieces: `src/features/menu/components/` (`category-chips`, `category-cover`, `menu-row`, `item-photo`) used by `/menu` and the table page.
- Home = "Brutal" proposal, blocks in `src/features/home/components` (see `docs/development.md` §Home).

### Admin: quiet (`src/components/admin/ui/*`, `src/app/admin.css`) — full guide `docs/admin-design.md`
- Tokens only: `canvas surface subtle line line-strong fg fg-2 fg-3 ok-* warn-* bad-* info*`, `heat-1..5`. No hex, no brand colours, no `border-brutal`/`shadow-hard`/`display`/`label-mono`, no uppercase headings.
- Shapes: `rounded-card` (14 px, 1 px `border-line`, no shadow), `rounded-control` (10 px), pills `rounded-md`. Controls `h-10`, small buttons 32 px, `pointer-coarse:min-h-11`.
- Type: page title 22 px semibold (`PageHeader`, the only h1), card title 15 px, body 13.5–14 px, hints 12.5 px `text-fg-3`, table headers 11 px uppercase tracked, `tabular-nums` for numbers.
- Reference CRUD: `/admin/mesas`. Recipes: list = `PageHeader` → `Toolbar`/`SearchBar` → `Card` + `DataTable`; form = `PageHeader back` → `max-w-3xl` form → `Section`s of `Field`s → `FormStatus` → `FormActions`. `ConfirmButton` instead of `window.confirm`. Status = `Pill`/`StatusDot` + text (colour never alone).
- ESLint forbids `@/components/ui/*` in admin code; add new admin-only feature components to `ADMIN_FEATURE_COMPONENTS` in `eslint.config.mjs`.
- CSS split: `globals.css` excludes admin sources (`@source not`); admin layout loads `admin.css` after it. Never import admin components into a public page; never narrow `admin.css` sources.

## 3. Frontend rules

- Server Components by default; client islands only for state/effects/browser APIs (see the table page: `TableOrdering`, `ItemButton`, `MyOrders`, `TableHelp`; sheets via `next/dynamic` on first use). Pass translated strings as props to server components; client components may `useTranslations` with a narrow namespace.
- Runtime data (clock, cookies, tokens, session) inside `<Suspense>` / `connection()` so the shell prerenders. Public data via cached queries.
- No new client JS for things HTML can do: search forms are plain GET `role="search"`, category chips are `#anchors`, tabs on admin are links (`Segmented`).
- Images: `next/image` with explicit `sizes`; uploads are AVIF masters; brand SVGs in `public/brand`; fonts via `src/app/fonts.ts` (subset Archivo + Archivo Black + JetBrains Mono not preloaded). Adding a weight/glyph range costs Lighthouse points — measure.
- `cn()` in `src/lib/cn.ts` is a plain join (no tailwind-merge): don't rely on later classes overriding earlier conflicting ones; build variants with maps like `button.tsx`.
- Prettier sorts Tailwind classes (`prettier-plugin-tailwindcss`, width 100). Run `pnpm format` on touched files.
- Copy: every string in `messages/es/*.json` and `messages/en/*.json`, same keys. Error codes from actions map to `<Namespace>.errors.<code>`.
- Forms: label + hint + error wired (`htmlFor`, `aria-describedby`, `aria-invalid`); on failure keep typed values and move focus to the first error; one `role="status"` per page.
- Live UI: polling via `use-live.ts` / `use-staff-live.ts`; announce status changes in a polite live region; never restart polling on re-render.
- Storage: `localStorage` access always in `try/catch`, never write before reading; keys `dragon:*`.
- "My X" lists in `/perfil` (reservations, compras, preventas, mesas): server component in the feature's `components/own-*.tsx`, a `<section id="mis-…" aria-labelledby>` with a `display` h2, rows `bg-white p-4 border-brutal` with status as `Tag` + text, an empty state with the next action as `Button`s. Show status at a glance and link to the canonical card (`/jugar#mesa-<id>`) instead of duplicating its actions/forms.

### What review (dragon-qa) flags — do it before asking
- A second query that must show "the same rows another screen shows" shares ONE `where` builder with it (e.g. `shownTo(userId, now)` in game-tables `queries.ts`); two copies drift and the link lands on nothing.
- Values every consumer recomputes (`seatsLeft` from `taken - 1`) are derived once in the query mapper and added to the row type — off-by-one traps live in repeated arithmetic.
- A client helper used by 2+ modules lives in `src/components/site/`, not inside one feature; grep for existing copies (`ScrollToHash` had two) and delete them in the same PR.

## 4. Accessibility checklist (WCAG 2.2 AA — axe fails CI)

- One `h1`, logical heading order, landmarks; regions named by their heading.
- Contrast 4.5:1 text / 3:1 UI. Check yellow/green on cream and white text on red.
- Targets ≥ 44 px on touch (`min-h-11` / `pointer-coarse:min-h-11`).
- Keyboard: everything reachable, visible focus, native `<dialog>` for modals with focus return, no focus traps.
- Don't encode meaning in colour alone; icons have accessible names or `aria-hidden`.
- New public page → add it to `tests/e2e/accessibility.spec.ts` (desktop + mobile). Never disable an axe rule to pass.
- Keep e2e locators stable: visible text, `aria-label`, roles, heading levels, `name`s (see `docs/admin-design.md` §Keeping e2e locators stable).

## 5. Performance

- Lighthouse CI pages: `/ /menu /ludoteca /eventos /tienda /reservar /contacto`, mobile, every category ≥ 95. Local: `pnpm build && pnpm start`, then `pnpm dlx @lhci/cli@0.15.1 autorun` (needs Chrome; set `CHROME_PATH`).
- Budget killers: client components high in the tree, unsized images, extra fonts/weights, third-party embeds (maps/TikTok load only after a click — keep it that way), importing admin CSS/components on public pages.

## 6. Seeing the UI

1. Worktree + `pnpm dev` (needs local MariaDB, see `dragon-bg` §5; seed gives tables `/m/dev-table-m1..m8`, admin from `SEED_ADMIN_*`).
2. Open with the browser tool at 390×844 (phone) and 1280×800; screenshot before/after. For admin compare against `/admin/caja` at phone width.
3. Ordering screens need the venue open (or special hours) — otherwise you'll see the closed banner.
4. Signed-in screens: sign in with `fetch("/api/auth/sign-in/email")` from the page (filling the form before hydration loses the values). Element shots: `Page.captureScreenshot` with `clip` + `captureBeyondViewport` (streamed pages reset `scrollTo`). The dev-only "eval() is not supported" issue badge is the CSP, not your change.
5. Need realistic rows (a member with hosted/joined/cancelled items)? Seed them with a throwaway `tsx` script against the dev DB, reusing e2e-created accounts. Running e2e, axe on signed-in pages, and the local env quirks: `references/local-testing.md`.

### Layout lessons
- Mono date + time on one line wraps mid-range at 390 px: date in sans bold, time range in `font-mono whitespace-nowrap`.
- Focus after the focused element disappears: move it in `useLayoutEffect`, not `useEffect` (a passive effect can run a task later; focus sits on `<body>` and RTL `waitFor` can look in that gap).
- Unit tests of `useTransition` islands: the announcement commits before `isPending` clears; wait for `aria-disabled` to drop before re-rendering or asserting the idle label.
- Every Server Action called from an admin page re-renders the route (the fresh `requireRole` session check re-sets Better Auth's cookie cache through `nextCookies()`, and a cookie write makes Next refresh). A client editor that holds local state must own it from mount and never re-key on, or reset from, server props that change after each save; reset only on purpose (see `HomeEditor` in `src/components/admin/home/home-editor.tsx`, keyed on the version a discard returned).
- Reordering a keyed list moves DOM nodes and drops focus: put it back in `useLayoutEffect` (the arrow used, or its sibling when that one is now disabled) and `scrollIntoView({ block: "nearest" })` it.
- dnd-kit's `DndContext` always renders its own `role="status"` live region; to keep one status per page pass `accessibility={{ container }}` with a detached node and announce drops yourself. Use `MouseSensor` + `TouchSensor` (delay 200 ms, tolerance 5), not `PointerSensor`, or touch skips the delay; keep the grip pointer-only (`aria-hidden`, no `attributes` spread) when ↑/↓ buttons are the keyboard path.
- Sticky `FormActions` covers the bottom of the screen: give focusable rows `scroll-mb-*` and keep destructive actions (Descartar) out of the bar, away from the thumb.
- Owner copy on the public home can be one long word: every display-face heading and every
  owner-copy button/link (`inline-flex`) carries `wrap-anywhere`, or a 28-character label scrolls the
  page sideways at 390 px. `break-word` is not enough: at phone width a grid track sizes to the widest
  unbreakable word of any child, so one long word widens the whole column (already-wrapping siblings too).
- A row with name + "Editar" + ↑/↓ + switch does not fit one 390 px line: name and "Editar" share line 1
  in a wrapper that turns `sm:contents`, grip and the other controls take line 2 (`section-list.tsx`).
- `useId` in a component the client unmounts and mounts again gives a new id: to focus a control
  after a view swap (list ↔ form), lift the base id to the parent (`rowPartId` in `section-list.tsx`).
- Hash links into a Suspense-streamed page (`/jugar#mesa-<id>`, `/perfil#mis-compras`, `#abrir`) need the shared `ScrollToHash` (`src/components/site/scroll-to-hash.tsx`): ONE per page without `id` (it scrolls to whatever the hash names), or with `id` when only one target counts. Never one per card — it mounts N client islands for one effect.

## 7. Deliverables

- Proposal: problem (user + moment) → change → why → screenshot/mockup → a11y/perf impact.
- Change: branch `feat/ui-<thing>`, small PR, screenshots phone + desktop in the PR body, docs updated if behaviour changed (`docs/development.md` / `docs/admin-design.md`), ask the Foreman to send it to `dragon-qa` for review.
