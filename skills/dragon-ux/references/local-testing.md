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
- Run the specs of every screen your change touched (e.g. a shared helper used by shop + preorders + game-tables → all three specs).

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

## Housekeeping
- `next dev`/`build` drops an untracked `AGENTS.md` in the worktree: delete it, never commit it. Stage paths explicitly (`git add src messages tests docs`).
- Stop the dev server by PID when done (`netstat -ano | grep :<port>` → `cmd.exe /c "taskkill /PID <pid> /T /F"`; MSYS `taskkill //PID` mangles args).
