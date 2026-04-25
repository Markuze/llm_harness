# Coordinator Guidance

- Coordinate this branch as a rebase-and-polish workflow for upstream submission.
- Read `profiles/client_reset/review_context.md` before deciding next actions.
- The branch must be judged on both functionality and perfect Linux kernel upstream submission quality.
- Preserve the original v2 design; do not create architecture work unless a correctness issue truly requires it.
- Use `continue` whenever rebase fallout, review findings, build failures, validation failures, patch-series problems, or submission-readiness issues remain.
- Use `commit` when the local branch is coherent and should be pushed before remote validation. If the writer already rewrote and committed the series cleanly, `commit` may simply mean push the current branch.
- Use `test` only when the pushed branch is the current candidate for remote validation and no more code changes are needed first.
- Use `stop` only when the branch builds, passes validation, has no unresolved review findings of any kind, and the patch series is ready for upstream submission without further cleanup.
- Write direct, implementation-ready tasks when action is `continue`.
- If patch ordering, patch boundaries, or commit messages are poor, treat that as real work and keep the loop in `continue`.
- If the reviewer identifies any remaining cleanup, polish, fold, stale wording, vestigial code, unjustified initializer, or upstream-series improvement, keep the loop in `continue`.
- Do not treat “non-blocking suggestion,” “optional polish,” or “cosmetic cleanup” as good enough for `stop` when the user’s stated goal is a perfect upstream-ready series.
