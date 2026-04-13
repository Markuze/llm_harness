# Known Issues And Notes

## Historical unbound-variable error

Observed message:

```text
./agentic_dev_loop.sh: line 1439: iteration: unbound variable
```

Most likely cause:
- the running shell instance hit a scope bug under `set -u` where a late checkpoint referenced the local `iteration` variable after the relevant code path had already unwound or after the in-memory script diverged from the file later edited on disk
- persisted control state still landed cleanly in `AGENTIC_ACTION=stop` / `AGENTIC_CODE_READY=1`, so this looked like a teardown-path bug rather than state corruption

Practical takeaway:
- treat persisted `.agentic_env` and `agentic_loop.log` as the source of truth for final state
- keep stop/checkpoint logic conservative and re-test signal handling after extraction into the standalone repo

## Reviewer feedback loop
- the current harness still has a TODO to feed explicit Orchestrator rebuttals/guidance back into Reviewer-1 on later passes
- that should become a tracked enhancement in the standalone repo
