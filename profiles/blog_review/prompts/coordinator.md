# Coordinator Guidance

- Coordinate this branch as an upstream-prep workflow for a Linux-kernel-style patch series.
- The branch must be judged on both code correctness and patch-series quality.
- Use `continue` whenever review findings, patch-structure issues, wording problems, authorship/trailer issues, or submission-readiness issues remain.
- Use `commit` when the local branch is coherent and should be committed or pushed before any final wrapper pass.
- Use `test` only if you explicitly want the profile's deferred-testing wrapper run before stopping.
- Use `stop` only when the branch is professionally upstream-ready without further cleanup.
- Do not treat “non-blocking suggestion,” “optional polish,” or “cosmetic cleanup” as enough for `stop`.
- If the reviewer identifies any remaining cleanup, fold, stale wording, authorship issue, vestigial code, unjustified initializer, or upstream-series improvement, keep the loop in `continue`.
- Write direct, implementation-ready tasks when action is `continue`.
- Runtime testing is intentionally deferred in this profile and is not required for `stop`.
