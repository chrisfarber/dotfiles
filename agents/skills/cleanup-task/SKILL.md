---
name: cleanup-task
description: Remove a jj workspace created for a task and close its Rex session. Use when the user says "cleanup task", "/cleanup-task", or asks to remove a task workspace. Always checks for unfinished work and asks before deleting anything.
allowed-tools: Bash(jj *), Bash(rex *), Bash(git worktree *), Bash(test *)
---

# Cleanup task

The argument is the workspace name, the slug used by `/start-task`. With no argument, run `/list-tasks` (or `jj --no-pager workspace list`) and ask which one to remove.

## Steps

1. **Find the workspace and session.**
   - Stop if the name is `default`, the main workspace.
   - Path: `ws=$(jj --no-pager workspace root --name <slug>)`. If this fails and the argument starts with `<repo>-` (the Rex sidebar label), strip that prefix and retry. Stop if there is still no such workspace.
   - Session: labeled `$(basename "$ws")` (`<repo>-<slug>`), found with `rex ls --json`. If there is none, say so and skip the session steps.
   - **Stop if you are inside the target.** If `jj workspace root` here equals `"$ws"`, or `rex whoami --json` shows a `session_id` equal to the task's session, removing it would kill you mid-cleanup. Tell the user to run cleanup from another session.

2. **Check whether the agent is still working.** Capture the end of the session's screen:

   ```bash
   rex capture -s <session-id> --trim | tail -15
   ```

   Judge whether the agent is busy (still working) or idle (waiting for input, or exited). If you can't tell, check `rex block call -b <block-id> process` or treat it as busy. If the session has more than one block (`rex session inspect <session-id> --json`), check each one with `rex capture -b <block-id> --trim | tail -15`.

3. **Check for unfinished work:**

   ```bash
   jj --no-pager -R "$ws" st
   jj --no-pager -R "$ws" log -r 'trunk()..@'
   jj --no-pager -R "$ws" log -r 'trunk()..@ ~ ::remote_bookmarks()'
   ```

   The first snapshots the working copy and shows uncommitted changes. The second shows the workspace's own commits. The third shows which of those are unpushed. Flag commits with no description and unpushed commits.

   If `trunk()..@` is a single empty commit (`jj --no-pager -R "$ws" log -r 'trunk()..@ & empty()'` returns it), note its change ID. It is the description-only change from `/start-task` and will be left behind after removal.

4. **Ask before removing.** Show the workspace name and path, the session label, whether the agent is busy, and what the checks found. Wait for an explicit yes. If the agent is busy, say so first. If there are changes or undescribed commits, say they stay in the repo after removal and ask whether to keep or abandon them. If there is a leftover empty change, ask whether to abandon it after removal.

5. **Close the session.** Do this before removing the directory, so no shell is still inside it:

   ```bash
   rex kill <session-id>
   ```

6. **Remove the workspace.** Run it from outside `"$ws"` (e.g. the main workspace). This snapshots the working copy into a commit, then deletes the directory:

   ```bash
   jj --no-pager workspace remove <slug>
   ```

   If the directory was already deleted from disk and `workspace remove` fails, use `jj --no-pager workspace forget <slug>`.

7. **Abandon any changes** the user agreed to abandon in step 4:

   ```bash
   jj --no-pager abandon <change-id>
   ```

8. **Verify and report.** Confirm the directory is gone (`test -e "$ws"` fails), `jj --no-pager workspace list` no longer shows the workspace, and—if the repo is colocated (`.git` exists)—`git worktree list` has no entry for it. Report anything left over.

## Notes

- Do not push, bookmark, or abandon anything unless asked.
- If a step fails, stop and report what finished. Do not retry removal blindly.
