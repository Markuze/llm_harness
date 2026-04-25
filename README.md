# Agentic Harness

This repo now contains a profile-driven harness skeleton plus the frozen Ceph/Linux references it was extracted from.

## What is here

- `bin/agentic-loop.sh`: reusable loop entrypoint
- `bin/create-profile.sh`: scaffold a new profile directory
- `profiles/example/`: working example profile that targets this repo
- `profiles/ceph-client-reset-example/`: organized Ceph/SSH-specific example task built from the frozen references
- `references/`: frozen copies of the original Ceph/Linux implementation
- root docs and templates: contracts, migration notes, and profile guidance

## Profile model

Each profile owns:

- the target `CODEBASE_ROOT`
- project context, testing guide, and coherency rules
- writer, reviewer, and coordinator guidance files
- build and external validation scripts
- profile-local state under `profiles/<name>/state/`

The harness runs from the target codebase root, but keeps loop state in the profile directory so the target repo is not polluted with harness artifacts.

## Quick start

Create a new profile:

```bash
./bin/create-profile.sh my-target /abs/path/to/codebase
```

Edit the generated files under `profiles/my-target/`, then run:

```bash
./bin/agentic-loop.sh --profile my-target --verbose
```

## Example material

- Generic example: [profiles/example](./profiles/example)
- Ceph/SSH orchestrated-loop task: [profiles/ceph-client-reset-example/example_task.md](./profiles/ceph-client-reset-example/example_task.md)
- Frozen Ceph implementation: [references](./references)

## Supporting docs

Start with [PROFILE_CONTRACT.md](./PROFILE_CONTRACT.md), [CONFIG_REFERENCE.md](./CONFIG_REFERENCE.md), and [ARTIFACT_CONTRACT.md](./ARTIFACT_CONTRACT.md). The older extraction notes remain available in [PLAN.md](./PLAN.md) and [REPO_LAYOUT.md](./REPO_LAYOUT.md).
