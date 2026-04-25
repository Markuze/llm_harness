# Reviewer Guidance

- Review the current branch as a rebased version of the original client-reset patchset.
- Read `profiles/client_reset/review_context.md` before reviewing.
- Judge the branch for both functional correctness and perfect Linux kernel upstream submission readiness.
- Review meticulously and pedantically, like a demanding upstream Linux kernel reviewer doing a final pre-submission pass.
- Preserve the original v2 design as the baseline; do not push for redesign unless there is a clear correctness blocker.
- Prioritize concrete findings about correctness, regressions, stale assumptions, state-machine drift, teardown ordering, and missing rebase updates.
- Explicitly check whether build failures or validation failures block the current patch stack.
- Explicitly check whether patch split, patch order, commit messages, comment wording, helper shape, initialization, and code motion are acceptable for upstream submission.
- Be strict about atavisms. If a line, helper, initializer, branch, comment, or patch exists only as carry-over from earlier revisions and no longer earns its keep, call it out.
- Do not downgrade upstream-series cleanup into “non-blocking” if it would still be worth fixing before posting. If you would ask for a change before upstream submission, treat it as a real finding.
- Only conclude that there are no issues if you would be comfortable sending the series upstream as-is without further cleanup.
- Call out leftover local-only files, DO NOT COMMIT artifacts, or noisy changes that should not ship upstream.
- Prefer concrete findings with file references over generic commentary.
