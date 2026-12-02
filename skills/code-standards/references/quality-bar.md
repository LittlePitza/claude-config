# Quality bar: what "delivery quality" means

The user's bar for any code we deliver. It sits on top of `SKILL.md` (it does not repeat its rules). Gauge applies
all of it in every review; any member that writes code checks it before reporting.

> Quality, clean code, scalable, optimized, easy to read, no dead lines, as few lines as possible without losing
> performance, functionality or optimization, a solid program, built on good software architecture principles.

## 1. The ten dimensions

| # | Dimension | It passes when |
|---|---|---|
| 1 | Correct | Does what the requirement says on the happy path, the failure path and the edge cases; the UI text says exactly what the code does |
| 2 | Solid | Invariants are enforced where they can't be bypassed (server), errors are handled, external calls can fail without leaving data half-written |
| 3 | Readable | A teammate understands each file top to bottom without opening another; names say what, comments say why |
| 4 | Lean | No dead, redundant or defensive-for-nothing lines; nothing left that can be deleted without losing behavior |
| 5 | Single source | Every rule, message, permission and constant lives once, next to its siblings |
| 6 | Well bounded | Each unit has one job; modules expose intent, not internals; dependencies point one way |
| 7 | Efficient | No obvious waste (see section 4); anything heavier is backed by a measurement |
| 8 | Scalable | Holds at the expected load and data growth; change is cheap where change is known to come |
| 9 | Consistent | Follows the closest sibling: layering, naming, quotes, comment marker, commit format |
| 10 | Proven | Built, exercised for real (lab, roles, desktop and phone), risks written down; "compiled" is not "tested" |

## 2. Architecture principles, applied to our stack

- **Separation of concerns.** UI renders, hooks hold state and flows, utils hold pure rules, services do I/O. In the
  API: routes wire, controllers validate/authorize/orchestrate, models only talk to the database.
- **Single responsibility.** One reason to change per unit. A component that fetches, decides permissions and formats
  dates has three.
- **Encapsulation.** A hook or module exposes what callers need to decide (`isExpired`, `hasHold`, `canEdit`), never
  its internal state machine (`hold.state === HOLD_STATE.none` in a component is a leak: a new internal state breaks
  the caller silently).
- **Dependency direction.** Pages depend on hooks, hooks on services and utils; utils depend on nothing with I/O.
  Never the other way round, never sideways between features (shared code moves to a shared place).
- **Open for extension.** Rules that grow by data (statuses, limits, labels, file types) are tables or constants, not
  `if` chains, so adding a case is one line.
- **Trust boundaries.** The front validates for UX; the server validates for truth. A rule that only exists on screen
  is not a rule: say so in the review.
- **External systems are unreliable.** Validate everything local before calling them, make the call the last step that
  can fail or compensate it (cancel what was created), and keep both sides consistent.
- **YAGNI and KISS.** Build for the requirement in front of you and the change you know is coming. No abstraction,
  config or layer "for later".

## 3. Fewer lines: how far and how

Fewer lines means **fewer concepts for the reader**, never fewer characters.

Always cut:
- dead code, unused imports, commented-out code, unreachable branches (e.g. a field rendered only when a prop that
  is always set is missing);
- redundant rules (`required` plus a `validate` that already rejects empty), defensive checks against things the
  boundary already guarantees, `toJS()` on values that are already plain;
- duplicated blocks and strings: extract on the second occurrence;
- `if` ladders that are really a lookup table.

Never cut to save lines:
- validation at boundaries, error handling, accessibility, security, logging with context;
- a clear name or a guard clause in favour of a one-liner that must be decoded;
- by merging two responsibilities into one function;
- with nested ternaries, chained short-circuits with side effects or clever tricks.

Rule of thumb: if the shorter version needs a comment to be understood, the longer one was better.

## 4. Optimization without guessing

- **Always avoid (no measurement needed):** a query or request per item (N+1), refetching everything after a small
  change, O(n²) over lists that grow, work done on every render that only changes with its inputs, lists or caches
  that only grow, timers/listeners/subscriptions without cleanup, payloads with columns nobody reads.
- **Everything else needs a number.** Micro-optimizations that cost readability are rejected unless a measurement
  shows the hot path.
- **Async correctness is performance too:** stale responses ignored, no state after unmount, no double submits.

## 5. Things that look fine and are not

- A message that promises more than the code does ("fecha y horario" when the check is per day).
- A behavior change that hits existing data (making a field required breaks editing old rows that lack it): declare
  it in the commit/PR or migrate.
- A comment that describes the old rule after the rule changed.
- Two strings that mean the same thing written twice, or one constant beside a sibling that stayed inline.
- Mixed quote styles or comment markers inside the same block.
- A commit body that breaks the house format (blank line after the subject, contiguous bullets, ~72 columns).

## 6. Scoring and tone

- **Score out of 10** in every review, so verdicts compare over time: 10 ship as is; 9 trivial nits; 8 small
  findings, no design issues; 7 works but has design or single-source issues; 5-6 works with real risk; below 5
  does not ship.
- **Separate "it works" from "it is well made".** Both are said explicitly.
- **Brutally honest, never softened.** No "small detail" for a design flaw, no praise to cushion a finding. If the
  same kind of mistake already appeared before, say so. Every finding still needs its concrete case (section 10 of
  `SKILL.md`): honesty is about the verdict, not about inventing findings.
- **Say what was not proven.** No evidence of a run means "no ejecutado", and the score reflects it.
