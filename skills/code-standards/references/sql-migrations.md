# SQL migrations: DDL and catalog-data recipes

Depth for section 8. Most sections are SQL Server (manual scripts that add or change a column or index, or register permission/catalog rows). ORM-managed migrations on MySQL/MariaDB: see "Prisma + MySQL/MariaDB" at the end.

## Add a nullable column (with optional backfill)

```sql
SET XACT_ABORT ON;
SET NOCOUNT ON;
SET LOCK_TIMEOUT 5000;   -- give up instead of freezing the table behind a long read

BEGIN TRY
  BEGIN TRAN;

  -- Guards: table exists; if the column exists, it has the expected type
  IF OBJECT_ID('schema.table', 'U') IS NULL THROW 50401, '...', 1;
  IF EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id
             WHERE c.object_id = OBJECT_ID('schema.table') AND c.name = 'newColumn'
               AND NOT (t.name = 'nvarchar' AND c.max_length = 1000 AND c.is_nullable = 1))
    THROW 50403, '...', 1;

  IF COL_LENGTH('schema.table', 'newColumn') IS NULL
    ALTER TABLE schema.table ADD newColumn NVARCHAR(500) NULL;

  -- Backfill through sp_executesql: the batch was compiled before the column existed
  DECLARE @n INT;
  EXEC sp_executesql N'UPDATE schema.table SET newColumn = oldColumn
    WHERE <filter> AND newColumn IS NULL AND oldColumn IS NOT NULL; SET @n = @@ROWCOUNT;',
    N'@n INT OUTPUT', @n = @n OUTPUT;

  COMMIT;
  PRINT CONCAT('Rows backfilled: ', @n, '.');
END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK;
  SET LOCK_TIMEOUT -1;
  THROW;
END CATCH;
SET LOCK_TIMEOUT -1;
```

## Rules and why

- **NULL column without default = metadata-only**, but it still takes a schema-modification lock: it waits for every running query on the table, NOLOCK reads included (they hold Sch-S), and new queries queue behind it. Hence `LOCK_TIMEOUT`.
- **Backfill copies, never moves.** Leaving the old column untouched makes the rollback a single `DROP COLUMN` with nothing to restore.
- **Rollback window:** `DROP COLUMN` is only lossless until code starts writing the column; say so in the header.
- **`sys.columns.max_length` is bytes:** NVARCHAR(500) shows 1000.
- **NVARCHAR for free text from the Node `mssql` driver:** it binds JS strings as NVARCHAR, so a VARCHAR column silently converts anything outside the collation's code page.
- **Index creation without Enterprise has no `ONLINE = ON`:** writes block while it builds. Check existing indexes first (`sys.indexes` / `sp_helpindex`) with a read-only query on the real database, authorized; an extracted local schema may not match production.
- **Seed files that insert explicit column lists break when compiled against a schema without the new column** (missing column on an existing table is a compile error, so an in-batch guard never runs). Put the migration in the seed's documented load order instead.

## Permission / catalog data script (no DDL)

Shape: guards -> insert by natural key without fixed ids (look up ids by `code`) -> link -> grants -> COMMIT. No UPDATE/DELETE; rollback is `status = 0` on every touched row, written ready to paste.

- **A permission code is invisible until linked to its module** (e.g. a module-permission table): role grants alone return nothing from a query that joins through the module link.
- **"Same people as action X" = copy X's ACTIVE grants with the same `isAllowed`**, from role grants AND per-user grants. Per-user denies matter: skipping them lets a user do the new action but not the old one. Collapse duplicate grants with `MIN(isAllowed)` when the app treats any deny as deny. Say in the header that the copy is one-off (later grants of X do not propagate).
- **Idempotency check uses `UPDLOCK, HOLDLOCK`** on the natural-key lookup so two concurrent runs cannot both insert; never reactivate rows someone set to status 0 on purpose (the re-run must not undo a rollback).
- **Header's pre-run query lists exactly who will receive the grant** on the target DB: the local seed may have reactivated grants that are off in production.
- **Seed files that whitelist codes for a local role**: add the new code and put the script before the seed in its documented order (the seed's existence guard throws otherwise).

## Tripping guards without touching data

Wrap the script in an outer transaction that first breaks the precondition, then roll back:

```bash
{ echo "BEGIN TRAN; UPDATE <catalog> SET code='x-tmp' WHERE code='<required>';"; cat script.sql; echo; echo GO; echo "IF @@TRANCOUNT>0 ROLLBACK;"; } | <sqlcmd ... -b>
```

The script's inner `BEGIN TRAN`/`COMMIT` only nest; its CATCH `ROLLBACK` undoes the outer change too. Same trick (outer BEGIN TRAN ... script ... ROLLBACK) tests branches that need temporary rows, e.g. per-user grants. Afterwards query the precondition and `@@TRANCOUNT` to prove nothing leaked.

## Local Node harness (exercise the API code without the server)

For Express APIs that load `dotenv` with default `config()`: run `node --env-file=.env.local script.mjs` — dotenv never overrides variables already set, so the local file wins. Confirm the target first (`SELECT @@SERVERNAME` must be the container hostname) before any write.

- Import modules with absolute `file:///C:/.../src/x.js` URLs (spaces as `%20`); pass the script path to node via `cygpath -m` under git-bash.
- **Warm the pool first** (`await MyCore.db.query('SELECT 1')` or the house equivalent): helpers that call `getPool()` directly get no pool in a cold process and return `[]` silently, which looks like "no permissions".
- Call controllers through the house `errorHandler(handler)({ body }, res, next)` with a fake `res` (`_user` built from the users table, `status(){return this}`, `json: resolve`) to see the real response envelope, including business-error shapes.
- Cover: validation failure, no permission, out-of-scope record, success, repeat (state guard), wrong state, and two `Promise.all` calls on the same record (one must win, one timeline row, only the winner's data saved).
- Re-run the local seed afterwards so the lab returns to its baseline, and verify it.

## Local verification (Docker)

Pipe the file into the container's sqlcmd with `-b` so errors set the exit code, and read the SA password from the container env inside `bash -c` so it never appears in output:

```bash
docker exec -i <container> bash -c '/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -d <db> -b -W -i /dev/stdin' < migration.sql
```

For files with accented literals (Spanish seed text), copy the file in (`docker cp f.sql <container>:/tmp/f.sql`) and run with `-f 65001 -i /tmp/f.sql`; without the code page flag sqlcmd reads the file in the wrong encoding and stores mangled text.

Sequence: before-state query -> run -> run again -> verify type and data -> force each guard (e.g. create the column with a wrong type, expect the THROW and exit 1) -> rollback -> re-apply -> reseed.

## Prisma + MySQL/MariaDB

Prisma migrations are not idempotent scripts with guards; `_prisma_migrations` is the guard. The proof is apply, no drift, rollback, re-apply, all on a disposable container (never the dev/shared container).

1. **Follow the house model shape first**: copy the closest sibling join table (e.g. surrogate `id @default(uuid(7))` + `@@unique([userId, otherId])` + `@@index([otherId])`, `onDelete: Cascade` to both parents). The unique key starting with `userId` serves the per-user reads; the separate index on the other FK column serves the parent's cascade delete.
2. **Disposable DB** on a free port: `docker run -d --name <me>-tmp-db -e MARIADB_ROOT_PASSWORD=localonly -e MARIADB_DATABASE=<db> -p 3399:3306 mariadb:11`, wait ~15 s. Point only the CLI at it: `export DIRECT_URL='mysql://root:localonly@127.0.0.1:3399/<db>'` (check `prisma.config.ts` for which env var the CLI reads).
3. `pnpm exec prisma migrate deploy` (existing migrations), then **generate the SQL instead of writing it**: `pnpm exec prisma migrate diff --from-config-datasource --to-schema prisma/schema.prisma --script > $TMPDIR/new.sql`. Strip the `Loaded Prisma config` line, put it in `prisma/migrations/<UTC timestamp>_<name>/migration.sql`, and add a short `--` header (what changes, impact/locks, rollback SQL incl. deleting the `_prisma_migrations` row).
4. Prove it: `migrate deploy` (applies) -> same `migrate diff` again must print `-- This is an empty migration.` (no drift) -> rollback SQL by hand -> `migrate deploy` (re-applies) -> `migrate deploy` again (`No pending migrations`). `SHOW CREATE TABLE` to confirm keys and FKs; `EXPLAIN` the new per-user queries (`ref` on the unique key is the target).
5. `prisma generate`, then typecheck/lint/unit, then the integration suite on its own throwaway container (`env -u TEST_DATABASE_URL ...`). `docker rm -f` your container when done.

Traps:
- **Check whether the deploy build runs `migrate deploy`** (e.g. a `build:hostinger` script): then merging to the deploy branch applies the migration automatically. Say so in the report.
- **Creating a new child table with FKs** only takes a brief metadata lock on the parent tables; no parent is rewritten. Altering an existing big table is a different risk class: check MariaDB's `ALGORITHM=INSTANT/INPLACE` support before calling it non-blocking.
- **Prisma upsert is not native on MySQL** (it is find-then-write and can still raise `P2002` under a race); for "insert if absent" use `create` and treat `P2002` as success. `createMany({ skipDuplicates: true })` is `INSERT IGNORE`, which on MySQL also downgrades FK violations to warnings, so a missing parent silently inserts nothing.
- **`noUncheckedIndexedAccess`** makes `CONST_ARRAY[i]` possibly `undefined`; handle it with an explicit `=== undefined` branch, not a cast.
