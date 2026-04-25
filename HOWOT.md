# Ceph Loop How-To

This file records:

- what to amend to run the Ceph-based loop
- how to create a runnable Ceph profile
- how to validate the profile before the first run
- how to start and resume the loop
- what would be needed to load reusable "skills"

## Current skill support

The harness does not load Codex skills directly today.

What it does support now is additive role guidance files:

- `WRITER_GUIDANCE_FILE`
- `REVIEWER_GUIDANCE_FILE`
- `COORDINATOR_GUIDANCE_FILE`

These are loaded from `profile.env` and appended into the runtime prompts for the writer, reviewer, and coordinator.

Practical meaning:

- if you only need reusable prompt guidance, the existing prompt files are already the right mechanism
- they are generic and reusable across runs because they are file-based
- they are reusable across profiles if you point multiple profiles at the same guidance files

If you want true "skill" loading in the harness itself, the minimal implementation would be:

1. Add skill config variables to `profile.env`, for example:
   - `COMMON_SKILL_FILES`
   - `WRITER_SKILL_FILES`
   - `REVIEWER_SKILL_FILES`
   - `COORDINATOR_SKILL_FILES`
2. Store each skill as a normal markdown file, for example:
   - `skills/ceph_state_machine.md`
   - `skills/kernel_submission_rules.md`
   - `skills/reviewer_bug_hunting.md`
3. Add a loader function in `bin/agentic-loop.sh` that:
   - resolves the configured file paths
   - concatenates them in a stable order
   - skips missing or empty files cleanly
4. Append the loaded skill text inside:
   - `worker_bootstrap_prompt()`
   - `reviewer_bootstrap_prompt()`
   - `orchestrator_bootstrap_prefix()`
5. Decide whether resume prompts should also include skills.
   Usually bootstrap-only is enough because the sessions already retain context.

If you want the fastest path, do not add a new skill system yet. Treat the role prompt files as lightweight reusable skills.

## Files to amend for the Ceph loop

Create a new profile directory such as `profiles/ceph-client-reset/`, then amend these files:

- `profiles/ceph-client-reset/profile.env`
  - set `CODEBASE_ROOT` to the Linux tree you want to automate
  - point the profile to its context, testing, coherency, prompt, and script files
  - set the Ceph SSH variables used by the remote wrapper
- `profiles/ceph-client-reset/context.md`
  - copy from `references/current-client_reset_context.md`
  - update branch, base ref, local paths, and any now-stale status
- `profiles/ceph-client-reset/testing.md`
  - copy from `references/current-client_reset_testing.md`
  - update success markers, artifact paths, and any changed stage behavior
- `profiles/ceph-client-reset/loop_coherency_rules.md`
  - copy from `references/current-loop_coherency_rules.md`
  - keep the action rules tight and Ceph-specific
- `profiles/ceph-client-reset/prompts/writer.md`
  - write Ceph-specific implementation guidance for the writer
- `profiles/ceph-client-reset/prompts/reviewer.md`
  - write Ceph-specific bug-finding and regression-review guidance
- `profiles/ceph-client-reset/prompts/coordinator.md`
  - write Ceph-specific coordination rules for deciding `continue|commit|test|stop`
- `profiles/ceph-client-reset/scripts/build.sh`
  - `cd "$CODEBASE_ROOT"`
  - run the authoritative kernel build command
- `profiles/ceph-client-reset/scripts/run_external_validation.sh`
  - start from `references/current-run_remote_client_reset_validation.sh`
  - keep the SSH/reboot/mount/validation/artifact flow aligned with your environment

Optional but useful:

- `profiles/ceph-client-reset/state/task.md`
  - seed the first task if you want a deterministic first loop instead of relying on coordinator recovery

## Ceph-specific variables for profile.env

At minimum, define these profile values:

```bash
CODEBASE_ROOT=/mnt/attached/linux
CONTEXT_FILE="$PROFILE_ROOT/context.md"
TESTING_DOC_FILE="$PROFILE_ROOT/testing.md"
LOOP_COHERENCY_RULES_FILE="$PROFILE_ROOT/loop_coherency_rules.md"
AGENT_BUILD_COMMAND="\"$PROFILE_ROOT/scripts/build.sh\""
AGENTIC_REMOTE_TEST_WRAPPER="$PROFILE_ROOT/scripts/run_external_validation.sh"
WRITER_GUIDANCE_FILE="$PROFILE_ROOT/prompts/writer.md"
REVIEWER_GUIDANCE_FILE="$PROFILE_ROOT/prompts/reviewer.md"
COORDINATOR_GUIDANCE_FILE="$PROFILE_ROOT/prompts/coordinator.md"
REVIEW_BASE_COMMIT=HEAD
MAX_ITERATIONS=0
AGENTIC_STREAM_OUTPUT=1
```

If you keep the current frozen Ceph SSH wrapper shape, also set:

```bash
REMOTE_TEST_TARGET=10.251.64.11
REMOTE_TEST_SSH_KEY="$HOME/.ssh/id_rsa_cloud"
REMOTE_REBOOT_COMMAND="~/update_reboot.sh"
REMOTE_MOUNT_COMMAND="~/mount.sh"
REMOTE_READY_COMMAND="hostname"
REMOTE_VALIDATION_COMMAND="sudo -n ~/linux/tools/testing/selftests/filesystems/ceph/run_validation.sh --mount-point /mnt/mycephfs"
REMOTE_DMESG_COMMAND="sudo -n dmesg -T"
REMOTE_REBOOT_WAIT_SECONDS=120
REMOTE_POLL_INTERVAL_SECONDS=5
REMOTE_READY_TIMEOUT_SECONDS=900
REMOTE_SSH_CONNECT_TIMEOUT=15
REMOTE_SSH_STRICT_HOST_KEY_CHECKING=accept-new
VALIDATION_SUCCESS_MARKER="RESULT: 5/5 stages passed"
VALIDATION_FAILURE_MARKER="FAIL"
```

Adjust every one of these to match the real Ceph validation environment.

## Create a Ceph profile

From the harness repo root:

```bash
./bin/create-profile.sh ceph-client-reset /mnt/attached/linux
cp references/current-client_reset_context.md profiles/ceph-client-reset/context.md
cp references/current-client_reset_testing.md profiles/ceph-client-reset/testing.md
cp references/current-loop_coherency_rules.md profiles/ceph-client-reset/loop_coherency_rules.md
cp references/current-run_remote_client_reset_validation.sh profiles/ceph-client-reset/scripts/run_external_validation.sh
chmod +x profiles/ceph-client-reset/scripts/run_external_validation.sh
```

Then amend:

- `profiles/ceph-client-reset/profile.env`
- `profiles/ceph-client-reset/prompts/writer.md`
- `profiles/ceph-client-reset/prompts/reviewer.md`
- `profiles/ceph-client-reset/prompts/coordinator.md`
- `profiles/ceph-client-reset/scripts/build.sh`

## Validate the config files first

Before the first real run, validate the shell files:

```bash
bash -n bin/agentic-loop.sh
bash -n bin/create-profile.sh
bash -n profiles/ceph-client-reset/scripts/build.sh
bash -n profiles/ceph-client-reset/scripts/run_external_validation.sh
```

Inspect the resolved profile configuration:

```bash
./bin/agentic-loop.sh --profile ceph-client-reset --verbose
```

Recommended preflight checks:

1. Run the build script directly and confirm it uses the correct Linux tree.
2. Run the external validation wrapper directly into a scratch output directory.
3. Confirm that `test_result.txt` is created and contains the expected machine-readable fields.

Example wrapper preflight:

```bash
PROFILE_ROOT=$PWD/profiles/ceph-client-reset \
CODEBASE_ROOT=/mnt/attached/linux \
profiles/ceph-client-reset/scripts/run_external_validation.sh \
  --out-dir /tmp/ceph-profile-check \
  --test-result-file /tmp/ceph-profile-check/test_result.txt
```

If the remote wrapper cannot pass this direct preflight, do not start the loop yet.

## Start the loop

First run from a clean state:

```bash
./bin/agentic-loop.sh --profile ceph-client-reset --reset
```

Resume a saved run:

```bash
./bin/agentic-loop.sh --profile ceph-client-reset
```

The loop keeps state under:

```text
profiles/ceph-client-reset/state/
```

Important runtime prerequisites:

- `claude` must be installed for the writer role
- `cursor-agent` must be installed for reviewer and coordinator roles
- the Linux tree at `CODEBASE_ROOT` must be a git worktree
- the SSH target and credentials used by the Ceph wrapper must be valid

## Suggested prompt edits

Keep these files short and additive. Do not rewrite the whole base contract there.

Writer prompt should emphasize:

- latest v2 teardown/state-machine design
- no reconnect-generation vestiges
- minimal in-scope kernel changes
- keep comments aligned with implementation

Reviewer prompt should emphasize:

- state-machine correctness
- teardown ordering and race safety
- build blockers
- remote-validation-blocking regressions
- vestigial manual-reset or reconnect logic

Coordinator prompt should emphasize:

- always choose one valid action
- use `test_result.txt` and `build.log` as authoritative recent evidence
- only choose `stop` when both code and validation state are complete
- encode unresolved failures as direct writer instructions in `task.md`

## Source references for the Ceph example

Use these frozen files as the original working example:

- `references/current-client_reset_context.md`
- `references/current-client_reset_testing.md`
- `references/current-loop_coherency_rules.md`
- `references/current-run_remote_client_reset_validation.sh`
- `references/current-agentic_dev_loop.sh`
- `profiles/ceph-client-reset-example/example_task.md`
