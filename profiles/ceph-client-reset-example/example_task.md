# Example Task: Ceph SSH Client Reset Loop

Use this as a model task for a profile that automates the original Ceph client-reset workflow over SSH.

## Goal

Drive one orchestrated loop against a Linux/Ceph tree where:

- the writer fixes the client-reset issue in the kernel tree
- the reviewer checks the code plus local build output
- the coordinator decides whether to continue fixing, commit, run remote validation, or stop

## Codebase

- target repo: Linux tree under a profile-supplied `CODEBASE_ROOT`
- local validation: kernel build in the target tree
- external validation: remote reboot, remount, test run, artifact capture, and `dmesg` collection over SSH

## Remote validation shape

The frozen working example uses these profile-level concerns:

- remote host reachable over SSH
- dedicated SSH key
- reboot command
- ready-probe command
- mount command
- validation command
- `dmesg` capture command
- failure-artifact fetch path

Reference implementation:

- [current-run_remote_client_reset_validation.sh](../../references/current-run_remote_client_reset_validation.sh)

## Writer task shape

The coordinator should write concrete tasks like:

1. inspect the client-reset implementation and current state-machine behavior
2. remove stale manual-reset or reconnect-generation logic if it no longer belongs
3. make the minimal code change needed for the failing Ceph reset case
4. keep comments aligned with the latest teardown/recovery design
5. leave the tree ready for the authoritative build command

## Reviewer focus

The reviewer should explicitly check:

- state-machine correctness
- teardown/reconnect ordering
- vestigial code from obsolete manual-reset behavior
- mismatch between implementation and comments
- local build failures or warnings that block remote validation

## Coordinator focus

The coordinator should explicitly manage:

- coherent `.agentic_env` state
- whether `task.md` is empty or not for each action
- whether code is ready to commit before remote testing
- whether failed remote validation needs more code changes or a rerun
- whether fetched remote artifacts and `dmesg` indicate a real regression

## SSH-specific issue checklist

Keep these concerns organized in the task or profile docs instead of leaking them into the generic harness:

- remote reboot timing and timeout values
- SSH connectivity and strict-host-key behavior
- mount preconditions on the remote machine
- exact validation success and failure markers
- remote artifact directory naming
- `scp` failure handling
- `dmesg` collection on failure and on pass

## Completion criteria

The loop should reach `AGENTIC_ACTION=stop` and `AGENTIC_CODE_READY=1` only when:

- the kernel tree builds with the authoritative build command
- the remote Ceph validation wrapper reports pass
- no follow-up cleanup remains in the target code

## Frozen references

Treat these files as the example source of truth for the original Ceph workflow:

- [current-client_reset_context.md](../../references/current-client_reset_context.md)
- [current-client_reset_testing.md](../../references/current-client_reset_testing.md)
- [current-loop_coherency_rules.md](../../references/current-loop_coherency_rules.md)
- [current-run_remote_client_reset_validation.sh](../../references/current-run_remote_client_reset_validation.sh)
- [current-agentic_dev_loop.sh](../../references/current-agentic_dev_loop.sh)
