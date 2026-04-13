# Proposed Repo Layout

```text
agentic-harness/
  README.md
  LICENSE
  docs/
    architecture.md
    profile-contract.md
    config-reference.md
    prompt-contract.md
    bootstrap-checklist.md
    known-issues.md
  bin/
    agentic-loop.sh
  prompts/
    worker_bootstrap.txt
    reviewer_bootstrap.txt
    orchestrator_bootstrap.txt
    orchestrator_coherency.txt
    orchestrator_post_review.txt
    orchestrator_post_test.txt
  profiles/
    example/
      profile.env
      context.md
      testing.md
      loop_coherency_rules.md
      scripts/
        build.sh
        run_external_validation.sh
  references/
    current-agentic_dev_loop.sh
    current-run_remote_client_reset_validation.sh
    current-client_reset_context.md
    current-client_reset_testing.md
    current-loop_coherency_rules.md
```

## Design intent

- `bin/agentic-loop.sh`: core reusable harness
- `prompts/`: extracted prompt templates for maintainability
- `profiles/<name>/`: all project-specific data and scripts
- `references/`: frozen copies of the current implementation used during migration
