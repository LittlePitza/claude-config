---
name: git-conventions
description: Git rules for every repository - branches, commit messages, staging, history, pushing, pull requests and releases. Read before any commit, branch, merge, rebase or PR.
---

# Git conventions

One set of rules for every repository we touch. Short version: **small atomic commits, clear messages, reviewed diffs, no secrets, no rewritten shared history, and nothing leaves the machine without the user's explicit go-ahead.**

## 0. Precedence

1. **The repository's own rules win.** Before the first commit in a repo, look for them:
   ```bash
   git log --oneline -20          # the real convention in use
   ls CONTRIBUTING* .github/ .commitlintrc* commitlint.config.* 2>/dev/null
   git branch -a                  # branch naming in use
   ```
   If recent history follows a different format (another language, a custom `TYPE(Module): Description.` style, bullet bodies), follow it exactly and keep doing so.
2. Otherwise, use the defaults below.

## 1. Identity

- Check `git config user.name` and `git config user.email` before the first commit. Personal repositories and work repositories use different identities; set it per repo (`git config user.email ...`), never by changing the global value.
- Use the remote account that owns the repository. When several accounts are signed in, put the account in the remote URL (`https://<account>@github.com/<owner>/<repo>.git`).

## 2. Branches

- Never commit straight to `main`, `master` or a shared integration branch (`develop`, `QA`) unless the repo's workflow says so.
- Default naming: `<type>/<short-kebab-summary>`, for example `feat/cart-empty-state`, `fix/login-token-check`, `docs/readme-install`.
- One purpose per branch. Branch from the freshly fetched base: `git fetch origin && git switch -c <branch> origin/<base>`.
- If the repo uses one long-lived branch per developer, work there and keep it in sync with the base.
- Helpdesk repositories (`helpdesk-maderas-api`, `helpdesk-maderas-app`) have their own workflow with private local task branches: read `references/helpdesk-workflow.md`.
- Delete merged branches (local and remote) once the PR is merged.

## 3. Commit messages (default: Conventional Commits 1.0)

```
<type>(<scope>): <subject>

<body: what changed and why, wrapped at 72>

<footer: BREAKING CHANGE: ..., Refs #123>
```

| Type | Use for |
|---|---|
| `feat` | New behaviour for the user |
| `fix` | Bug fix |
| `docs` | Documentation only |
| `style` | Formatting, no logic change |
| `refactor` | Code change that neither fixes a bug nor adds a feature |
| `perf` | Performance improvement |
| `test` | Adding or fixing tests |
| `build` | Build system, dependencies, lockfiles |
| `ci` | CI configuration |
| `chore` | Maintenance that fits nothing above |
| `revert` | Reverting a previous commit |

- **Subject:** imperative mood ("add", not "added"), lowercase start, no trailing period, 72 characters max.
- **Scope:** the module, package or area touched (`auth`, `cart`, `tickets`). Omit it rather than invent one.
- **Body:** why the change exists and anything a reviewer would not see in the diff. Skip it for trivial commits.
- **Breaking changes:** `!` after the type or scope plus a `BREAKING CHANGE:` footer.
- **Language:** English, unless the repo's history uses another one.
- **No attribution trailers or tool notes:** no `Co-Authored-By` lines for tools, no "generated with" lines, no emojis unless the repo already uses them.

## 4. Atomic commits

- One logical change per commit. A refactor and the feature that needed it are two commits.
- Every commit should build and pass tests on its own.
- Group by intent, not by file: if one file holds two unrelated changes, stage hunks separately (`git add -p`).
- Generated files (lockfiles, migrations, snapshots) go in the same commit as the change that produced them.

## 5. Staging and review

Before every commit:

```bash
git status                 # anything unexpected?
git diff                   # read every line you are about to stage
git add <explicit paths>   # never blind `git add -A` in a repo with noise
git diff --cached          # final check of exactly what goes in
```

Never stage:
- Secrets: `.env*`, keys, tokens, service-account JSON, connection strings, passwords.
- Build output, `node_modules`, logs, OS files, IDE settings that are not shared on purpose.
- Debug leftovers: stray `console.log`, commented-out code, temporary files.
- Unrelated changes, such as lockfile churn or formatting of untouched files.

If a secret was ever committed, removing it in a new commit is not enough: it must be rotated. Report where it is without repeating its value.

## 6. History

- **Never rewrite published shared history:** no `push --force`, no rebasing or amending commits others may have pulled.
- `--force-with-lease` only on your own unshared branch, and only with explicit approval.
- Amend or squash only local, unpushed commits.
- Keep your branch current with `git pull --rebase` (your own branch) or by merging the base (shared branch). Integrate into shared branches through pull requests.
- Never skip hooks (`--no-verify`) or bypass signing. If a hook fails, fix the cause.
- Fix a pushed mistake with `git revert`, not with history surgery.

## 7. Pushing and pull requests

- **Push only with the user's explicit approval, every time.** Approval for one push does not cover the next. Respect any "no push until further notice" instruction.
- Never push to `main` directly unless that is the repo's agreed workflow.
- A pull request is small and focused. Title in commit format. Body:
  - **What** changed and **why**.
  - **How it was verified**: commands and real output; screenshots for UI.
  - **Risks** and rollback notes; linked issue.
- Never merge or approve a pull request unless the user asks.

## 8. Releases

- Tags follow SemVer, annotated: `git tag -a v1.2.0 -m "v1.2.0"`.
- Keep `CHANGELOG.md` in the [Keep a Changelog](https://keepachangelog.com) format: add entries under `Unreleased` with each change, move them to a version on release.

## 9. Destructive commands

Ask before any of these, and say exactly what will be lost: `reset --hard`, `clean -fd`, `branch -D`, `checkout -- <path>` or `restore` over uncommitted work, `stash drop`, deleting remote branches or tags. Prefer the reversible option (`stash`, a backup branch) and remember `git reflog` for local recovery.

## 10. Pre-commit checklist

- [ ] Right repo, right branch, right identity.
- [ ] Diff read line by line; only intended changes staged.
- [ ] No secrets, debug leftovers or generated noise.
- [ ] Lint, build and tests run, with real output reported, or marked "not run".
- [ ] Message follows the repo convention; subject 72 characters max; no attribution trailers.
- [ ] Push and PR only after explicit approval.
