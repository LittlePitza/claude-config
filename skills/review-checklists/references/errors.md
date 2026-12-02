# Error handling and silent failures

An error is handled when **someone finds out**: the user sees a clear message, the data stays consistent, and a log says what failed with enough context to fix it. Anything less is a silent failure.

## Swallowed errors [alto]

- Empty `catch {}` / `catch (e) {}` / `catch (Exception $e) {}`.
- `catch` that logs and then continues as if nothing happened, returning the success shape.
- `.catch(() => [])`, `.catch(() => null)`, `?? []` after a call that can fail: the caller can't tell "no data" from "failed".
- `try` around a whole handler that answers 200 or `{ status: true }` from the `catch`.
- Front end: a request whose error branch does nothing, leaving a spinner forever or an empty table that looks valid.

Fine when: the `catch` adds context and rethrows, hands off to the shared error handler (Express error middleware, Nest exception filter, an axios interceptor, an error boundary), or recovers on purpose with a comment that says why it is safe.

## Half-done writes [alto]

- Two or more writes that must succeed together without a transaction.
- A transaction without `rollback` on every error path, including errors thrown by validations in the middle.
- Side effects (email, notification, file move, call to another service) done **before** the write that can still fail. Do them after the commit, or make them idempotent.
- Retries that repeat a non-idempotent write (double charge, duplicated ticket).
- A long transaction that waits on network calls while holding locks.

## Lost context

- `throw new Error('Error')` that drops the original: keep it (`{ cause: err }` in JS, the previous exception in PHP).
- Logs without the id, the user, the input or the step that failed; `console.log(err)` that prints `[object Object]`.
- The wrong level: expected business rejections logged as errors (noise) or real failures logged as info (hidden).
- Error messages that show the user internals (SQL, stack, paths) instead of a clear message plus a log.

## Async holes

- Promises not awaited; `forEach(async ...)`; event handlers, timers and queue consumers that throw into nowhere.
- `Promise.all` where one failure should not cancel the others (use `allSettled` and report each).
- Unhandled rejection or uncaught exception handlers that keep the process running in a broken state.

## Guards at the edges

- Network, file and database calls without a timeout and without an error path.
- External input parsed without protection: `JSON.parse`, dates, numbers, CSV or Excel rows.
- External services that answer 200 with an error inside the body: check the body, not only the status.
- Batch jobs that stop at the first bad row with no report, or skip bad rows without saying which.

## The contract

- The same endpoint returns different error shapes depending on where it failed.
- The front end reads `data.status` or the HTTP code, never both inconsistently; the house decides which and every new call follows it.
- A validation error and a server error look the same to the user.
