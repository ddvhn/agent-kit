---
name: careful
description: "Careful mode for the rest of the session: refuse destructive, history-rewriting, and deploy commands. Use only when the user asks for it before work near production or shared data."
disable-model-invocation: true
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: bash "${CLAUDE_PLUGIN_ROOT}/scripts/block-risky-command.sh"
          timeout: 10
---

# Careful mode

From now until the session ends, a hook refuses shell commands that cannot be taken back: recursive deletes, force or delete pushes and other history rewrites, `DROP` / `TRUNCATE` / unbounded `DELETE`, cluster and infrastructure teardown, deploys and data deletes on cloud platforms, volume and cache wipes. The repository can add its own patterns (a production project id, a live database host) in `.claude/careful-patterns`, one extended regex per line.

Tell the user in one line that careful mode is on and what it blocks. Then continue the task.

- A refused command is not retried in another form (a script, an alias, another tool) that does the same thing. Say what you wanted to run and why; the user runs it or ends the session's careful mode by starting a new session.
- Read-only work goes on as usual: logs, queries without writes, `git log`, dry runs (`--dry-run`, `plan`, `diff`).
- The hook is a seatbelt, not a permission system: a command it does not recognize is still yours to judge. Anything irreversible that slips past the patterns still waits for the user.

## Gotchas

- Patterns match the whole command, quoted text included: a commit message or `grep` that mentions `rm -rf` is refused too. Rephrase it; do not work around the hook.
- Without `jq` or `python3` the hook refuses every command and says so.
- The hook sees only Bash calls. Deletes through an MCP tool or a web console are not blocked; treat them by the same rule.
- Patterns match the command text: a destructive command hidden in a script file (`./cleanup.sh`) passes. Read a script before running it in careful mode.
- `git rm -r --cached` (untracking a folder) matches the recursive-delete pattern and is refused, though it keeps the files: the user runs it, or untrack the files one by one.
