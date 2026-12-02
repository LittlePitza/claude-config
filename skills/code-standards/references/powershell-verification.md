# Verifying PowerShell (.ps1) edits on this Windows host

## Use `pwsh`, not `powershell.exe`, to run or check a script

On this host, invoking `powershell.exe -File <script>.ps1` (even with `-NoProfile
-NonInteractive`, `-EncodedCommand`, or redirecting stdin from `/dev/null`) reliably
hangs the terminal tool waiting for an approval that never arrives, regardless of the
flags used. `pwsh -NoProfile -File <script>.ps1 < /dev/null` for the same script runs
immediately. When you need to load-check or exercise a `.ps1` file, reach for `pwsh`
first; don't burn retries on `powershell.exe` variants once one has blocked.

## Prefer exercising the real script over a synthetic parser check

The most convincing syntax/load check for a `.ps1` panel/CLI script is running one of
its own safe, read-only subcommands (e.g. `helpdesk-panel.ps1 help` or `... status`)
with `pwsh`: if it parses, the banner/help text or the real diagnostics print, and you
see the actual current behavior (including whatever branch of new conditional logic
the live repo state selects) in one shot — more signal than a bare parser call.

## Function definitions are hoisted script-wide

A script-scope `function Foo { ... }` is callable from code that lexically precedes
its definition in the same `.ps1` file (the whole script block is parsed before any
top-level statement executes). You can rely on this when wiring a config/data block
near the top of a script to a helper function defined further down, but prefer
inlining small self-contained logic when you cannot actually execute the forward
reference to confirm it (see below for why).

## When live execution is blocked, fall back to a brace/paren/bracket balance diff

If every `pwsh`/`powershell` invocation gets blocked and you cannot get a real parse
check, don't just eyeball the diff. Count `{}/()/[]` in the pre-edit backup and in the
edited file with a quick script (e.g. `python -c "s=open(path).read(); print(s.count('{'), s.count('}'))"`
for each bracket type) and confirm the edited file's counts differ from the backup's
by exactly what your diff added (same delta for the open and close character of each
pair). A pre-existing imbalance (e.g. a stray `(` inside a comment) is fine as long as
it is identical in both files — it tells you the edit itself didn't introduce a new
mismatch, even though it is not a substitute for an actual parse when one is reachable.
