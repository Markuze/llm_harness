# Project Context

This example profile targets the harness repository itself so the profile layout is self-contained and runnable.

## Problem
- Build a reusable automation harness that can point at another git worktree through `CODEBASE_ROOT`.
- Keep project-specific docs, scripts, prompts, and state under one profile directory.

## Current design
- `bin/agentic-loop.sh` is the reusable loop entrypoint.
- `bin/create-profile.sh` scaffolds a new profile directory.
- `profiles/<name>/` holds the codebase root, role guidance, docs, scripts, and state for one automated target.

## Key files
- `bin/agentic-loop.sh`
- `bin/create-profile.sh`
- `profiles/example/profile.env`
- `profiles/example/prompts/`
- `profiles/example/scripts/`

## Build
The authoritative build entrypoint for this example profile is:

```bash
"$PROFILE_ROOT/scripts/build.sh"
```

## Validation
The authoritative validation entrypoint for this example profile is:

```bash
$PROFILE_ROOT/scripts/run_external_validation.sh --out-dir /tmp/example --test-result-file /tmp/example/test_result.txt
```

## Submission constraints
- Do not commit generated `profiles/*/state/` artifacts.
- Keep the harness generic; project-specific behavior belongs in profiles, not the core loop.
- Avoid editing frozen references unless the migration docs themselves need updating.
