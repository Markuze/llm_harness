# Decisions Captured From The Build-Out

## Core loop decisions
- Resume is the silent default.
- `--reset` exists for forced fresh bootstrap.
- `MAX_ITERATIONS=0` or unset means unlimited.
- Worker is skipped if `task.md` is empty.
- Reviewer writes only review text.
- Orchestrator is the only agent allowed to choose the next control action.

## Control-state decisions
- Valid actions are exactly `continue`, `commit`, `test`, `stop`.
- `AGENTIC_CODE_READY=1` is only valid with `AGENTIC_ACTION=stop`.
- On resumed runs, Orchestrator must first reconcile saved state before new work begins.
- If control state is incoherent, reprompt Orchestrator with the coherency prompt instead of blindly continuing.

## Orchestrator behavior decisions
- Open questions are allowed, but they must not block the loop.
- Code should be kept clean, tight, and in scope.
- Vestigial code and speculative future-work scaffolding should be removed rather than carried forward.
- If a recovered state says `commit` or `test`, the loop should honor it immediately instead of forcing another Worker/Reviewer pass first.

## Validation decisions
- External validation should be project-specific and live behind a single wrapper entry point.
- Validation output should be summarized into a machine-readable `test_result.txt`.
- On failure, collect enough artifacts for Orchestrator review.
- `dmesg` collection is part of the failure capture path.

## Operational decisions
- `Ctrl-C` / `SIGTERM` should stop at safe checkpoints, not by corrupting state.
- A stop file is useful for one-shot clean stops without killing the shell job.
