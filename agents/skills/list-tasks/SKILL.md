---
name: list-tasks
description: List the jj task workspaces created by /start-task, with each one's Rex session, whether its agent is busy, and its unpushed work. Use when the user says "list tasks", "/list-tasks", or asks which task workspaces exist or which can be cleaned up.
allowed-tools: Bash(jj *), Bash(rex *)
---

# List tasks

Read-only: never change, kill, or remove anything.

## Steps

1. **Find the workspaces.**

   ```bash
   jj --no-pager workspace list -T 'name ++ "\n"'
   rex ls --json
   ```

   Skip `default`. For each other workspace, get its path with `jj --no-pager workspace root --name <slug>`. Its session is labeled `$(basename <path>)` (`<repo>-<slug>`).

2. **Gather per workspace** (always pass `--ignore-working-copy` and query `<slug>@` from the current repo, so you never snapshot a workspace while an agent is editing it):
   - Description and change ID: `jj --no-pager --ignore-working-copy log -r '<slug>@' --no-graph -T 'change_id.short() ++ " " ++ description.first_line() ++ "\n"'`
   - Own commits: count of `trunk()..<slug>@`, and how many are unpushed: `trunk()..<slug>@ ~ ::remote_bookmarks()`.
   - Unpushed non-empty commits: `trunk()..<slug>@ ~ ::remote_bookmarks() ~ empty()`. If this is empty, the workspace has no unpushed file changes (only pushed work or empty changes).
   - Session: present or missing. If present, read the end of `rex capture -s <session-id> --trim | tail -15` (and `rex block call -b <block-id> process` if needed) and judge whether the agent is busy (still working) or idle (waiting for input, or exited). If you can't tell, say so.

3. **Report a table:** slug, description, session (busy, idle, or none), own commits, unpushed commits. Below it, name the workspaces that look ready for `/cleanup-task`: idle or no session, and no unpushed non-empty commits.
