#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

usage() {
  cat <<'EOF'
Usage:
  ./bin/create-profile.sh <profile-name> <codebase-root>

Example:
  ./bin/create-profile.sh linux-reset /mnt/attached/linux
EOF
}

resolve_path() {
  local base="$1"
  local path="$2"

  if [[ "$path" == /* ]]; then
    if command -v realpath >/dev/null 2>&1; then
      realpath -m "$path"
    else
      printf '%s\n' "$path"
    fi
    return 0
  fi

  if command -v realpath >/dev/null 2>&1; then
    realpath -m "${base}/${path}"
  else
    printf '%s/%s\n' "$base" "$path"
  fi
}

if [[ $# -ne 2 ]]; then
  usage
  exit 1
fi

PROFILE_NAME="$1"
CODEBASE_ROOT="$(resolve_path "$PWD" "$2")"
PROFILE_DIR="${HARNESS_ROOT}/profiles/${PROFILE_NAME}"

if [[ -e "$PROFILE_DIR" ]]; then
  printf 'profile already exists: %s\n' "$PROFILE_DIR" >&2
  exit 1
fi

mkdir -p "$PROFILE_DIR/prompts" "$PROFILE_DIR/scripts"

cat >"$PROFILE_DIR/profile.env" <<EOF
CODEBASE_ROOT="$CODEBASE_ROOT"
CONTEXT_FILE="\$PROFILE_ROOT/context.md"
TESTING_DOC_FILE="\$PROFILE_ROOT/testing.md"
LOOP_COHERENCY_RULES_FILE="\$PROFILE_ROOT/loop_coherency_rules.md"
AGENT_BUILD_COMMAND="\"\$PROFILE_ROOT/scripts/build.sh\""
AGENTIC_REMOTE_TEST_WRAPPER="\$PROFILE_ROOT/scripts/run_external_validation.sh"
WRITER_GUIDANCE_FILE="\$PROFILE_ROOT/prompts/writer.md"
REVIEWER_GUIDANCE_FILE="\$PROFILE_ROOT/prompts/reviewer.md"
COORDINATOR_GUIDANCE_FILE="\$PROFILE_ROOT/prompts/coordinator.md"
REVIEW_BASE_COMMIT=HEAD
MAX_ITERATIONS=0
AGENTIC_STREAM_OUTPUT=1
EOF

cat >"$PROFILE_DIR/context.md" <<EOF
# Project Context

This profile drives automation against:

\`\`\`text
$CODEBASE_ROOT
\`\`\`

## Problem
- Describe the engineering goal for this codebase.
- Describe the failure, feature, or maintenance task the loop should work on.

## Current design
- Summarize the current architecture.
- Summarize important state transitions and invariants.
- Call out files or directories that must not be touched.

## Key files
- List the implementation files the writer usually edits.
- List the tests or validation artifacts the reviewer and coordinator should understand.

## Build
- Update \`scripts/build.sh\` with the authoritative local validation command for this codebase.

## Validation
- Update \`scripts/run_external_validation.sh\` with the authoritative project-specific validation flow.

## Submission constraints
- List any generated files, scratch directories, or local-only artifacts that must never be committed.
EOF

cat >"$PROFILE_DIR/testing.md" <<'EOF'
# Testing Guide

## Validation entrypoint
- `scripts/run_external_validation.sh --out-dir <dir> --test-result-file <path>`

## Success contract
- Define the exact success condition.
- Define the expected exit code.
- Define the required machine-readable fields in `test_result.txt`.

## Failure interpretation
- Define environment failures vs product failures.
- Define which artifacts must be preserved when validation fails.

## Notes for the coordinator
- If validation should be rerun without code changes, say so explicitly.
- If validation depends on remote infrastructure, document retries and safety constraints here.
EOF

cat >"$PROFILE_DIR/loop_coherency_rules.md" <<'EOF'
# Loop Coherency Rules

- `.agentic_env` is the authoritative control file for this profile.
- Valid actions are exactly `continue`, `commit`, `test`, and `stop`.
- `AGENTIC_CODE_READY=1` is only valid with `AGENTIC_ACTION=stop`.
- `continue` requires a non-empty `task.md`.
- `commit`, `test`, and `stop` require an empty `task.md`.
- The coordinator must not ask the user questions from inside the loop.
- Open questions may be recorded, but they must not block choosing one concrete next action.
- If saved state is contradictory, rewrite `task.md` completely and make `.agentic_env` coherent.
EOF

cat >"$PROFILE_DIR/prompts/writer.md" <<'EOF'
# Writer Guidance

- Keep edits scoped to the task file.
- Prefer simple, direct changes over broad refactors.
- Run only the authoritative build command unless the task explicitly requires more.
EOF

cat >"$PROFILE_DIR/prompts/reviewer.md" <<'EOF'
# Reviewer Guidance

- Focus on correctness, regressions, and missing validation.
- Prefer concrete findings with file references over generic commentary.
- Treat the build log and project-specific validation contract as first-class inputs.
EOF

cat >"$PROFILE_DIR/prompts/coordinator.md" <<'EOF'
# Coordinator Guidance

- Keep the loop moving with one valid control action.
- Write direct, implementation-ready instructions when action is `continue`.
- Prefer `stop` only when code and validation state are actually complete.
EOF

cat >"$PROFILE_DIR/scripts/build.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

cd "$CODEBASE_ROOT"

printf 'Customize %s/scripts/build.sh for %s\n' "$PROFILE_ROOT" "$CODEBASE_ROOT" >&2
exit 1
EOF

cat >"$PROFILE_DIR/scripts/run_external_validation.sh" <<'EOF'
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
      printf 'Unknown argument: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$OUT_DIR" || -z "$TEST_RESULT_FILE" ]]; then
  printf 'Both --out-dir and --test-result-file are required\n' >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
mkdir -p "$(dirname "$TEST_RESULT_FILE")"
cd "$CODEBASE_ROOT"

printf 'Customize %s/scripts/run_external_validation.sh for %s\n' "$PROFILE_ROOT" "$CODEBASE_ROOT" | tee "$OUT_DIR/validation.log" >&2

cat >"$TEST_RESULT_FILE" <<EOF2
# External Test Result
result=fail
out_dir=$OUT_DIR
validation_summary=customize $PROFILE_ROOT/scripts/run_external_validation.sh
scripted_validation_result=unknown
EOF2

exit 1
EOF

chmod +x "$PROFILE_DIR/scripts/build.sh" "$PROFILE_DIR/scripts/run_external_validation.sh"

printf 'Created profile %s targeting %s\n' "$PROFILE_DIR" "$CODEBASE_ROOT"
