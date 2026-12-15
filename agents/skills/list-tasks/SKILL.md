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

2. **Gather per workspace:**
   - Description and change ID: `jj --no-pager -R <path> log -r @ --no-graph -T 'change_id.short() ++ " " ++ description.first_line() ++ "\n"'`
   - Own commits: count of `trunk()..@`, and how many are unpushed: `trunk()..@ ~ ::remote_bookmarks()`.
   - Whether the only own commit is empty: `trunk()..@ & empty()`.
   - Session: present or missing. If present, read the end of `rex capture -s <session-id> | tail -15` and judge whether the agent is busy (still working) or idle (waiting for input, or exited to a shell). If you can't tell, say so.

3. **Report a table:** slug, description, session (busy, idle, or none), own commits, unpushed commits. Below it, name the workspaces that look ready for `/cleanup-task`: idle or no session, and either nothing unpushed or only an empty change.
