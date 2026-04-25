# Config Reference

## Required profile variables
- `CODEBASE_ROOT`

## Core path variables
- `AGENTIC_ENV_FILE`
- `DEFAULT_TASK_FILE`
- `REVIEW_FILE`
- `TEST_RESULT_FILE`
- `BUILD_LOG_FILE`
- `TEST_LOG_FILE`
- `AGENTIC_STATUS_LOG_FILE`
- `STATE_ROOT`

## Profile content variables
- `CONTEXT_FILE`
- `TESTING_DOC_FILE`
- `LOOP_COHERENCY_RULES_FILE`
- `WRITER_GUIDANCE_FILE`
- `REVIEWER_GUIDANCE_FILE`
- `COORDINATOR_GUIDANCE_FILE`
- `REVIEW_BASE_COMMIT`

## Agent/session variables
- `AGENT_SESSION_DIR`
- `WORKER_SESSION_FILE`
- `REVIEWER_SESSION_FILE`
- `ORCHESTRATOR_SESSION_FILE`
- `WORKER_AGENT_MODEL`
- `REVIEWER_AGENT_MODEL`
- `ORCHESTRATOR_AGENT_MODEL`
- `WORKER_AGENT_EFFORT`
- `REVIEWER_AGENT_EFFORT`
- `ORCHESTRATOR_AGENT_EFFORT`

## Execution variables
- `AGENT_BUILD_COMMAND`
- `MAX_ITERATIONS`
- `RETRY_DELAY`
- `AGENTIC_STREAM_OUTPUT`
- `AGENTIC_STOP_FILE`
- `AGENTIC_PROFILE`
- `PROFILE_ENV_FILE`

## External validation variables
- `AGENTIC_REMOTE_TEST_WRAPPER`
- `REMOTE_TEST_ARTIFACTS_ROOT`
- wrapper-specific settings such as target host, ssh key, timeouts, and validation command

## Current direction

Put project-specific values in `profiles/<name>/profile.env`, and keep harness-generated state in `profiles/<name>/state/`.
