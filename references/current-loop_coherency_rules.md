# Loop Coherency Rules

- The authoritative control file is `.agentic_env`.
- Only these action values are valid: `continue`, `commit`, `test`, `stop`.
- `AGENTIC_CODE_READY=1` is only valid when `AGENTIC_ACTION=stop`.
- If `AGENTIC_ACTION=continue`, `task.md` must contain concrete Worker instructions and `AGENTIC_CODE_READY` must be `0`.
- If `AGENTIC_ACTION=commit`, `task.md` must be empty, `AGENTIC_CODE_READY` must be `0`, and the branch should be ready to commit and push before remote testing.
- If `AGENTIC_ACTION=test`, `task.md` must be empty, `AGENTIC_CODE_READY` must be `0`, and the branch should be ready for remote testing without more code changes.
- If `AGENTIC_ACTION=stop`, `task.md` must be empty and the work must be complete.
- Keep the code clean, tight, and fully in scope. Do not leave loose ends, vestigial code paths, speculative future-improvement scaffolding, or stale comments that are outside the current task.
- `review.md` captures the latest code review findings and should drive fix instructions unless newer code invalidates it.
- `test_result.txt` captures the latest remote test outcome and takes priority over stale assumptions about readiness.
- `build.log` and `agentic_tests.log` capture recent local and remote failures and should be mined for concrete next steps.
- On resume, reconcile `task.md`, `review.md`, `test_result.txt`, `build.log`, `agentic_tests.log`, `.agentic_env`, and the current code into one coherent state.
- If prior instructions are stale or contradictory, rewrite `task.md` completely instead of appending vague notes.
- If unresolved review findings or test failures exist, encode them as direct Worker instructions in `task.md`.
- If you identify a legitimate question, write it down briefly under an `Open questions` heading in the Orchestrator response and then still choose one valid action. Do not stop the run just to ask it.
- Do not ask the user questions from inside the loop. Resolve to one next action and make the loop state coherent.
- Remove obsolete v1/manual-reset vestiges when they are no longer required by the current design.
