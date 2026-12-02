---
name: helpdesk-db
description: "Use when working on the Helpdesk (Ciudad Maderas) database - helpdesk-maderas-api SQL Server. Which database is which, the verified permissions of the team's user on the shared database, schema conventions, and the rules every script must follow."
---

# Helpdesk database

SQL Server, database `tickets`, consumed by `helpdesk-maderas-api` (raw `mssql`, no ORM, no migrations framework). Scripts that change structure or data live in `src/database/migrations/manual/` and are run by hand.

## 1. Which database is which

| Database | Where | Who may write |
|---|---|---|
| **Local lab** | Docker, `helpdesk-maderas-api/local-db/docker-compose.yml` (SQL Server 2022 Developer + Redis; containers `helpdesk-sqlserver`, `helpdesk-redis`), `localhost:1433`. Start the API with `local-db/run-api-local.sh` (preloads `.env.local`) | Any member, freely, with no user approval: read, write, seed, delete, drop and rebuild. Report every change (what, where, how to undo it) in the final report. Rebuild with `local-db/schema.sql` then `seed-*.sql` (order in each file's header). The same applies to the SQL Server 2019 replica (`sql2019` compose profile, `localhost:1434`) |
| **Shared development database** | The one in the API's `.env` | **Nobody from the crew without the user's confirmation, read-only `SELECT`s included.** A member stops, says what it needs and why the lab can't answer it, and the Foreman asks the user in chat. Only the user runs scripts that write |

**Lab first (user's rule, 2026-10-19):** answer data questions in the local lab whenever possible, reads included.

- Never read or print `.env` or `.env.local` values.
- **Which env file the API loads:** `src/config.js` only calls plain `dotenv` `config()`; it does not read `ENV_FILE`, although `local-db/README.md` and `dev-local.ps1` say it does. Use `run-api-local.sh` (it sets `DOTENV_CONFIG_PATH`). If the API starts without it, it hits the **shared** database. Check before any write-capable test.
- `schema.sql` is generated from the real schema (tables, keys, indexes). It carries no permissions, and no views/procedures/triggers were found in it, so do not assume it mirrors the server one-to-one.
- `sqlcmd` through `docker exec` from Git Bash needs `MSYS_NO_PATHCONV=1`.
- The container clock is UTC. See section 5 before comparing dates.

## 2. Verified permissions on the shared database (2026-10-16)

The user's **personal development login** was checked with read-only queries (`IS_ROLEMEMBER`, `HAS_PERMS_BY_NAME`):

| Check | Result |
|---|---|
| `db_owner`, `db_ddladmin`, `db_datawriter` | **No.** Permissions are granted table by table |
| `permission.catModules`, `catPermission`, `catModulePermission`, `catRolModules`, `rolPermissions`, `catUserModules`, `userPermisions` | **SELECT, INSERT, UPDATE: yes. DELETE: no** |
| `ALTER` on `permission.catModules` | **No.** So no `SET IDENTITY_INSERT`, no DDL (tables, indexes, columns) |
| Other `permission.*` tables (`catRoles`, `catSubHeader`, `catModulesFather`, `catTypeRol`, `users`, `usersParams`, `userAreas`, `userDepartments`, ...) | **Not verified** |
| `events.*`, `dbo.*`, `catalog.*`, `ticket.*`, `sla.*`, `form.*`, `solicitudes.*`, `log.*`, ... | **Not verified.** Run the check in section 6 before planning a script that writes there |

### Cross-database reads: `cobranza` (verified 2026-10-19)

Checked with the personal login (`HAS_DBACCESS`, `HAS_PERMS_BY_NAME ... 'SELECT'`, `SELECT TOP (1) 1`). All returned 1, no Msg 229 / 916.

| Object | Result |
|---|---|
| Database `cobranza` (`HAS_DBACCESS`) | **Yes** |
| `cobranza.dbo.tblProyecto`, `Condominios`, `Condominio_Proyecto` | **SELECT: yes** |
| The other 10 `cobranza` objects the API reads (`Viviendas`, `view_viviendasPV`, `tbl_dPersonales`, `tbl_contactos`, `CatEstados`, `CatMunicipios`, `Persona_Vivienda`, `tbl_tipoRelacionPersonaVivienda`, `tblEstatusVivivienda`, `listado_clientes_activos_pv`) | **Not verified** |
| INSERT / UPDATE / DELETE on `cobranza` | **Not verified** (Helpdesk only reads it) |
| The API's login on `cobranza` | **Not verified.** Only evidence: the Events queries already join `tblProyecto` and `Condominios` on the shared database |

Data rules for these catalogs:
- `Condominio_Proyecto`: one `idCondominio` belongs to several projects, so a condominium is unique only as `(id_proy, idCondominio)`, or by the surrogate `idProyCond`. Filter condominiums by `id_proy`, store `idProyCond` (or both ids), and never join `Condominio_Proyecto` on `idCondominio` alone (row fan-out inflates counts).
- `Condominio_Proyecto.estatus` is 1, 0 or -1; filter `estatus = 1` as `getCondominiosFilter` does. The meaning of -1 is unconfirmed (e.g. `id_proy` 57 / `idCondominio` 1530); never hard-code those ids.
- `tblProyecto.estatus` uses a different domain (the code filters `IN (1,2)`).
- No foreign key can cross databases: a `(idProyecto, idCondominio)` pair stored in `tickets` (e.g. `events.catSpace`) is not validated against `Condominio_Proyecto`.
- `cobranza` collation is not verified; text joins against `tickets` may need `COLLATE`.
- The local lab has its own `cobranza` database (accessed as `sa`), so it cannot test permissions.

- This is the personal login, **not the API's login** (the one in `.env`). The API code does run real `DELETE`s (`db.delete`, e.g. `events.usersEvent`, `sla.agentReminder`), so its login probably has more rights. Its permissions are unknown; never assume the personal login's limits apply to the API or the other way around.

## 3. Rules for any script meant for the shared database

1. **No `IDENTITY_INSERT`, no DDL, no `DELETE`.** The script would fail, and as it runs in a transaction it would roll back entirely.
2. **Never hard-code generated ids** (module, permission). Insert without the id and look rows up by their natural key (`catModules.code`, `catPermission.code`). The application resolves them by code as well. Lab seeds copy ids from the source, but ids may differ per environment.
3. **Idempotent:** guard every insert with `IF NOT EXISTS` on the natural key, so running it twice changes nothing.
4. **Rollback by status:** the house deactivates with `status = 0` and never deletes. Write the rollback in the script header as `UPDATE ... SET status = 0` statements.
5. `SET XACT_ABORT ON`, `BEGIN TRAN`, `TRY/CATCH` with `THROW`. The header states what changes, which tables it locks, how to verify it and how to roll it back.
6. **Fill the audit columns** (section 4) like the neighbouring scripts do.
7. **Write and test it in the local lab first**, then hand it to the user, who has it reviewed (Cesar) and runs it.
8. **Any change to `permission.*` on the shared database affects the whole team immediately.** Say so in the hand-off.

### Known scripts

| Script | Shared database? | Why |
|---|---|---|
| `2026-08-20_sla_state_indexes.sql` | Already applied by Cesar (per the user) | DDL; needs elevated rights |
| `local-db/2026-10-15_events_manager_module.sql` (git-excluded) | **No, lab only** | Forces `idModule = 61` with `IDENTITY_INSERT`, and its documented rollback uses `DELETE` |
| `local-db/2026-10-16_events_manager_reuse_permissions.sql` (git-excluded) | **No, lab only** | Deactivates the lab-only `eventManager-*` codes |
| `src/database/migrations/manual/2026-10-16_events_manager_register_module.sql` | **Yes, after Cesar reviews it** (change `@idUser` first) | Inserts module `eventManager` without a fixed id and assigns it in `catRolModules`. Idempotent, rollback by `status = 0`, no own permission codes (it reuses the Events codes) |

## 4. Schema conventions (from `local-db/schema.sql`)

- **Schemas in use (15):** `permission` (roles, modules, permissions and also `users`), `ticket`, `sla`, `solicitudes`, `solutions`, `events`, `form`, `forums`, `headquarters`, `surveys`, `catalog`, `log`, `audit`, `dashboard`, `defaultAnswers`, plus `dbo` (`access`, `comments`). Always qualify names with the schema.
- **Keys:** `int IDENTITY` surrogate ids named `id<Entity>`. 199 foreign keys exist, but not every relation is declared: check before assuming integrity.
- **Soft delete:** `status int` (nullable in most tables, not `bit`). `1` = active, `0` = inactive. `99` is a processing lock in `sla.state`, so `status` is not always a pure on/off flag. Hard deletes also exist in the code (link tables, reminders): do not assume "never deleted".
- **Audit columns:** `idCrea`, `dateCreation`, `idModifica`, `dateModification` (nullable; `idModifica`/`dateModification` stay `NULL` on insert). Exception: 13 tables use `dateModifica` (`sla.*`, `ticket.summary`, `ticket.summaryAttach`, `ticket.timeline`, `audit.slaCron`). Check the table before writing a script or an `UPDATE`.
- **Timeline:** `[log].timeline` via `db.addTimeLine(idModule, idAction, idCrea, transaction)`; writes that change tickets/events record it in the same transaction.
- **Types:** dates are `datetime` (about 300 columns), a few `date` (some audit columns too, so the time part is lost there) and only 2 `datetime2`. No `money`/`float`; the two `decimal` columns are the only decimals. Collation `SQL_Latin1_General_CP1_CI_AS` (case-insensitive, accent-sensitive); some text columns use a UTF8 collation. Use `N''` literals for Spanish text.

## 5. Time zones

- Columns are `datetime` with **no time zone**, so every writer decides what the value means:
  - `GETDATE()` / `'GETDATE'` sentinel in `db.insert`/`db.update`: the SQL Server clock.
  - `getDate()` (MyCore): the Node process local time.
  - `getDateMX()` (MyCore, `.sqlDatetime` / `.fecha`): explicit `America/Mexico_City`.
  - `slaCronLockModel` and `escalationsModel` use UTC (`SYSUTCDATETIME()`, `GETUTCDATE()`).
- The server and the Node process time zones are **not verified**. In the lab the container is UTC, so a lab-passing "today" check can fail in production. Never compare Mexico "today" with `GETDATE()`; build the date with `getDateMX()` and pass it as a parameter.
- Follow what the neighbouring column already stores, and say in the report which clock a new column uses.

## 6. Read-only permission check for other schemas

For the user to run with the personal login. It reads metadata only. `1` = yes, `0` = no, `NULL` = object not found or not visible to the login (a table missing from the result may simply be hidden from it). Not executed by the crew.

```sql
-- Change the schema list as needed, e.g. ('events','catalog')
SELECT s.name AS [schema], t.name AS [table],
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(t.name), 'OBJECT', 'SELECT') AS can_select,
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(t.name), 'OBJECT', 'INSERT') AS can_insert,
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(t.name), 'OBJECT', 'UPDATE') AS can_update,
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(t.name), 'OBJECT', 'DELETE') AS can_delete,
       HAS_PERMS_BY_NAME(QUOTENAME(s.name) + '.' + QUOTENAME(t.name), 'OBJECT', 'ALTER')  AS can_alter
FROM sys.tables AS t
JOIN sys.schemas AS s ON s.schema_id = t.schema_id
WHERE s.name IN ('events', 'catalog')
ORDER BY s.name, t.name;

-- Database level: can the login create tables, and which role memberships does it have?
SELECT HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CREATE TABLE') AS can_create_table,
       IS_ROLEMEMBER('db_owner')      AS db_owner,
       IS_ROLEMEMBER('db_ddladmin')   AS db_ddladmin,
       IS_ROLEMEMBER('db_datawriter') AS db_datawriter;
```

Then update the table in section 2 with the date and result.

## 7. Permission model in one paragraph

`catModules` (pages) → `catModulePermission` → `catPermission` (`<suffix>-<action>` codes). Role grants live in `catRolModules` + `rolPermissions`; per-user exceptions in `catUserModules` + `userPermisions` (`isAllowed = 0` is an explicit deny). `LoginModel.getPermissions` / `hasPermissionByCode` evaluate them live; the front only gets a snapshot at login. Details: `GitHub/md/3-administrador/LANTERN-PERMISOS-2026-10-16.md`.

## 8. How the API talks to the database (`src/database/db.js`)

- One shared pool (`MyCore.db`, used as `super.db` in models/controllers). Config in `src/config.js`: `requestTimeout` 15 s, pool max 10, `encrypt: false`.
- `db.query(sql, params, transaction)` binds `params` as `@name` inputs. **It does not throw**: it logs and returns `{ status: false }`. Always check `.status`, especially inside a transaction, or a failed statement goes unnoticed and the transaction still commits.
- `insert` returns a boolean and exposes the id with `db.insertId()` (`SCOPE_IDENTITY()`); `update` and `delete` expose `db.affectedRows()`. The value `'GETDATE'` in the data object is turned into `GETDATE()`.
- Transactions are manual: `const transaction = super.db.transaction(); await transaction.begin(); ... commit() / rollback()`, passing `transaction` as the last argument of every call.
- `updateIn` and `updateInWhere` are marked in the code as under validation / do not use.
- Known debt, not for scripts but to keep in mind: many models interpolate values into SQL text (for example `DELETE ... WHERE idForm = ${idForm}` in `formsModel.js`, `headquartersModel.js`, `firebaseModel.js`) instead of binding parameters. Fix by using `@param` with the `params` argument. Also about 520 `NOLOCK` hints in `src`: reads can be dirty (uncommitted or half-written rows), which matters for counters, SLA and permission checks.
