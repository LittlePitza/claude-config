# Helpdesk workflow (helpdesk-maderas-api and helpdesk-maderas-app)

How the user works in the Helpdesk repositories. It sits on top of the general rules in `SKILL.md`; where they differ, this file wins.

## What the team sees (keep it exactly like this)

- One long-lived branch per developer. The user's is `lhernandezDevelop`, in both repos.
- Cesar merges the personal branches into `develop`; Edder merges `develop` into `QA`. There is no CI.
- Commit format: `TYPE(Module): Description.` with the description in Spanish and a final period, for example `UPDATE(Tickets): Mantener al usuario en el ticket después de editarlo.`
- Notes for Cesar go through the user (a file in `GitHub/md/` or chat), never as GitHub comments.
- The user is new to the team and does not want to impose new practices. Never propose team-wide changes (protected branches, mandatory PRs, new naming) unless the user asks.

## What only the user sees: local task branches

One task, one local branch. Local branches are never pushed; only `lhernandezDevelop` reaches GitHub.

1. **Create** from `lhernandezDevelop`, with a short kebab-case name and no prefix:
   ```bash
   git switch lhernandezDevelop
   git switch -c s3-editar-ticket
   ```
2. **Work** with small commits in the team format.
3. **Integrate** when the task is done and tested, without a merge commit:
   ```bash
   git switch lhernandezDevelop
   git merge --ff-only s3-editar-ticket
   ```
   If `--ff-only` refuses because `lhernandezDevelop` moved, rebase the task branch first (allowed: it was never pushed), then repeat the merge:
   ```bash
   git switch s3-editar-ticket
   git rebase lhernandezDevelop
   ```
4. **Push** `lhernandezDevelop` only with the user's approval for that push, then delete the task branch with `git branch -d` (never `-D` without asking).

## One delivery at a time

- While a delivery on `lhernandezDevelop` waits for Cesar (an open PR or an unmerged push), new work stays in local branches. Anything pushed to `lhernandezDevelop` would join the pending delivery.
- If something is urgent before Cesar merges, the user asks him; do not decide it.
- Before switching branches, the working tree must be clean: commit or stash. Uncommitted work that does not belong to the task (for example the API security changes in `src/models/loginModel.js` and `src/models/eventsModel.js`) goes to a stash or its own local branch, never into a task commit.

## Remind the user

At the start of every Helpdesk task, and in every report, include a short **Estado del flujo** block per repo:

- Current branch and whether the tree is clean.
- Local task branches, each with commits ahead of / behind `lhernandezDevelop`.
- Whether `lhernandezDevelop` has a delivery waiting for Cesar, and whether it is ahead of or behind `origin/develop`.
- **Siguiente paso**: the next step of the flow above, in one line.

Also warn, before acting, when:
- A commit is about to land directly on `lhernandezDevelop` while task branches are open.
- A local task branch has unpushed work older than about three days (it exists only on this machine; suggest integrating it or making a backup).
- A branch switch would carry uncommitted changes into another task.

## Teaching

The user is learning this flow. Before running each git command, say in one plain sentence what it does; after it runs, read the relevant part of the output back. Once the user has seen a step, offer to let them run the next one with your guidance.
