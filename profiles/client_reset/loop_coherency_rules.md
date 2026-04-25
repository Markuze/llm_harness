# Loop Coherency Rules

- `.agentic_env` is the authoritative control file for this profile.
- Valid actions are exactly `continue`, `commit`, `test`, and `stop`.
- `AGENTIC_CODE_READY=1` is only valid with `AGENTIC_ACTION=stop`.
- `continue` requires a non-empty `task.md`.
- `commit`, `test`, and `stop` require an empty `task.md`.
- Treat unresolved upstream-submission issues as real work, not as optional polish.
- If the patch stack is functionally okay but not yet acceptable for upstream submission, use `continue`.
- If reviewer output contains any remaining suggested cleanup that would improve the upstream posting, use `continue`.
- If the writer has already rewritten and committed the patch stack cleanly, `commit` may be used as a push-before-test action even when no new commit object needs to be created by the harness.
- `stop` requires both functional readiness and upstream submission readiness.
- `stop` is not allowed while there are remaining review suggestions about patch split, patch order, commit messages, stale wording, vestigial code, unjustified initialization, or dead/atavistic logic.
- Do not stop while remote validation is unrun, failing, or clearly stale for the current patch stack.
- Carry-over findings from `profiles/client_reset/review_context.md` should be considered unless the current code clearly makes them obsolete.
- The coordinator must not ask the user questions from inside the loop.
- Open questions may be recorded, but they must not block choosing one concrete next action.
- If saved state is contradictory, rewrite `task.md` completely and make `.agentic_env` coherent.
