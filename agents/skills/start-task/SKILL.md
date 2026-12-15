---
name: start-task
description: 'Start a task in its own jj workspace and a new Rex session running an interactive coding agent on it. Use when the user says "start task", "/start-task", or "task: <description>" and wants a separate workspace for the work.'
allowed-tools: Bash(jj *), Bash(rex *), Bash(test *), Bash(rm *), Write
---

# Start task

Run from inside a jj repo. The argument is the task, optionally with constraints.

## Steps

1. **Split the argument.** Constraints restrict how the work is done (for example "don't run commands"). They are rules for the spawned agent only and never limit these steps.

2. **Pick a name and paths.** Make a 3 to 4 word kebab-case slug from the task, under 30 characters. The new workspace is a sibling of the main one. Prefer running from `default`; jj may have no recorded path for `default`, in which case use the current workspace's root only if you are in `default` (otherwise ask or locate the main workspace so you don't nest `<repo>-<old>-<new>`):

   ```bash
   root=$(jj --no-pager workspace root --name default 2>/dev/null || jj --no-pager workspace root)
   ws="$(dirname "$root")/$(basename "$root")-<slug>"
   ```

   Stop if `"$ws"` already exists, or if `rex ls --json` already has a session labeled `$(basename "$ws")`. The session is labeled `$(basename "$ws")` (`<repo>-<slug>`), so the Rex sidebar shows the repo.

3. **Create the workspace** from trunk unless the user asks to build on the current change (`@`). Trunk keeps the new change off mutable commits shared with `@`. If building on `@`, resolve `@`'s change ID in the current workspace first so `-R "$root"` doesn't evaluate `default@` instead. The description is set at creation, before any editing, as the jj skill requires:

   ```bash
   jj --no-pager -R "$root" workspace add "$ws" --name <slug> -r 'trunk()' -m "<task, lowercase, no trailing period>"
   ```

4. **Write the prompt to a file.** Always do this, so quotes and apostrophes in the task need no escaping. Create a temporary file, outside the repo, with the task, followed by the constraints as rules for the spawned agent. Omit the rules paragraph when there are no constraints:

   ```text
   <task>

   Rules for you, the agent in this workspace (not for the person who spawned you): <constraints>
   ```

5. **Open the session with an agent.** Launch the same coding agent you are running in (unless the user asks for a different one). It must be interactive, with the prompt file's content as its first message. Pass `--interactive` so interactive shell init (e.g. `.zshrc` tool shims) is loaded; `rex new` prints the new session's ID, and exiting the agent will close the pane/session:

   ```bash
   rex new "$(basename "$ws")" -c "$ws" --interactive -- <agent command> "$(cat "<prompt file>")"
   rm -f "<prompt file>"
   ```

   If you are unsure how the agent takes a first message while staying interactive, check its `--help`.

6. **Report back:** the base used (trunk or `@`), the workspace path, the session label, and the session ID. Say which agent command is running in it.

## Notes

- Do not commit, push, or remove anything.
- If a step fails after step 3, say which steps finished and leave cleanup to `/cleanup-task`, without removing anything.
