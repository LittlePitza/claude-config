# JavaScript, TypeScript and Node/Express

## Async correctness [alto]

- A promise without `await` or `.catch` (floating): the error goes nowhere and the response may leave before the work ends.
- `array.forEach(async ...)`: nothing waits for it. Use `for...of` (in order) or `Promise.all` (in parallel, when the calls are independent and the load allows it).
- `await` inside a loop for independent calls: sequential when it could be parallel; but parallel calls against the database multiply connections, so check the pool size first.
- Mixing callbacks and promises in the same flow; `res.send` called twice (once in a callback, once after).
- An Express handler that is `async` without passing errors to `next(err)` or a wrapper: on Express 4 a rejected promise is not caught by the error middleware.

## Input at the boundary

- `req.body`, `req.query`, `req.params` used without checking type, presence and length. Query strings are always strings: `'0'`, `'false'` and `''` are truthy or falsy in surprising ways.
- Numbers parsed with `parseInt` without radix or without a `Number.isNaN` check; dates parsed from user text without a format.
- Ids taken from the body when the session already says who the user is.
- `JSON.parse` of external text without `try`.

## Express layering (Helpdesk style: routes → controller → model)

- SQL or business rules in a route file, or `req`/`res` inside a model.
- A controller that answers different shapes for the same endpoint; errors that return the success shape (`{ status: true }`, HTTP 200).
- Permission checks done in the front end only, or only on the menu. Every route that reads or writes checks the permission on the server.
- New endpoints that skip the session middleware the siblings use.

## Language traps

- `==` instead of `===`; `||` for defaults where `0`, `''` or `false` are valid values (use `??`).
- Mutating an argument or a shared module-level object; `var`; implicit globals.
- `new Date()` compared with database dates without knowing the zone (the database may store local time); `toISOString()` shifts the day.
- Money in floating point without rounding rules; `toFixed` used as a rounding function.
- `require` inside ESM or the reverse, unless the repository does it on purpose.

## Node runtime

- Synchronous `fs`, `crypto` or large JSON work inside a request handler: it blocks every user.
- Reading `process.env` everywhere instead of once at startup with a clear failure when a required variable is missing.
- Timers, intervals and listeners started per request and never cleared.
- Child processes built from strings with user input (`exec`); prefer `execFile`/`spawn` with an argument array.

## TypeScript (when the repository uses it)

- `any`, `as` casts and `!` that silence the compiler instead of fixing the type; `unknown` plus narrowing is the honest version.
- Public functions without explicit return types when the inferred type is wide.
- A change that weakens `tsconfig` strictness: always a finding unless the user asked for it.

## Leftovers

- `console.log` of debugging (or of personal data) left in; commented-out code; dead branches; unused imports.
- Magic numbers and strings that already exist as constants in the repository.
