---
name: jj
description: Required for any git/VCS operation when .jj/ exists (or HEAD is detached). Use Jujutsu (jj) instead of git, with non-interactive flags and user workflow rules.
allowed-tools: Bash(jj *)
---

# Jujutsu (jj)

When `.jj/` exists in a repo, use `jj` instead of `git`.

## Non-interactive rules

- Always pass `--no-pager` on commands that produce output (`jj --no-pager st`, `jj --no-pager log`, `jj --no-pager show <id>`).
- Always use `jj --no-pager diff --git` for diffs (default `jj diff` uses a non-unified format).
- Never trigger `$EDITOR` or interactive TUI commands:
  - Pass `-m "..."` to `jj desc`, `jj new`, etc.
  - On `jj squash`, pass `-m "..."` or `-u` (`--use-destination-message`).
  - Avoid `jj squash -i`, `jj diffedit`, `jj resolve`, and `jj split` without file paths.
  - Resolve conflicts by editing the conflicted files directly to remove markers, then verify with `jj --no-pager st`.
- Prefer stable change IDs over commit IDs when referencing revisions.

## Workflow & history safety

- **Never modify my existing history without permission.** Do not squash your work into my prior changes unless I ask.
- **Check `@` before starting work** (`jj --no-pager st`):
  - If `@` is not empty and isn't clearly WIP for the current task, start a new change immediately (`jj new -m "..."`). Squashing is easy, so prefer a new change when unsure.
  - Create as many atomic changes as needed as you go.
- **Describe first, then code:** set the description (`jj desc -m "..."` or `jj new -m "..."`) before editing files. Working-copy edits are snapshotted automatically—no staging area, no `jj commit`.

## Commit messages

One logical change per commit. Use lowercase, no trailing period, and an optional `subsystem: ` prefix where appropriate:

- `pnpm 12.0.0`
- `registration form: add validation`
- `fix null pointer in payment processor`
- `auth: remove deprecated API endpoints`

## Pushing

Only push when explicitly asked. Bookmarks do not auto-advance like git branches, so point the bookmark at the target change first:

```bash
jj bookmark set <name> -r @
jj git push -b <name>
```
