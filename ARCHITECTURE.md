# Harness Architecture

## Roles

### Worker
- reads `task.md`
- applies code changes
- may run the authoritative build command if needed
- skipped when `task.md` is empty

### Reviewer-1
- reviews current code and build output
- writes only review text to `review.md`
- should not make control decisions

### Orchestrator
- resolves loop state
- writes the next action into `.agentic_env`
- writes concrete next-step work into `task.md` when action is `continue`
- runs a coherency recovery pass on resumed runs

## Core artifacts
- `.agentic_env`: authoritative control file
- `task.md`: Worker instructions
- `review.md`: latest reviewer output
- `test_result.txt`: latest external test result
- `build.log`: latest local build output
- `agentic_tests.log`: latest external validation wrapper output
- `agentic_loop.log`: high-level status log

## Core loop
1. Load and normalize control state.
2. If resuming, run Orchestrator coherency recovery before the loop.
3. If `task.md` is non-empty, run Worker.
4. Run local build.
5. Run Reviewer-1.
6. Run Orchestrator on review results.
7. If action is `commit`, commit/push and run external validation.
8. If action is `test`, run external validation.
9. Run Orchestrator on test results.
10. Repeat until `AGENTIC_ACTION=stop` and `AGENTIC_CODE_READY=1`.

## Control-state recovery

If `.agentic_env` is incoherent or unsupported, the harness does not blindly continue.
It re-prompts the Orchestrator with the coherency prompt and requires a clean next state.
