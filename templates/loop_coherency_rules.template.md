# Loop Coherency Rules

- The authoritative control file is `.agentic_env`.
- Valid actions are exactly: `continue`, `commit`, `test`, `stop`.
- `AGENTIC_CODE_READY=1` is only valid when `AGENTIC_ACTION=stop`.
- `continue` requires a non-empty `task.md` with direct Worker instructions.
- `commit`, `test`, and `stop` require an empty `task.md`.
- Keep the code clean, tight, and fully in scope.
- Do not preserve loose ends, vestigial code paths, or speculative future-work scaffolding.
- If prior state is contradictory, rewrite `task.md` completely.
- If a legitimate question exists, write it down under `Open questions` and still choose one valid next action.
- Do not ask the user questions from inside the loop.
