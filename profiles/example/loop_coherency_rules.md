# Loop Coherency Rules

- The authoritative control file for this profile is `profiles/example/state/.agentic_env`.
- Valid actions are exactly `continue`, `commit`, `test`, and `stop`.
- `AGENTIC_CODE_READY=1` is only valid with `AGENTIC_ACTION=stop`.
- `continue` requires a non-empty task file with direct writer instructions.
- `commit`, `test`, and `stop` require an empty task file.
- The coordinator must not block on open questions; it must choose one valid next action.
- Profile state belongs under `profiles/example/state/`, not in the target worktree.
