# Profile Contract

A project profile should provide all project-specific knowledge and execution hooks without requiring changes to the core loop.

## Required files
- `context.md`: durable project context the agents should read once at bootstrap
- `testing.md`: how to interpret external test results
- `loop_coherency_rules.md`: rules the Orchestrator must follow when reconciling saved state
- `scripts/build.sh`: authoritative local build entry point
- `scripts/run_external_validation.sh`: authoritative external validation entry point
- `profile.env`: profile-specific environment defaults

## Required behavior

### Build script
- deterministic entry point for local validation
- exits 0 on success, non-zero on failure
- writes meaningful output to stdout/stderr for capture into `build.log`

### External validation script
- deterministic entry point for project-specific test/validation
- exits 0 on success, non-zero on failure
- accepts an output directory and a `test_result.txt` path
- writes a machine-readable summary into `test_result.txt`

### Context file
- single source of truth for project state
- should explain current design, important files, build command, and submission constraints

### Coherency rules file
- defines what a valid resumed loop state looks like
- defines what `continue`, `commit`, `test`, and `stop` mean for this project
- should tell the Orchestrator how to treat open questions without blocking the run
