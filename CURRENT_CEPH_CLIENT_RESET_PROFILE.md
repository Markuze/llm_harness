# Current Ceph Client Reset Profile

This is the concrete project-specific profile embodied by the current Linux tree harness.

## Local profile inputs
- Context file: `client_reset_dir/client_reset_context.md`
- Testing doc: `client_reset_dir/client_reset_testing.md`
- Coherency rules: `client_reset_dir/loop_coherency_rules.md`
- External validation wrapper: `client_reset_dir/run_remote_client_reset_validation.sh`
- Review base commit: `6de23f81a5e08be8fbf5e8d7e9febc72a5b5f27f`

## Authoritative local build

The Worker bootstrap prompt tells the agent the real build command explicitly so it does not invent one. The harness also runs the build itself and captures output into `build.log`.

## External validation sequence

The current external validation is remote and Ceph/client-reset specific.

Sequence:
1. SSH to `10.251.64.11` with `~/.ssh/id_rsa_cloud`
2. Run `~/update_reboot.sh` and capture its output
3. Sleep 120 seconds
4. Poll `hostname` over SSH until the machine is reachable again
5. Run `~/mount.sh`
6. Run `run_validation` remotely from `~/linux`
7. Collect validation output
8. Collect remote `dmesg`
9. If validation fails, fetch the remote artifact directory into `test_results_<pass_id>/`

## Remote prerequisites
- the remote machine already has a `~/linux` checkout
- the remote machine already has `~/update_reboot.sh`
- the remote machine already has `~/mount.sh`
- the SSH key `~/.ssh/id_rsa_cloud` exists locally
- the remote checkout is on the branch that should be updated by `git pull --rebase`

## Success and failure signals

Current success marker:
- `RESULT: 5/5 stages passed`

Current failure signals:
- non-zero external validation exit code
- stage-level `FAIL` lines in validation output
- missing success marker in the summary

## Why this belongs in a profile

None of the above should live in the generic harness core. In the standalone repo, this entire behavior should move under an example or real project profile.
