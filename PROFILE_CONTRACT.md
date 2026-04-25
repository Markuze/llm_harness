# Profile Contract

A project profile should provide all project-specific knowledge and execution hooks without requiring changes to the core loop.

## Required files
- `profile.env`: profile-specific environment defaults, including `CODEBASE_ROOT`
- `context.md`: durable project context the agents should read once at bootstrap
- `testing.md`: how to interpret external test results
- `loop_coherency_rules.md`: rules the Coordinator/Orchestrator must follow when reconciling saved state
- `prompts/writer.md`: extra guidance for the Writer/Worker role
- `prompts/reviewer.md`: extra guidance for the Reviewer role
- `prompts/coordinator.md`: extra guidance for the Coordinator/Orchestrator role
- `scripts/build.sh`: authoritative local build entry point
- `scripts/run_external_validation.sh`: authoritative external validation entry point

## Required behavior

### profile.env
- must define `CODEBASE_ROOT`
- may override any harness path or model variable
- should point prompt and script paths back into the profile directory
- should keep project-specific behavior out of the core loop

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
- should describe the target repo, not the harness repo

### Coherency rules file
- defines what a valid resumed loop state looks like
- defines what `continue`, `commit`, `test`, and `stop` mean for this project
- should tell the Coordinator/Orchestrator how to treat open questions without blocking the run

### Prompt guidance files
- should capture project-specific instructions for each role
- should stay additive; the harness still owns the base control-flow prompt
- should avoid duplicating the generic loop contract
