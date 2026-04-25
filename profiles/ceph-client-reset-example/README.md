# Ceph Client Reset Example

This directory keeps the original Ceph/SSH-specific workflow organized as a concrete example of a working orchestrated loop.

It is intentionally separate from the generic harness profile model:

- the generic loop lives in `bin/agentic-loop.sh`
- the frozen Ceph implementation stays under `references/`
- this directory explains how to turn that frozen flow into a profile-driven task

Start with [example_task.md](./example_task.md), then cross-reference:

- [current-client_reset_context.md](../../references/current-client_reset_context.md)
- [current-client_reset_testing.md](../../references/current-client_reset_testing.md)
- [current-loop_coherency_rules.md](../../references/current-loop_coherency_rules.md)
- [current-run_remote_client_reset_validation.sh](../../references/current-run_remote_client_reset_validation.sh)
- [current-agentic_dev_loop.sh](../../references/current-agentic_dev_loop.sh)
