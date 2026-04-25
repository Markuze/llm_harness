# Testing Guide

## Validation entrypoint
- `profiles/example/scripts/run_external_validation.sh --out-dir <dir> --test-result-file <path>`

## Success contract
- Both harness entrypoint scripts must pass `bash -n`.
- The wrapper must write `result=pass` into `test_result.txt`.

## Failure interpretation
- Syntax errors in `bin/agentic-loop.sh` or `bin/create-profile.sh` are product failures.
- Missing output files from the wrapper are wrapper failures.

## Notes for the coordinator
- This example validation is local and deterministic.
- If syntax checks fail, the next action should normally be `continue` with concrete fix instructions.
