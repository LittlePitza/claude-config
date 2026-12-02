# Session handoff file

A handoff .md must let a team that never saw the chat continue on the first try. Reviewers will check it against their own reports, so every claim needs a source on disk.

## Procedure

1. **Verify state first** (read-only): `git branch --show-current`, `git status --short`, `git log --oneline -6`, `git log origin/main -1`, `git ls-remote --heads origin <branch>`, `git diff --stat main..HEAD | tail -1`, `date`. Record the cut-off time.
2. **Locate evidence.** Test logs from earlier runs often sit in `$LOCALAPPDATA/Temp` and a member's `logs/process-results/*.json` (each has the command and output). Find them with `find ... -newermt '<start>' ! -newermt '<end>'` on narrow roots; a home-wide `find` times out.
3. **Copy evidence to a durable folder** beside the .md (`<name>-baseline/`). Temp worktrees disappear; if the commit a run used can no longer be read, say it is inferred and from what (run time vs merge time).
4. **Write the file outside the repo** (never in a work repo). Sections: where everything is (paths, branch, commits with author/step), owner changes, what is done (with real outputs), pending findings, remaining steps in order with owner, gate conditions (shutdown/deploy), how to resume.
5. **Post it to the room** and invite the reviewer who owns the facts to check it against their notes; patch in place when they find gaps.

## Pending findings with line numbers

State which commit the `file:line` refer to, and tell the implementer to locate each one by symbol or quoted text (or `git show <sha>:<path>`), because the lines shift after the first fix lands.

## Test baseline rules (for a flaky-test policy)

- **Name the exact reference run** and its totals, and record its worker count from the log header (`Running N tests using W workers`). The comparison run must use the same worker count; a different count invalidates the flaky list.
- **Classify every baseline failure from the logs, never from memory:**
  - **A. Intermittent:** fails sometimes in the full suite, passes on rerun. Only these get a retry.
  - **B. Order-dependent:** fails in isolation every time, passes in the full suite. No retry; a failure in the full suite is real. Calling these "flaky" makes someone retry a test that will never pass.
  - **C. Broken-environment run:** failures from a run with a bad setup (wrong port so canonical URLs mismatch, unseeded DB so fixtures are "not found"). Write the cause per group so the next team checks the environment before blaming the branch.
- **Record every distinct symptom per test** (e.g. a timeout in one run, a missing-record error in another), and the first-run error, so a new symptom hiding behind a retry is detectable.
- **List the screens the branch touches** and state that none of the baseline failures pass through them; any failure there is real.
- If the original baseline report was not kept, say the list was rebuilt from logs and who verified it.
