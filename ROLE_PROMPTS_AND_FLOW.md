# Role Prompts And Flow

## Worker
Bootstrap intent:
- read durable project context once
- retain the authoritative build command
- accept a simple standing task prompt

Resume intent:
- short prompt only
- `read task.md and fix accordingly`

## Reviewer-1
Bootstrap intent:
- read project context once
- review current code state plus build output
- write only review text into `review.md`

Resume intent:
- keep the prompt short
- reuse the same standing review shape

## Orchestrator
Bootstrap intent:
- read context, testing doc, and coherency rules once
- learn the exact allowed control actions
- learn that open questions must not block progress

Coherency pass intent:
- reconcile saved artifacts into one coherent state before resuming work
- ensure `task.md` and `.agentic_env` agree

Post-review intent:
- read `review.md`
- choose `continue`, `commit`, `test`, or `stop`
- write concrete work only when action is `continue`

Post-test intent:
- read `test_result.txt`
- decide whether to continue fixing, rerun testing, or stop

## Current flow
1. Optional reset or resume.
2. Non-reset coherency recovery.
3. Worker if `task.md` is non-empty.
4. Local build.
5. Reviewer-1.
6. Orchestrator post-review.
7. Commit/test path if requested.
8. Orchestrator post-test.
9. Repeat or stop.
