# Testing

## What a change must leave behind

- **Risky logic gets one test that fails when it breaks:** permissions and scope filters, money and rounding, dates and time zones, state transitions, parsers, data writes and deletes. Trivial changes need none.
- **Every fixed bug leaves durable evidence:** a regression test that fails on the old code, or, when there is no harness, exact manual steps saved with the work. A code-only fix is incomplete.
- **The other side of a permission:** the user who must not see or do it gets its own case.

## Gap analysis of a diff

1. List the behaviours the diff adds or changes (not the files): "a supervisor can reassign a ticket of another area", "the export caps at N rows".
2. For each, find the test that would fail if it broke. None → a gap.
3. Rank gaps: 🔴 data, money, permissions, a fixed bug without its test · 🟠 error paths, limits, empty and duplicate input · 🟢 the rest.
4. Report positive coverage too, in one line.

## Good tests

- Assert what a caller observes: the response, the row in the database, the text or state on screen. Not private state, internal call counts or snapshots nobody reviews.
- One reason to fail per test, a name that says the rule ("rejects reassign without permission"), arrange/act/assert visible at a glance.
- Independent: no shared mutable state, no order dependence, each test creates the data it needs.
- Deterministic: fixed clock, seeded data, no real network, no `sleep` waiting for something to happen (wait for the condition instead).
- Edge cases worth one test each: null or empty, the limit and one past it, duplicate submit, special characters and accents, the error from the database or the external service.

## Proving a test works

Break the rule on purpose (comment the check, flip the condition), run only that test file, see the expected cases go red, restore and see green. A test that never failed proves nothing; report the mutation in one line.

## Where tests may run

- Unit tests: anywhere.
- Integration tests that write: only on the local lab or a throwaway database the suite creates. Read the suite's global setup first; if it resets "the database", make sure that can't be the shared, QA or production one.
- End to end in a browser: only the WebKit launcher of the lab or the built-in browser of the desktop session. Never Chromium, Chrome, Edge or any Chromium-based browser, not even headless, on this machine.

## Smells to report

- Tests skipped, commented out or deleted to make a run green.
- Assertions so loose they always pass (`toBeTruthy` on an object, `expect(fn).not.toThrow()` as the only check).
- Mocks that replace the very thing under test.
- Coverage thresholds lowered in the same change that drops tests.
- Flaky tests "fixed" with retries instead of finding the race.

## When the repository has no tests

Don't add a framework on your own. Propose the smallest harness (the runner the stack already favours, one config file, one real test) with the dependency it needs, and wait for the OK. Until then: an assert-based self-check script outside the repository, or exact manual steps.
