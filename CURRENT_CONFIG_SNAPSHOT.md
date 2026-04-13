# Current Config Snapshot

This is the important default behavior of the current harness implementation.

## Core files
- `.agentic_env`
- `task.md`
- `review.md`
- `test_result.txt`
- `build.log`
- `agentic_tests.log`
- `agentic_loop.log`

## Core loop defaults
- session resume is default
- `--reset` clears saved sessions and resets control state
- non-reset startup runs Orchestrator coherency recovery first
- Worker resume prompt: `read task.md and fix accordingly`
- Reviewer standing review prompt: review all code changes since `REVIEW_BASE_COMMIT`
- Orchestrator actions: `continue|commit|test|stop`

## Genericization seam
The current script is already close to a profile-based harness. The main seam is:
- `CONTEXT_FILE`
- `TESTING_DOC_FILE`
- `LOOP_COHERENCY_RULES_FILE`
- `AGENT_BUILD_COMMAND`
- `AGENTIC_REMOTE_TEST_WRAPPER`
- `REVIEW_BASE_COMMIT`

Those should become profile inputs in the standalone repo.
