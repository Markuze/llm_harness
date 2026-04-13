# Extraction Backlog

## First-pass repo tasks
- move the core loop into `bin/agentic-loop.sh`
- move project files into `profiles/`
- replace embedded file defaults with profile-relative defaults
- write a top-level README and one example profile walkthrough

## Prompt extraction tasks
- move long prompt text out of the shell script
- keep interpolation variables in one place
- make role prompt files testable and diffable

## Hardening tasks
- add shell linting / CI
- add a non-network smoke test profile
- retest signal / stop-file handling after extraction
- add a deterministic profile loader instead of loose env overrides

## Behavioral follow-ups
- feed explicit Orchestrator rebuttals back into Reviewer-1 on follow-up passes
- make the action/task contract explicit in standalone tests
- decide whether commit/test execution should live in a shared helper instead of duplicated shell branches

## Nice-to-haves
- profile discovery CLI
- JSON/YAML config option for profile metadata
- richer test-result schema for wrappers that have multiple stages or artifact classes
