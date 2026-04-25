# Carry-Over Review Context For The Original Client-Reset Patchset

Use this file as bootstrap context when rebasing the patch series. It
captures the kinds of issues that were already identified on the
original branch.

This is not authoritative live reviewer output. The current reviewer
must still judge the rebased code as it exists today.

## Overall intent

- keep the original v2 teardown/state-machine design
- fix correctness, rebase fallout, stale comments, and patch-series
  hygiene
- do not introduce architectural redesign during the rebase

## Carry-over review themes

### Patch-series quality

- make the patch split and ordering easy to defend upstream
- keep mechanical changes separated from semantic fixes where practical
- ensure commit messages explain the reason for the change, not only the
  mechanics
- drop local-only or DO NOT COMMIT artifacts before the branch is deemed
  upstream-ready

### Flag conversion and helper cleanup

- if inode-flag conversion remains partial, either complete the intended
  conversion or narrow the commit message claim
- preserve the historical bit gap intentionally and comment it if needed
- remove or justify redundant locking around atomic bit operations

### Peer-reset and reconnect handling

- preserve the v2 direction away from reconnect-driven recovery
- document or clean up stale TOCTOU-looking logic in session-state
  snapshots and reconnect paths
- reduce misleading error logging for expected races during reset
- ensure wakeups and session references are justified and commented

### Cap-flush diagnostics and wait behavior

- avoid unbounded diagnostic spam while dumping cap-flush state
- use explicit read-side annotations such as `READ_ONCE()` where
  diagnostics cross lock domains
- make comments and commit messages honest about whether waits are truly
  bounded or only periodically diagnosed

### Request gating and state-machine correctness

- confirm request retry behavior really matches the gating comments
- keep return codes sensible for VFS-facing behavior
- remove redundant initialization noise that obscures the real logic
- keep the state machine and teardown sequencing explicit and coherent

### Debugfs and manual trigger path

- keep the trigger/status debugfs behavior simple and maintainable
- avoid unnecessary debugfs boilerplate if the current kernel style does
  not require it
- make sure the manual trigger path is clearly documented and remains a
  debug/recovery tool, not a new architecture

### Core reset implementation

- prioritize race safety in drain, teardown, and session revalidation
- avoid fragile assumptions about which flush entry or session object is
  "last" or uniquely wake-worthy
- make sure request wakeups, teardown ordering, and post-reset recovery
  are easy to reason about

## Rebase guidance

When deciding whether a finding still applies on the rebased branch:
- prioritize correctness and upstream readability
- prefer the smallest fix that preserves original design intent
- if a prior finding no longer applies because the rebase changed the
  surrounding code, do not force it back in artificially

## Submission bar

Do not treat the rebased series as ready merely because it builds.
Readiness requires:
- functional correctness
- passing validation
- coherent patch structure
- acceptable commit messages
- no leftover local-only artifacts
