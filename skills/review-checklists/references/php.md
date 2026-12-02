# Plain PHP (legacy)

For PHP without a framework, like the legacy OOAM API. The goal with legacy code is usually **safe, small changes**, not modernizing it: flag modernization as a separate proposal.

## Queries [alto]

- Any SQL with variables interpolated or concatenated (`"... WHERE id = $id"`): use prepared statements with bound parameters (PDO `prepare`/`execute`, `sqlsrv_query` with a params array, `mysqli` `bind_param`).
- `LIKE` patterns built from input without escaping `%` and `_`.
- Several writes without a transaction (`beginTransaction`/`commit`/`rollBack`), or a `rollBack` missing on some error path.
- The result of a query used without checking for `false` (failed query) versus an empty result.

## Input and output [alto]

- `$_GET`, `$_POST`, `$_REQUEST`, `$_COOKIE` used without type and presence checks (`filter_input`, explicit casts, allowlists).
- Output to HTML without `htmlspecialchars($v, ENT_QUOTES, 'UTF-8')`.
- File uploads without checking size, extension and MIME on the server, saved under a name the user chose, or inside the web root.
- `include`/`require` with a path built from input; `eval`, `assert` with strings, `unserialize` of untrusted data, `shell_exec`/`exec`/`system` with input.

## Errors

- The `@` operator hiding warnings; `catch (Exception $e) {}`; `die()`/`exit()` with internal details in the message.
- `display_errors` on outside development; errors that print SQL or paths to the client.
- A JSON endpoint that prints a warning before the JSON and breaks the client parser.

## Auth and session

- Pages or endpoints that don't check the session at the top; permission checks done only in the menu.
- `session_regenerate_id(true)` missing after login; cookies without `HttpOnly`/`Secure`/`SameSite`.
- Passwords compared in plain text or with `md5`/`sha1`; use `password_hash`/`password_verify`.

## Language traps

- `==` comparisons between strings and numbers (`'abc' == 0` was true before PHP 8); use `===` where types matter.
- `empty('0')` is true; `isset` is false for `null` values.
- Dates without an explicit time zone (`date_default_timezone_set` or `DateTime` with a zone).
- String functions on UTF-8 text without `mb_*` (names with accents get cut).
- Floats for money; use integers in cents or the database's decimal type and round once.

## Leftovers

- `var_dump`, `print_r`, `echo` of debugging left in; commented-out blocks; credentials or connection strings written in the file instead of read from config outside the web root.
