# Test Plan And Expected Output

## Quick start
```bash
./profiles/example/scripts/run_external_validation.sh --out-dir /tmp/example --test-result-file test_result.txt
```

## Test stages
- Stage 1: baseline
- Stage 2: targeted corner cases
- Stage 3: normal stress / integration
- Stage 4: aggressive stress / edge behavior
- Stage 5: final status check

## Success contract
- exact success marker(s)
- required exit code
- required final state fields

## Failure interpretation
- what counts as an environment problem
- what counts as a feature regression
- what logs or artifacts should be fetched on failure

## Artifacts
- output directory structure
- key log names
- how the wrapper should summarize pass/fail into `test_result.txt`
