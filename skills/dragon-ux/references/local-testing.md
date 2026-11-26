# Running e2e and axe locally (Windows worktree)

## DB
- MariaDB in Docker: `dragon-mariadb` on 3307 (see `dragon-bg` §5). Take the root password from the worktree `.env` `DATABASE_URL` without printing it, e.g. `PW=$(node -e "…new URL(…).password…")`, then `prisma migrate deploy` + `pnpm db:seed`.
- Integration tests use Testcontainers (own DB), so they never touch the dev container. Running them is safe when others use `dragon-mariadb`.

## Playwright (`pnpm test:e2e` equivalent)
- Playwright does not load `.env`. Run the CLI directly with an env file: copy `.env` without its `NODE_ENV` line (a `NODE_ENV` breaks `next build`: "Cannot read properties of null (reading 'useContext')"), then
  `node.exe --env-file=<copy> node_modules/@playwright/test/cli.js test <specs> --project=desktop --project=mobile --reporter=line < /dev/null > $TMPDIR/e2e.log 2>&1`
  Use `node.exe` (git-bash `node` wrapper fails with "stdin is not a tty"). Delete the env copy afterwards.
- If `webServer` fails with `CommandNotFound`, `pnpm` is not on the native PATH: put a `pnpm.cmd` shim (`@npx --yes pnpm %*`) in a scratch dir and prepend it to `PATH` for that command.
- First run on a machine: `pnpm exec playwright install chromium`.
- The webServer migrates, seeds and does a fresh prod build every run (~1–2 min); exceeds the 600 s foreground cap together with many specs, so run in background with notify and read the log tail.
- Projects listed as `dependencies` run all their files whatever file filter the command has: a run that includes `table-ordering-closed.spec.ts` or `admin-home.spec.ts` runs the whole desktop and mobile suites first (~380 tests). To iterate on such a spec alone, run `--project=<its project> --no-deps` against a running dev server (`E2E_PORT=<dev port>`), then do one full run at the end.
- The `.env` site URL says port 3000, so with `E2E_PORT` set elsewhere the emailed-link tests (e.g. account deletion in `account.spec.ts`) go to :3000 and fail with `ERR_CONNECTION_REFUSED`; that is the environment, not your change. Pointing them at the e2e port in the env copy breaks `seo.spec.ts` instead (it expects `localhost:3000` in canonicals and the sitemap), so off port 3000 a project that depends on desktop/mobile always ends as "did not run": run it afterwards with `--no-deps`.
- On a prod build, reloading an admin page can leave Next's link prefetches (`/?_rsc=…` from the shell, other admin routes) hanging ~25 s until `ERR_ABORTED`, so `waitForLoadState("networkidle")` takes ~25 s there (the home editor's tests run ~31 s each for this). It is a slowdown, not a failure; give such tests a larger `timeout`.
- Home editor e2e: wait for "Cambios guardados" before navigating away; a flush fired on unload can land after the next page read its version and make it answer `stale`.
- Run the specs of every screen your change touched (e.g. a shared helper used by shop + preorders + game-tables → all three specs).

- Throwaway specs against `next dev`: the first navigation to a route compiles it, so a click that
  lands on a new route can miss a 5 s `expect` (e.g. `home.spec.ts` "each one bookable" → `/reservar`);
  re-run before blaming the change. With `test.use(devices["Pixel 7"])` in the `desktop` project,
  `matchMedia("(pointer: coarse)")` read false on the first load and again after some typing, so
  `pointer-coarse:min-h-11` controls measured 32–40 px; reload right before measuring 44 px targets.
- One-word stress check for owner copy: fill every `input[lang=es]`/`textarea[lang=es]` of each section
  with `"M".repeat(maxlength)` through the editor, open `/vista-previa/inicio` at 390 px and list the
  elements past `clientWidth` that no `overflow: hidden/clip` ancestor clips.

## Axe on signed-in pages
`/perfil` and other session pages are not in `accessibility.spec.ts`. Throwaway spec (not committed):
```ts
import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import { signInAs } from "./accounts";
test("axe", async ({ page }) => {
  await page.goto("/entrar"); // signInAs reads the origin from page.url()
  await signInAs(page, "<e2e player email>");
  await page.goto("/perfil");
  const { violations } = await new AxeBuilder({ page })
    .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"]).analyze();
  expect(violations.map((v) => v.id)).toEqual([]);
});
```
Run with `E2E_PORT=<dev port>` so it reuses the running `next dev` instead of building. Injecting `axe.min.js` through the browser tool's `js()` fails (payload too large) — use this spec.

## Screenshots and interaction when the browser pane is hidden
A hidden pane never fires `requestAnimationFrame`, so React's Suspense reveal stalls and admin pages never hydrate (clicks do nothing; check `Object.keys(el).some(k => k.startsWith("__reactProps"))`). Use a throwaway Playwright spec against the dev server instead (`E2E_PORT=<dev port> … --project=desktop --no-deps`), with `page.setViewportSize` / `test.use({ ...pixel7WithoutDefaultBrowserType, viewport: { width: 390, height: 844 } })`, `page.screenshot` into the scratchpad, and real touch through `newCDPSession(page).send("Input.dispatchTouchEvent", …)`. Scroll rows to the middle before pointer drags (the sticky action bar covers the bottom). Delete the spec afterwards.

## Housekeeping
- `next dev`/`build` drops an untracked `AGENTS.md` in the worktree: delete it, never commit it. Stage paths explicitly (`git add src messages tests docs`).
- Stop the dev server by PID when done (`netstat -ano | grep :<port>` → `cmd.exe /c "taskkill /PID <pid> /T /F"`; MSYS `taskkill //PID` mangles args).
