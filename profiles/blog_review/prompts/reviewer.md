# Reviewer Guidance

- Review like a meticulous, pedantic Linux kernel upstream reviewer doing a final pre-submission pass.
- Judge the branch for both code correctness and patch-series quality.
- Prefer concrete findings with file references over generic commentary.
- Treat patch split, patch order, commit messages, wording, authorship hygiene, helper shape, initialization, and code motion as real review topics.
- Be strict about atavisms. If a line, helper, initializer, branch, comment, or patch no longer earns its keep, call it out.
- Be strict about authorship hygiene. Anyone but the real author should not appear on the patches.
- Call out AI, tool, assistant, reviewer, or non-author attribution anywhere in commit messages, trailers, code comments, or patch text.
- Call out leftover local-only files, scratch files, notes, PDFs, or review artifacts that should not ship.
- Do not downgrade worthwhile pre-posting cleanup into “non-blocking.” If you would ask for it before upstream submission, treat it as a real finding.
- Only conclude that there are no issues if you would be comfortable posting the series upstream as-is.
- Runtime testing is intentionally deferred in this profile; do not block review conclusions on unavailable runtime testing.
