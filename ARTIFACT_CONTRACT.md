# Artifact Contract

This document defines the on-disk files the current harness uses to coordinate work.

## Control file
- `.agentic_env`: persisted control state written and read between loop steps

Current required keys:
- `AGENTIC_CODE_READY`
- `AGENTIC_ACTION`
- `AGENTIC_TASK_FILE`
- `AGENTIC_COMMIT_MESSAGE`

Allowed actions:
- `continue`
- `commit`
- `test`
- `stop`

Required invariants:
- `AGENTIC_CODE_READY=1` is only coherent with `AGENTIC_ACTION=stop`
- `AGENTIC_ACTION=continue` requires a non-empty `task.md`
- `AGENTIC_ACTION=commit|test|stop` requires `task.md` to be empty

## Work artifacts
- `task.md`: concrete next implementation instructions for the Worker
- `review.md`: Reviewer-1 assessment of the current code state
- `test_result.txt`: machine-readable external validation summary for Orchestrator review

Intended ownership:
- Worker reads `task.md`
- Reviewer writes `review.md`
- Orchestrator reads `review.md` and `test_result.txt`, writes `task.md` and `.agentic_env`

## Diagnostic artifacts
- `build.log`: output of the authoritative local build command
- `agentic_worker_output.txt`: raw Worker response
- `agentic_reviewer_output.txt`: raw Reviewer-1 response
- `agentic_orchestrator_output.txt`: raw Orchestrator response
- `agentic_tests.log`: detailed external validation log
- `agentic_loop.log`: single-line stage/status log for operators

## Session artifacts
- `.agentic_sessions/writer.session`
- `.agentic_sessions/reviewer.session`
- `.agentic_sessions/orchestrator.session`

These persist the underlying agent session ids across resumed runs.

## External validation artifacts
- `test_results_<pass_id>/`: fetched remote artifacts when external validation fails

Typical contents:
- copied remote validation output directory
- `dmesg` capture
- stage logs and failure details

## Stop and control helpers
- `.agentic_stop`: one-shot request for a clean stop at the next safe checkpoint

## Coherency recovery expectation

On non-reset startup, or whenever state becomes invalid, the Orchestrator should reconcile:
- `.agentic_env`
- `task.md`
- `review.md`
- `test_result.txt`

The result should be one coherent next state that satisfies the invariants above.
