# Quick Start

This is the shortest path to a minimal functional profile. Follow these steps from the harness repo root and you should get to a real loop run quickly.

## Prereqs

You need a target repo that is already a git worktree, plus the agent CLIs the harness uses. The writer uses `claude`; the reviewer and coordinator use `cursor-agent`.

```bash
command -v claude
command -v cursor-agent
git -C /abs/path/to/target/repo rev-parse --is-inside-work-tree
```

## Create A Profile

This creates the profile directory with the files the loop expects. Replace the name and target path with your own values.

```bash
./bin/create-profile.sh my-profile /abs/path/to/target/repo
```

This gives you:

```text
profiles/my-profile/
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
```

## Edit The Minimum Files

These are the smallest set of files you need to make useful. Keep them short at first; you can improve them after the first loop works.

### `profiles/my-profile/profile.env`

This wires the profile to the target repo and the profile-local files. Set `CODEBASE_ROOT` and leave the file paths pointing into the profile.

```bash
CODEBASE_ROOT=/abs/path/to/target/repo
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

### `profiles/my-profile/scripts/build.sh`

This is the authoritative local validation command. Make it `cd` into the target repo and run the real build or test command.

```bash
#!/usr/bin/env bash
set -euo pipefail

cd "$CODEBASE_ROOT"
make -j"$(nproc)"
```

### `profiles/my-profile/scripts/run_external_validation.sh`

This is the authoritative external validation entrypoint. For a first working loop, keep it simple and deterministic; you can swap in remote or SSH-based validation after the loop is running.

```bash
#!/usr/bin/env bash
set -euo pipefail

OUT_DIR=""
TEST_RESULT_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out-dir)
      OUT_DIR="$2"
      shift 2
      ;;
    --test-result-file)
      TEST_RESULT_FILE="$2"
      shift 2
      ;;
    *)
      exit 1
      ;;
  esac
done

mkdir -p "$OUT_DIR"
mkdir -p "$(dirname "$TEST_RESULT_FILE")"
cd "$CODEBASE_ROOT"

cat >"$TEST_RESULT_FILE" <<EOF
result=pass
validation_summary=minimal validation passed
scripted_validation_result=pass
EOF
```

### `profiles/my-profile/context.md`

This is the writer/reviewer/coordinator bootstrap context. Start with a few lines: what the target repo is, what problem you are working on, the important files, and the real build command.

### `profiles/my-profile/testing.md`

This tells the coordinator how to read `test_result.txt`. Start with the success condition and what counts as pass or fail.

### `profiles/my-profile/loop_coherency_rules.md`

This defines what `continue`, `commit`, `test`, and `stop` mean for the target project. Keep the initial version strict and simple: `continue` means a non-empty task file; `commit|test|stop` mean an empty task file.

### `profiles/my-profile/prompts/*.md`

These are additive role instructions, not full prompts. Keep them short and specific to the project.

Suggested starting content:

```text
writer.md: make the smallest correct change and keep edits in scope
reviewer.md: focus on bugs, regressions, and missing validation
coordinator.md: always choose one valid action and write direct task instructions
```

## Make The Scripts Executable

The loop shells out to these files directly. Mark them executable once after editing.

```bash
chmod +x profiles/my-profile/scripts/build.sh
chmod +x profiles/my-profile/scripts/run_external_validation.sh
```

## Validate The Profile

Do the shell syntax checks first. This catches broken scripts before you start the agents.

```bash
bash -n bin/agentic-loop.sh
bash -n bin/create-profile.sh
bash -n profiles/my-profile/scripts/build.sh
bash -n profiles/my-profile/scripts/run_external_validation.sh
```

Then inspect the resolved config:

```bash
./bin/agentic-loop.sh --profile my-profile --verbose
```

## Preflight The Profile Scripts

Run the build script directly and make sure it hits the right target repo. Then run the external wrapper directly and make sure it writes `test_result.txt`.

```bash
PROFILE_ROOT=$PWD/profiles/my-profile \
CODEBASE_ROOT=/abs/path/to/target/repo \
profiles/my-profile/scripts/build.sh
```

```bash
PROFILE_ROOT=$PWD/profiles/my-profile \
CODEBASE_ROOT=/abs/path/to/target/repo \
profiles/my-profile/scripts/run_external_validation.sh \
  --out-dir /tmp/my-profile-check \
  --test-result-file /tmp/my-profile-check/test_result.txt
```

```bash
cat /tmp/my-profile-check/test_result.txt
```

## Seed The First Task

The cleanest first run is to give the writer a real task up front. Put one concrete task into `profiles/my-profile/state/task.md`.

Example:

```bash
mkdir -p profiles/my-profile/state
cat > profiles/my-profile/state/task.md <<'EOF'
Inspect the target repo, identify the smallest useful bug fix or cleanup, implement it, and leave the tree ready for the authoritative build command.
EOF
```

## Start The Loop

Use `--reset` the first time so you start from a clean state. After that, omit `--reset` to resume.

```bash
./bin/agentic-loop.sh --profile my-profile --reset
```

Resume:

```bash
./bin/agentic-loop.sh --profile my-profile
```

## Ceph Variant

If you want the Ceph loop specifically, create `profiles/ceph-client-reset/` the same way and then copy in the frozen reference files. The source references are:

```text
references/current-client_reset_context.md
references/current-client_reset_testing.md
references/current-loop_coherency_rules.md
references/current-run_remote_client_reset_validation.sh
profiles/ceph-client-reset-example/example_task.md
```

Start with a simple local `run_external_validation.sh` if needed, get one loop running, then swap in the real SSH-based Ceph wrapper.
