# Lessons from a full topic in eco mode

One real topic ran five rounds in one day: redesigning a request form (Helpdesk App + API) after a support complaint. Shape, in order:

| Round | Steps and hands | Why that shape |
|---|---|---|
| 1 | Map the code (OpenCode, `kimi-k2.7-code`, N2) → mockups A and B (Antigravity, Neon high, N2) → Foreman checks the mockups in the built-in browser | The designer does not read 2,000 lines of code; the map has to be enough. Serial because the second step eats the first |
| 2 | API change (Team, Rivet opus, N3) in parallel with App change (Antigravity, Neon high, N2), both bound to one contract file, separate worktrees. Then one Team session closes the round: lab seed (Cistern), contract revision (Rivet), review (Gauge), mandatory fixes, WebKit walkthrough (Neon, 26 captures) | The contract removed the dependency, so nobody waited. The closing session is the cheapest way to spend the Team tank; the Foreman only looked at the summary and the captures |
| 3 | One Team session applies the fixes the Foreman saw in the captures (theme, sticky header, a React warning, state kept when a toggle flips, side panel, a counter), Gauge re-reviews, new walkthrough (20 captures) | A smaller closing round with a numbered list of exact fixes |
| 4 | The user tried the result and rejected the left column ("not modern enough"): brief of the visual language and shortcuts (Team, Lantern) → three mockups (Antigravity, Neon high) → user picks one | Brief and mockups before code, so the redesign cost one cheap round instead of a rebuild |
| 5 | Full build of the chosen mockup with one Team lead: shortcut standard (Lantern), build (Neon opus), motion and performance pass (opus), Gauge with target 8+, WebKit walkthrough | Everything foreseeable decided in the prompt (search rule, click behaviour, shortcuts, what must not change) |

## What each surprise taught

1. **A hand's report can be wrong.** The mapper reported the wrong effect of a toggle ("widens the list" when it swaps it). The Foreman caught it with a cheap read and wrote the correction into the next prompt: "its section 5 has an error; the correction below wins". Reports are evidence; verify claims that drive a design.
2. **A mockup can promise what the code does not do.** The designer locked a field in edit mode; the real code does not. The Foreman fixed it in the decision log and the prompt. Check the mockup against the code before it becomes a build order.
3. **The contract file made parallel work possible, and it needed one revision.** After the first review the rule for "no relation" changed from 0 to null. The revision was written into the contract itself, the API and the consumer both followed it, and the review checked against it.
4. **A hand stopped for ~50 minutes on a password prompt.** Nobody noticed until the user asked for a progress table. Now: pre-authorize what is foreseeable, run a monitor, tell the user the moment a hand stops. See [blockers.md](blockers.md).
5. **OpenCode contradicted itself on a SQL condition** during the topic. The rule that followed: when in doubt between OpenCode and Team, it is Team, and OpenCode never owns SQL that writes.
6. **The OpenCode plan has a 5-hour window.** After the first round of one day, a model answered only with the usage-limit message. Keep the Team fallback written in the index.
7. **Codex cannot commit in a worktree.** `.git` is outside its sandbox. Plan for Ledger or the Foreman to commit what it writes; do not make it a step in its prompt.
8. **Review grades move the work.** Gauge graded the first build 6.5/10, the next pass 7/10, and about 8 after its two mandatory fixes were applied. Put the target grade and "max 2 fix passes" in the lead prompt, so it neither stops at 6.5 nor loops.
9. **The user's own trial beats any review.** The user rejected the left column after trying it. Keep mockups cheap (static HTML) and show them before building anything large.
10. **One shared standard instead of per-screen decisions.** When the same action (search, submit, save, close, help) needs a key on several screens, write one standards file and point every prompt at it; the map lives in one shared place in the code. The user asked for that to build muscle memory.
11. **Servers started by the Foreman are not the hands' to stop.** The lab ports the Foreman launched were listed in every prompt as "not yours". Hands start their own servers on free ports and stop only those.
12. **Line endings follow the file.** A hand's report flagged a possible CRLF to LF flip on two files, which would have polluted the diff. Prompts say "keep each file's original line ending" and the review checks it.
13. **Word limits keep reports usable.** Caps of 300-450 words, with proposed commit messages included, meant the Foreman read a page, not a transcript.
14. **Seed and revert scripts for lab data.** The lab seed shipped with a reverse script, and the prompt required running it twice and testing the reverse before the walkthrough; re-runnable beats clever.

## What stayed out of this skill, on purpose

Details of that topic (screens, tables, endpoints) belong to the project's own skill or notes, not here. Only the way of working is kept.
