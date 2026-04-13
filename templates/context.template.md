# Project Context

Single source of truth for the current state of the project.

## Problem
- What problem is being solved?
- What user-visible or system-visible failure is being fixed?

## Branch / repo state
- Base branch or baseline commit
- Current working branch
- Important not-for-submission artifacts

## Current design
- Current architecture
- Important state machine or control flow
- What survives / what is discarded during recovery operations

## Key files
- implementation files
- validation files
- docs the agents must know

## Build
```bash
./profiles/example/scripts/build.sh
```

## Validation
```bash
./profiles/example/scripts/run_external_validation.sh --out-dir /tmp/example --test-result-file test_result.txt
```

## Submission / cleanup constraints
- what must never be committed
- what must be removed or squashed before submission
