# Agentic Harness Repo Reference Pack

This directory is the handoff pack for extracting the current loop into a dedicated standalone repository.

The goal of the dedicated repo is to keep the harness generic:
- swap in a project-specific context file
- swap in a project-specific testing doc
- swap in project-specific build and external validation scripts
- keep the loop, control-state handling, coherency recovery, and agent role contract reusable

This pack contains:
- an extraction plan
- the proposed standalone repo layout
- the control-state and profile contracts
- the artifact contract and current run snapshot
- prompt and role guidance
- generic template files
- copies of the current Linux/Ceph-specific implementation as reference material

Start with [PLAN.md](./PLAN.md), then [REPO_LAYOUT.md](./REPO_LAYOUT.md), then [PROFILE_CONTRACT.md](./PROFILE_CONTRACT.md), then [ARTIFACT_CONTRACT.md](./ARTIFACT_CONTRACT.md), then [CURRENT_CEPH_CLIENT_RESET_PROFILE.md](./CURRENT_CEPH_CLIENT_RESET_PROFILE.md).
