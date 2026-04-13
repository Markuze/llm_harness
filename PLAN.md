# Extraction Plan

## Goal

Create a standalone `agentic-harness` repo whose core loop is reusable across projects and whose project-specific behavior is provided through a profile.

## Scope split

### Core harness
- control-state parsing and normalization
- coherency recovery pass
- Worker / Reviewer / Orchestrator role loop
- resume vs reset behavior
- status logging
- commit gating and staging hygiene
- stop-file and signal-based early stop

### Profile-specific inputs
- project context file
- testing doc
- coherency rules file
- build command or build script
- external validation script
- optional review base ref
- optional profile-specific reviewer/orchestrator guidance

## Recommended extraction phases

### Phase 1: Lift current harness as-is
- move the loop script into the new repo with minimal renaming
- move the remote validation wrapper into an `examples/` or `profiles/ceph-client-reset/` profile
- keep prompt text embedded initially
- keep current file contracts intact

### Phase 2: Introduce profile layout
- replace hardcoded project file paths with profile-relative defaults
- require a profile directory containing `context.md`, `testing.md`, `loop_coherency_rules.md`, `scripts/build.sh`, and `scripts/run_external_validation.sh`
- add `profile.env` support

### Phase 3: Extract prompt assembly from the main script
- move long prompt bodies into template files or shell heredoc fragments under `prompts/`
- keep only variable interpolation and role dispatch in the main loop

### Phase 4: Add packaging and polish
- top-level README
- sample profile
- setup checklist
- shell linting / CI
- smoke test for agent bootstrap/resume

## First repo milestone

The first standalone repo should ship with:
- one generic loop script
- one example profile
- one README explaining the profile contract
- one example external validation script
- one copy of the current Linux/Ceph profile as a migration reference
