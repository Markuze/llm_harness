# Loop Coherency Rules

- `.agentic_env` is the authoritative control file for this profile.
- Valid actions are exactly `continue`, `commit`, `test`, and `stop`.
- `AGENTIC_CODE_READY=1` is only valid with `AGENTIC_ACTION=stop`.
- `continue` requires a non-empty `task.md`.
- `commit`, `test`, and `stop` require an empty `task.md`.
- Treat unresolved upstream-submission issues as real work, not as optional polish.
- If the patch stack is not yet professionally upstream-ready, use `continue`.
- If reviewer output contains any remaining suggested cleanup that would improve the series before posting, use `continue`.
- `stop` is not allowed while there are remaining issues in patch split, patch order, commit messages, stale wording, authorship/trailer hygiene, vestigial code, unjustified initialization, or dead logic.
- This profile does not require runtime testing to reach `stop`.
- The coordinator must not ask the user questions from inside the loop.
- Open questions may be recorded, but they must not block choosing one concrete next action.
- If saved state is contradictory, rewrite `task.md` completely and make `.agentic_env` coherent.
