# Verifying a module Jest can't import

Some backend modules (for example `eventsModel.js`) transitively import an ESM-only package
(`node-fetch` via a Firebase service) that this project's Jest config can't transform. Jest fails
at import time, before any test body runs — this is a project config gap, not proof the new logic
is untested. Don't report the logic as unverifiable; verify it with native Node instead.

## Recipe

1. **Run the script from inside the repo, with a relative import**, not an absolute path passed to
   `node`. On Windows, `import ... from "C:/full/path/file.js"` throws
   `ERR_UNSUPPORTED_ESM_URL_SCHEME` (the ESM loader only accepts `file://` URLs for absolute paths).
   Create a throwaway `.mjs` next to `src/` (e.g. a sibling folder), `cd` into it, and import with
   `../src/...`. Delete the folder when done; it is scratch, never part of the diff.
2. **`$TMPDIR` may not resolve for native Windows binaries even though bash sees it.** If `node` reports
   `MODULE_NOT_FOUND` for a script you just wrote there, don't fight the path translation — write the
   scratch script inside the repo instead (step 1 handles cleanup).
3. **Firebase admin inits at module load and throws if the service-account env vars are missing or
   malformed**, which kills the whole import before your target function ever runs. Set throwaway
   values for the session only (never touch the real `.env`): `FIRE_PROJECT_ID`, `FIRE_CLIENT_EMAIL`
   (any `...@...iam.gserviceaccount.com`-shaped string), and `FIRE_PRIVATE_KEY` — this one must be a
   real PEM, not a placeholder string, because `firebase-admin` parses it. Generate one on the fly:
   ```js
   const { generateKeyPairSync } = require('crypto');
   const { privateKey } = generateKeyPairSync('rsa', {
     modulusLength: 2048,
     privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
     publicKeyEncoding: { type: 'spki', format: 'pem' },
   });
   // join lines with \n and pass as FIRE_PRIVATE_KEY
   ```
4. **No local DB running?** Don't try to monkey-patch `super.db` on the class — the driver call goes
   through a module-level singleton, not an overridable static property, so the mock is silently
   ignored and the real connection attempt still fires. Instead let the call fail against the
   (absent) DB and capture what `db.js` already logs on failure: temporarily override
   `console.error` to collect its arguments into a string, then assert on the captured SQL text
   (table names, clause keywords, parameter names). The query the code built is right there in the
   connection-failure log even though no connection exists.
5. Assert on the generated SQL/string shape (keywords present, parameter names reused across
   branches, guard clauses short-circuiting before any query is built) — this is what you're really
   proving when the logic under test is a query builder or filter assembler, not the DB round-trip.

This gives real, executed proof of string-building and guard logic in modules Jest can't load,
without touching the project's Jest config or the real `.env`.

## When a local DB container is already up, prefer a real round-trip over the log-capture trick

The helpdesk projects keep two Docker SQL Server containers (`:1433` 2022, `:1434` 2019 replica,
see `helpdesk-panel.ps1` / `DBPORT`). If either is healthy, don't settle for asserting on the
connection-failure log — run the model for real against it and read actual rows back. This is the
strongest proof for a query-shaping fix (e.g. switching string interpolation to `@param`): call the
model once with a normal value (expect real rows) and once with a value crafted to break out of the
old interpolated string (e.g. `"0 OR 1=1 --"` for a numeric filter, `"2026-01-01' OR '1'='1"` for a
date). After parameterizing, the attack string must fail as a driver-level type/conversion error
(`Conversion failed when converting ... to data type int`), not run as SQL — that error *is* the
proof the fix holds, not a flake to retry past.

Two pitfalls specific to this setup:

- **`.env` vs `.env.local`.** `src/config.js` calls dotenv's default `config()`, which loads `.env`,
  not `.env.local`. The two files point at different databases/ports. Pass the path explicitly —
  `config({ path: "./.env.local" })` — to match whichever instance you actually want to hit (check
  `DBPORT` in that file first), or your script silently queries the wrong database.
- **Named vs default export.** These models export the class by name (`export class EventsModel`),
  not `export default`. `const { default: X } = await import(...)` resolves to `undefined` and the
  first call throws "Cannot read properties of undefined" — check the file's `export` line before
  writing the import, or destructure by the exact class name.

Write the throwaway script inside the repo root (per step 1 above) so relative imports resolve, run
it with plain `node` (no flags needed for a project with `"type": "module"`), and delete it after.
