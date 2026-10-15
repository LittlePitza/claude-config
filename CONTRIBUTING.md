# Contributing

How changes get into this repository. The rules come from [`skills/git-conventions`](skills/git-conventions/SKILL.md); this page applies them here.

## 1. Before you start

```bash
git -C ~/repos/claude-config pull
git -C ~/repos/claude-config status   # start from a clean tree
```

If `status` shows changes you didn't make, a team member recorded something in a skill. Review it and commit it on its own before starting new work.

## 2. Branches

- Small changes to a single agent or skill can go straight to `main` from your own machine.
- Anything larger (a new member, a new skill, a change to the installers or CI) goes through a branch and a pull request: `feat/<summary>`, `fix/<summary>`, `docs/<summary>`.

## 3. Making the change

- **Agents:** keep the frontmatter valid (`name` = file name, real `description`, valid `model`), keep the team's shared block, and keep the reporting language (Mexican Spanish) and the code language (English) as they are.
- **Skills:** facts that are true today, with file paths. Remove what stops being true; don't let a skill rot.
- **Paths:** always `~/...`, never a machine-specific absolute path.
- **Secrets:** never. Not tokens, passwords, connection strings or `.env` values, not even as examples.
- **Wording:** describe roles and behaviour; no tool or vendor attribution.

## 4. Checks

```bash
node scripts/validate.mjs --commits
```

The commit-message hook runs on every commit (the installer enables it). CI runs the validator and a secret scan on every push and pull request.

## 5. Commits

Conventional Commits, scope = the agent or skill:

```
feat(ledger): add history audit duties
fix(dragon-bg): correct the local database port
docs(readme): explain the routing table
ci: run the secret scan on pull requests
```

- One logical change per commit, 72-character subject, imperative mood.
- A body when the why isn't obvious.
- No attribution trailers, no "generated with" lines.

## 6. Changelog

Add a line under `## [Unreleased]` in [CHANGELOG.md](CHANGELOG.md), in the right section (`Added`, `Changed`, `Fixed`, `Removed`).

## 7. Releases

When `Unreleased` holds a meaningful set of changes:

1. Move the entries to a new version heading with today's date (SemVer: new member or skill = minor, fixes = patch, breaking renames = major).
2. Commit: `chore: release vX.Y.Z`.
3. Tag and push: `git tag -a vX.Y.Z -m "vX.Y.Z" && git push --follow-tags`.
