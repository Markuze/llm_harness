# Proposed Repo Layout

```text
agentic-harness/
  README.md
  bin/
    agentic-loop.sh
    create-profile.sh
  profiles/
    example/
      profile.env
      context.md
      testing.md
      loop_coherency_rules.md
      prompts/
        writer.md
        reviewer.md
        coordinator.md
      scripts/
        build.sh
        run_external_validation.sh
      state/
    ceph-client-reset-example/
      README.md
      example_task.md
  references/
    current-agentic_dev_loop.sh
    current-run_remote_client_reset_validation.sh
    current-client_reset_context.md
    current-client_reset_testing.md
    current-loop_coherency_rules.md
```

## Design intent

- `bin/agentic-loop.sh`: core reusable harness
- `bin/create-profile.sh`: scaffold a new profile directory
- `profiles/<name>/`: all project-specific data, prompts, scripts, and state
- `profiles/ceph-client-reset-example/`: organized task-oriented example built from the original Ceph/SSH flow
- `references/`: frozen copies of the current implementation used during migration
