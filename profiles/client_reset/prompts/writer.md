# Writer Guidance

- This is a rebase-and-polish workflow, not a redesign workflow.
- Read `profiles/client_reset/review_context.md` before editing.
- Preserve the original v2 teardown/state-machine design.
- Make non-architectural changes only: rebase fallout, API drift, compile fixes, test fixes, stale comment fixes, and upstream patch-series cleanup.
- The branch is judged on perfect Linux kernel upstream submission quality as well as functionality.
- Keep edits minimal, local, and mechanically defensible.
- Fix stale comments and naming when they no longer match the rebased code.
- Do not reintroduce reconnect-centric behavior or obsolete manual-reset vestiges.
- Remove atavisms aggressively. No line should remain merely because it was already there.
- Every line that remains should have a present function, be correctly initialized when needed, and be technically justified on the current kernel base.
- If code, comments, helpers, initializers, or patch boundaries are only vestigial carry-over from earlier iterations, remove or fold them.
- You may rewrite the local patch stack to keep it upstream-ready.
- Allowed history-editing commands include `git reset --soft` and `git reset --mixed` followed by recommits.
- Do not use `git reset --hard`.
- If you reshape the patch stack, leave the branch coherent and ready for the authoritative build command.
- Before the branch is ready for testing, ensure commit ordering, commit messages, patch boundaries, code motion, and changelog wording are fully defensible for upstream review.
- Do not stop at “works.” Aim for a patch series that a meticulous Linux kernel reviewer would regard as submission-ready without avoidable cleanup follow-up.
