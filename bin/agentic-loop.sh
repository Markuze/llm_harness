#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

AGENTIC_PROFILE="${AGENTIC_PROFILE:-example}"
PROFILE_ENV_FILE="${PROFILE_ENV_FILE:-}"
PROFILE_ROOT="${PROFILE_ROOT:-}"
PROFILE_NAME="${PROFILE_NAME:-}"
CODEBASE_ROOT="${CODEBASE_ROOT:-}"
STATE_ROOT="${STATE_ROOT:-}"

AGENTIC_ENV_FILE="${AGENTIC_ENV_FILE:-}"
DEFAULT_TASK_FILE="${DEFAULT_TASK_FILE:-}"
REVIEW_FILE="${REVIEW_FILE:-}"
TEST_RESULT_FILE="${TEST_RESULT_FILE:-}"
TESTING_DOC_FILE="${TESTING_DOC_FILE:-}"
CONTEXT_FILE="${CONTEXT_FILE:-}"
LOOP_COHERENCY_RULES_FILE="${LOOP_COHERENCY_RULES_FILE:-}"
REVIEW_BASE_COMMIT="${REVIEW_BASE_COMMIT:-HEAD~20}"

WORKER_PROMPT_FILE="${WORKER_PROMPT_FILE:-}"
REVIEWER_PROMPT_FILE="${REVIEWER_PROMPT_FILE:-}"
ORCHESTRATOR_PROMPT_FILE="${ORCHESTRATOR_PROMPT_FILE:-}"
WORKER_OUTPUT_FILE="${WORKER_OUTPUT_FILE:-}"
ORCHESTRATOR_OUTPUT_FILE="${ORCHESTRATOR_OUTPUT_FILE:-}"
BUILD_LOG_FILE="${BUILD_LOG_FILE:-}"
UPDATE_LOG_FILE="${UPDATE_LOG_FILE:-}"
TEST_LOG_FILE="${TEST_LOG_FILE:-}"
AGENTIC_STATUS_LOG_FILE="${AGENTIC_STATUS_LOG_FILE:-}"

AGENT_SESSION_DIR="${AGENT_SESSION_DIR:-}"
WORKER_AGENT_NAME="${WORKER_AGENT_NAME:-agent-worker}"
REVIEWER_AGENT_NAME="${REVIEWER_AGENT_NAME:-agent-reviewer}"
ORCHESTRATOR_AGENT_NAME="${ORCHESTRATOR_AGENT_NAME:-agent-orchestrator}"
WORKER_SESSION_ID="${WORKER_SESSION_ID:-$WORKER_AGENT_NAME}"
REVIEWER_SESSION_ID="${REVIEWER_SESSION_ID:-$REVIEWER_AGENT_NAME}"
ORCHESTRATOR_SESSION_ID="${ORCHESTRATOR_SESSION_ID:-$ORCHESTRATOR_AGENT_NAME}"
WORKER_SESSION_FILE="${WORKER_SESSION_FILE:-}"
REVIEWER_SESSION_FILE="${REVIEWER_SESSION_FILE:-}"
ORCHESTRATOR_SESSION_FILE="${ORCHESTRATOR_SESSION_FILE:-}"

WRITER_GUIDANCE_FILE="${WRITER_GUIDANCE_FILE:-}"
REVIEWER_GUIDANCE_FILE="${REVIEWER_GUIDANCE_FILE:-}"
COORDINATOR_GUIDANCE_FILE="${COORDINATOR_GUIDANCE_FILE:-}"
WORKER_GUIDANCE_FILE="${WORKER_GUIDANCE_FILE:-}"
ORCHESTRATOR_GUIDANCE_FILE="${ORCHESTRATOR_GUIDANCE_FILE:-}"

WORKER_AGENT_MODEL="${WORKER_AGENT_MODEL:-opus}"
REVIEWER_AGENT_MODEL="${REVIEWER_AGENT_MODEL:-codex-5.3-spark}"
ORCHESTRATOR_AGENT_MODEL="${ORCHESTRATOR_AGENT_MODEL:-gpt-5.4-high}"
WORKER_AGENT_EFFORT="${WORKER_AGENT_EFFORT:-high}"
REVIEWER_AGENT_EFFORT="${REVIEWER_AGENT_EFFORT:-extra-high}"
ORCHESTRATOR_AGENT_EFFORT="${ORCHESTRATOR_AGENT_EFFORT:-extra-high}"
CURSOR_CREATE_CHAT_TIMEOUT_SECONDS="${CURSOR_CREATE_CHAT_TIMEOUT_SECONDS:-30}"

AGENT_BUILD_COMMAND="${AGENT_BUILD_COMMAND:-}"
MAX_ITERATIONS="${MAX_ITERATIONS:-0}"
RETRY_DELAY="${RETRY_DELAY:-5}"
VERBOSE_CONFIG="${VERBOSE_CONFIG:-0}"
AGENTIC_STREAM_OUTPUT="${AGENTIC_STREAM_OUTPUT:-0}"
AGENTIC_STOP_FILE="${AGENTIC_STOP_FILE:-}"
AGENT_HEARTBEAT_SECONDS="${AGENT_HEARTBEAT_SECONDS:-30}"

REMOTE_TEST_TARGET="${REMOTE_TEST_TARGET:-10.251.64.11}"
REMOTE_TEST_SSH_KEY="${REMOTE_TEST_SSH_KEY:-$HOME/.ssh/id_rsa_cloud}"
REMOTE_REBOOT_COMMAND="${REMOTE_REBOOT_COMMAND:-~/update_reboot.sh}"
REMOTE_MOUNT_COMMAND="${REMOTE_MOUNT_COMMAND:-~/mount.sh}"
REMOTE_READY_COMMAND="${REMOTE_READY_COMMAND:-hostname}"
REMOTE_LINUX_DIR="${REMOTE_LINUX_DIR:-~/linux}"
REMOTE_VALIDATION_COMMAND="${REMOTE_VALIDATION_COMMAND:-sudo -n ~/linux/tools/testing/selftests/filesystems/ceph/run_validation.sh --mount-point /mnt/mycephfs}"
REMOTE_REBOOT_WAIT_SECONDS="${REMOTE_REBOOT_WAIT_SECONDS:-120}"
REMOTE_POLL_INTERVAL_SECONDS="${REMOTE_POLL_INTERVAL_SECONDS:-5}"
REMOTE_READY_TIMEOUT_SECONDS="${REMOTE_READY_TIMEOUT_SECONDS:-900}"
REMOTE_TEST_ARTIFACTS_ROOT="${REMOTE_TEST_ARTIFACTS_ROOT:-}"
AGENTIC_REMOTE_TEST_WRAPPER="${AGENTIC_REMOTE_TEST_WRAPPER:-}"

AGENTIC_RESUME_TEST_PROMPT="${AGENTIC_RESUME_TEST_PROMPT:-introduce yourself, what is your task}"
AGENTIC_RESUME_TEST_LOG="${AGENTIC_RESUME_TEST_LOG:-}"

RUN_MODE="loop"
RESET_SESSIONS=0

AGENTIC_CODE_READY="0"
AGENTIC_ACTION="continue"
AGENTIC_TASK_FILE="$DEFAULT_TASK_FILE"
AGENTIC_COMMIT_MESSAGE="agentic auto commit"
CURRENT_ITERATION="-"
CURRENT_STAGE="startup"
CURRENT_DETAIL_HINT="$AGENTIC_ENV_FILE"
AGENTIC_CONTROL_STATE_ERROR=""
AGENTIC_CONTROL_STATE_WARNING=""
AGENTIC_ENV_NEEDS_REWRITE=0
STOP_REQUESTED=0
STOP_REQUEST_REASON=""

run_update() {
  :
}

log() {
  local left=""
  local line=""
  local pad=1
  printf -v left '[%(%F %T)T] [i=%s s=%s] %s' -1 "$CURRENT_ITERATION" "$CURRENT_STAGE" "$*"
  if (( ${#left} < 50 )); then
    pad=$((50 - ${#left}))
  fi
  printf -v line '%s%*s%s
' "$left" "$pad" '' "detail=${CURRENT_DETAIL_HINT}"
  printf '%s' "$line" >&2
  mkdir -p "$(dirname "$AGENTIC_STATUS_LOG_FILE")"
  printf '%s' "$line" >>"$AGENTIC_STATUS_LOG_FILE"
}

set_loop_context() {
  CURRENT_ITERATION="${1:-$CURRENT_ITERATION}"
  CURRENT_STAGE="${2:-$CURRENT_STAGE}"
  if [[ $# -ge 3 && -n "${3:-}" ]]; then
    CURRENT_DETAIL_HINT="$3"
  fi
}

request_stop() {
  STOP_REQUESTED=1
  STOP_REQUEST_REASON="${1:-manual}"
}

stop_requested() {
  [[ "$STOP_REQUESTED" == "1" ]] || [[ -f "$AGENTIC_STOP_FILE" ]]
}

honor_stop_request() {
  local checkpoint="$1"

  if ! stop_requested; then
    return 1
  fi
  if [[ -f "$AGENTIC_STOP_FILE" ]]; then
    rm -f "$AGENTIC_STOP_FILE"
    if [[ -z "$STOP_REQUEST_REASON" ]]; then
      STOP_REQUEST_REASON="stop file ${AGENTIC_STOP_FILE}"
    fi
  fi

  set_loop_context "$CURRENT_ITERATION" stop "$AGENTIC_ENV_FILE"
  log "Stop requested (${STOP_REQUEST_REASON:-manual}); exiting at ${checkpoint}. Next non-reset run will coherency-recover."
  return 0
}

trap 'request_stop "SIGINT"' INT
trap 'request_stop "SIGTERM"' TERM

init_status_log() {
  mkdir -p "$(dirname "$AGENTIC_STATUS_LOG_FILE")"
  printf '=== agentic run start utc=%s pid=%s mode=%s reset=%s ===
'     "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$$" "$RUN_MODE" "$RESET_SESSIONS" >>"$AGENTIC_STATUS_LOG_FILE"
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

resolve_path() {
  local base="$1"
  local path="$2"

  if [[ -z "$path" ]]; then
    return 1
  fi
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

load_profile() {
  local prompts_dir=""
  local profile_input="$AGENTIC_PROFILE"
  local candidate=""

  if [[ -n "$PROFILE_ENV_FILE" ]]; then
    PROFILE_ENV_FILE="$(resolve_path "$PWD" "$PROFILE_ENV_FILE")"
    PROFILE_ROOT="$(dirname "$PROFILE_ENV_FILE")"
  else
    if [[ -z "$profile_input" ]]; then
      profile_input="example"
    fi
    if [[ -d "$profile_input" ]]; then
      PROFILE_ROOT="$(resolve_path "$PWD" "$profile_input")"
    elif [[ -d "${HARNESS_ROOT}/profiles/${profile_input}" ]]; then
      PROFILE_ROOT="$(resolve_path "$HARNESS_ROOT" "profiles/${profile_input}")"
    else
      die "profile '${profile_input}' not found; use --profile <name|path> or --profile-env <path>"
    fi
    PROFILE_ENV_FILE="${PROFILE_ROOT}/profile.env"
  fi

  PROFILE_NAME="$(basename "$PROFILE_ROOT")"
  [[ -f "$PROFILE_ENV_FILE" ]] || die "profile env not found: ${PROFILE_ENV_FILE}"

  export HARNESS_ROOT PROFILE_ROOT PROFILE_NAME
  # shellcheck disable=SC1090
  source "$PROFILE_ENV_FILE"

  [[ -n "${CODEBASE_ROOT:-}" ]] || die "CODEBASE_ROOT must be set in ${PROFILE_ENV_FILE}"
  CODEBASE_ROOT="$(resolve_path "$PROFILE_ROOT" "$CODEBASE_ROOT")"
  [[ -d "$CODEBASE_ROOT" ]] || die "CODEBASE_ROOT does not exist: ${CODEBASE_ROOT}"
  if ! git -C "$CODEBASE_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    die "CODEBASE_ROOT is not a git worktree: ${CODEBASE_ROOT}"
  fi

  STATE_ROOT="$(resolve_path "$PROFILE_ROOT" "${STATE_ROOT:-state}")"
  prompts_dir="$(resolve_path "$PROFILE_ROOT" "prompts")"

  AGENTIC_ENV_FILE="$(resolve_path "$PROFILE_ROOT" "${AGENTIC_ENV_FILE:-${STATE_ROOT}/.agentic_env}")"
  DEFAULT_TASK_FILE="$(resolve_path "$PROFILE_ROOT" "${DEFAULT_TASK_FILE:-${STATE_ROOT}/task.md}")"
  REVIEW_FILE="$(resolve_path "$PROFILE_ROOT" "${REVIEW_FILE:-${STATE_ROOT}/review.md}")"
  TEST_RESULT_FILE="$(resolve_path "$PROFILE_ROOT" "${TEST_RESULT_FILE:-${STATE_ROOT}/test_result.txt}")"
  WORKER_PROMPT_FILE="$(resolve_path "$PROFILE_ROOT" "${WORKER_PROMPT_FILE:-${STATE_ROOT}/worker.prompt.txt}")"
  REVIEWER_PROMPT_FILE="$(resolve_path "$PROFILE_ROOT" "${REVIEWER_PROMPT_FILE:-${STATE_ROOT}/reviewer.prompt.txt}")"
  ORCHESTRATOR_PROMPT_FILE="$(resolve_path "$PROFILE_ROOT" "${ORCHESTRATOR_PROMPT_FILE:-${STATE_ROOT}/coordinator.prompt.txt}")"
  WORKER_OUTPUT_FILE="$(resolve_path "$PROFILE_ROOT" "${WORKER_OUTPUT_FILE:-${STATE_ROOT}/writer.output.txt}")"
  ORCHESTRATOR_OUTPUT_FILE="$(resolve_path "$PROFILE_ROOT" "${ORCHESTRATOR_OUTPUT_FILE:-${STATE_ROOT}/coordinator.output.txt}")"
  BUILD_LOG_FILE="$(resolve_path "$PROFILE_ROOT" "${BUILD_LOG_FILE:-${STATE_ROOT}/build.log}")"
  UPDATE_LOG_FILE="$(resolve_path "$PROFILE_ROOT" "${UPDATE_LOG_FILE:-${STATE_ROOT}/update.log}")"
  TEST_LOG_FILE="$(resolve_path "$PROFILE_ROOT" "${TEST_LOG_FILE:-${STATE_ROOT}/tests.log}")"
  AGENTIC_STATUS_LOG_FILE="$(resolve_path "$PROFILE_ROOT" "${AGENTIC_STATUS_LOG_FILE:-${STATE_ROOT}/agentic_loop.log}")"
  AGENTIC_STOP_FILE="$(resolve_path "$PROFILE_ROOT" "${AGENTIC_STOP_FILE:-${STATE_ROOT}/.agentic_stop}")"
  AGENTIC_RESUME_TEST_LOG="$(resolve_path "$PROFILE_ROOT" "${AGENTIC_RESUME_TEST_LOG:-${STATE_ROOT}/agentic_resume_test.log}")"

  AGENT_SESSION_DIR="$(resolve_path "$PROFILE_ROOT" "${AGENT_SESSION_DIR:-${STATE_ROOT}/sessions}")"
  WORKER_SESSION_FILE="$(resolve_path "$PROFILE_ROOT" "${WORKER_SESSION_FILE:-${AGENT_SESSION_DIR}/worker.session}")"
  REVIEWER_SESSION_FILE="$(resolve_path "$PROFILE_ROOT" "${REVIEWER_SESSION_FILE:-${AGENT_SESSION_DIR}/reviewer.session}")"
  ORCHESTRATOR_SESSION_FILE="$(resolve_path "$PROFILE_ROOT" "${ORCHESTRATOR_SESSION_FILE:-${AGENT_SESSION_DIR}/coordinator.session}")"

  # Seed the live task path before the first control-state load so the
  # initial file bootstrap has a concrete location to create.
  AGENTIC_TASK_FILE="${AGENTIC_TASK_FILE:-$DEFAULT_TASK_FILE}"

  CONTEXT_FILE="$(resolve_path "$PROFILE_ROOT" "${CONTEXT_FILE:-context.md}")"
  TESTING_DOC_FILE="$(resolve_path "$PROFILE_ROOT" "${TESTING_DOC_FILE:-testing.md}")"
  LOOP_COHERENCY_RULES_FILE="$(resolve_path "$PROFILE_ROOT" "${LOOP_COHERENCY_RULES_FILE:-loop_coherency_rules.md}")"
  REMOTE_TEST_ARTIFACTS_ROOT="$(resolve_path "$PROFILE_ROOT" "${REMOTE_TEST_ARTIFACTS_ROOT:-${STATE_ROOT}/test_artifacts}")"
  AGENTIC_REMOTE_TEST_WRAPPER="$(resolve_path "$PROFILE_ROOT" "${AGENTIC_REMOTE_TEST_WRAPPER:-scripts/run_external_validation.sh}")"

  if [[ -z "${AGENT_BUILD_COMMAND:-}" ]]; then
    candidate="$(resolve_path "$PROFILE_ROOT" "scripts/build.sh")"
    AGENT_BUILD_COMMAND="\"${candidate}\""
  fi

  WRITER_GUIDANCE_FILE="$(resolve_path "$PROFILE_ROOT" "${WRITER_GUIDANCE_FILE:-${WORKER_GUIDANCE_FILE:-${prompts_dir}/writer.md}}")"
  REVIEWER_GUIDANCE_FILE="$(resolve_path "$PROFILE_ROOT" "${REVIEWER_GUIDANCE_FILE:-${prompts_dir}/reviewer.md}")"
  COORDINATOR_GUIDANCE_FILE="$(resolve_path "$PROFILE_ROOT" "${COORDINATOR_GUIDANCE_FILE:-${ORCHESTRATOR_GUIDANCE_FILE:-${prompts_dir}/coordinator.md}}")"
  WORKER_GUIDANCE_FILE="$WRITER_GUIDANCE_FILE"
  ORCHESTRATOR_GUIDANCE_FILE="$COORDINATOR_GUIDANCE_FILE"

  mkdir -p "$STATE_ROOT" "$REMOTE_TEST_ARTIFACTS_ROOT"

  export PROFILE_ROOT PROFILE_NAME CODEBASE_ROOT STATE_ROOT HARNESS_ROOT
}

trim_whitespace() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

strip_wrapping_quotes() {
  local value="$1"
  if [[ "$value" == \"*\" && "$value" == *\" ]]; then
    value="${value:1:${#value}-2}"
  elif [[ "$value" == \'*\' ]]; then
    value="${value:1:${#value}-2}"
  fi
  printf '%s' "$value"
}

is_valid_uuid() {
  local value="$1"
  [[ "$value" =~ ^[0-9a-fA-F-]{36}$ ]]
}

lowercase() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

canonicalize_action() {
  case "$(lowercase "$1")" in
    continue|commit|test|stop) printf '%s\n' "$(lowercase "$1")" ;;
    validate) printf 'test\n' ;;
    ready|halt) printf 'stop\n' ;;
    *) return 1 ;;
  esac
}

action_is_terminal() {
  [[ "$1" == "stop" ]]
}

control_state_is_valid() {
  [[ -z "$AGENTIC_CONTROL_STATE_ERROR" ]]
}

recover_coherent_control_state() {
  local reason="$1"
  local saved_stage="$CURRENT_STAGE"
  local saved_detail="$CURRENT_DETAIL_HINT"

  set_loop_context "$CURRENT_ITERATION" coherency "$ORCHESTRATOR_OUTPUT_FILE"
  log "Invalid control state during ${reason}; running Orchestrator coherency recovery."
  if ! run_orchestrator_coherency_pass; then
    set_loop_context "$CURRENT_ITERATION" "$saved_stage" "$saved_detail"
    log "Orchestrator failed during coherency recovery for ${reason}."
    return 1
  fi

  set_loop_context "$CURRENT_ITERATION" load "$AGENTIC_ENV_FILE"
  load_agentic_env
  validate_loaded_control_state
  if ! control_state_is_valid; then
    set_loop_context "$CURRENT_ITERATION" invalid "$AGENTIC_ENV_FILE"
    log "Control state still invalid after coherency recovery for ${reason}: ${AGENTIC_CONTROL_STATE_ERROR}"
    return 1
  fi

  set_loop_context "$CURRENT_ITERATION" "$saved_stage" "$saved_detail"
  return 0
}

ensure_valid_control_state() {
  local reason="$1"
  validate_loaded_control_state
  if control_state_is_valid; then
    return 0
  fi
  recover_coherent_control_state "$reason"
}

normalize_env_values() {
  local raw_action=""
  local canonical_action=""

  AGENTIC_CONTROL_STATE_ERROR=""
  AGENTIC_CONTROL_STATE_WARNING=""
  AGENTIC_ENV_NEEDS_REWRITE=0
  AGENTIC_CODE_READY="${AGENTIC_CODE_READY:-0}"
  if [[ "$AGENTIC_CODE_READY" != "0" && "$AGENTIC_CODE_READY" != "1" ]]; then
    AGENTIC_CONTROL_STATE_ERROR="Unsupported AGENTIC_CODE_READY='${AGENTIC_CODE_READY}'. Expected 0 or 1."
  fi
  raw_action="$(lowercase "${AGENTIC_ACTION:-continue}")"
  if canonical_action="$(canonicalize_action "$raw_action")"; then
    if [[ "$canonical_action" != "$raw_action" ]]; then
      AGENTIC_CONTROL_STATE_WARNING="Normalized AGENTIC_ACTION from '${raw_action}' to '${canonical_action}'."
      AGENTIC_ENV_NEEDS_REWRITE=1
    fi
    AGENTIC_ACTION="$canonical_action"
  else
    AGENTIC_ACTION="$raw_action"
    AGENTIC_CONTROL_STATE_ERROR="Unsupported AGENTIC_ACTION='${AGENTIC_ACTION}'. Expected exactly one of continue|commit|test|stop."
  fi
  AGENTIC_TASK_FILE="${AGENTIC_TASK_FILE:-$DEFAULT_TASK_FILE}"
  AGENTIC_COMMIT_MESSAGE="${AGENTIC_COMMIT_MESSAGE:-agentic auto commit}"
  if [[ -z "$AGENTIC_TASK_FILE" ]]; then
    AGENTIC_TASK_FILE="$DEFAULT_TASK_FILE"
  fi
  if [[ "$AGENTIC_CODE_READY" == "1" ]] && ! action_is_terminal "$AGENTIC_ACTION"; then
    if [[ -n "$AGENTIC_CONTROL_STATE_ERROR" ]]; then
      AGENTIC_CONTROL_STATE_ERROR+=" "
    fi
    AGENTIC_CONTROL_STATE_ERROR+="AGENTIC_CODE_READY=1 is only valid when AGENTIC_ACTION=stop."
  fi
}

write_agentic_env() {
  local code_ready="${1:-$AGENTIC_CODE_READY}"
  local action="${2:-$AGENTIC_ACTION}"
  local task_file="${3:-$AGENTIC_TASK_FILE}"
  local commit_message="${4:-$AGENTIC_COMMIT_MESSAGE}"

  mkdir -p "$(dirname "$AGENTIC_ENV_FILE")"
  cat >"$AGENTIC_ENV_FILE" <<EOF
AGENTIC_CODE_READY=${code_ready}
AGENTIC_ACTION=${action}
AGENTIC_TASK_FILE=${task_file}
AGENTIC_COMMIT_MESSAGE=${commit_message}
EOF
}

ensure_default_env_file() {
  if [[ ! -f "$AGENTIC_ENV_FILE" ]]; then
    write_agentic_env 0 continue "$DEFAULT_TASK_FILE" "agentic auto commit"
    log "Created control env file: ${AGENTIC_ENV_FILE}"
  fi
}

load_agentic_env() {
  local line=""
  local key=""
  local value=""

  ensure_default_env_file
  AGENTIC_CODE_READY="0"
  AGENTIC_ACTION="continue"
  AGENTIC_TASK_FILE="$DEFAULT_TASK_FILE"
  AGENTIC_COMMIT_MESSAGE="agentic auto commit"

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ -z "$(trim_whitespace "$line")" ]]; then
      continue
    fi
    if [[ "$line" =~ ^[[:space:]]*# ]]; then
      continue
    fi
    if [[ "$line" != *=* ]]; then
      log "Ignoring malformed control line: ${line}"
      continue
    fi

    key="${line%%=*}"
    value="${line#*=}"
    key="$(trim_whitespace "$key")"
    value="$(strip_wrapping_quotes "$(trim_whitespace "$value")")"

    case "$key" in
      AGENTIC_CODE_READY) AGENTIC_CODE_READY="$value" ;;
      AGENTIC_ACTION) AGENTIC_ACTION="$value" ;;
      AGENTIC_TASK_FILE) AGENTIC_TASK_FILE="$value" ;;
      AGENTIC_COMMIT_MESSAGE) AGENTIC_COMMIT_MESSAGE="$value" ;;
      *) log "Ignoring unknown control key: ${key}" ;;
    esac
  done <"$AGENTIC_ENV_FILE"

  normalize_env_values
  if [[ -n "$AGENTIC_CONTROL_STATE_WARNING" ]]; then
    log "$AGENTIC_CONTROL_STATE_WARNING"
  fi
  if [[ "$AGENTIC_ENV_NEEDS_REWRITE" == "1" && -z "$AGENTIC_CONTROL_STATE_ERROR" ]]; then
    write_agentic_env "$AGENTIC_CODE_READY" "$AGENTIC_ACTION" "$AGENTIC_TASK_FILE" "$AGENTIC_COMMIT_MESSAGE"
  fi
}

show_usage() {
  cat <<'EOF'
Usage:
  ./bin/agentic-loop.sh --profile NAME        Run the live orchestration loop
  ./bin/agentic-loop.sh --profile PATH        Run using an explicit profile directory
  ./bin/agentic-loop.sh --profile-env PATH    Run using a specific profile.env file
  ./bin/agentic-loop.sh --reset               Reset saved sessions, then run the loop
  ./bin/agentic-loop.sh --test                Run the isolated bootstrap/resume smoke test
  ./bin/agentic-loop.sh -v                    Dump config and env values, then run
  ./bin/agentic-loop.sh -h, --help            Show help

Notes:
  - Profiles live under ./profiles/<name>/ by default.
  - Each profile provides CODEBASE_ROOT, scripts, prompts, and docs.
  - Session resume is the silent default.
  - --reset clears saved agent sessions and resets the profile state directory.
  - Without --reset, the Coordinator first runs a coherency pass over the saved state.
  - MAX_ITERATIONS unset or 0 means unlimited.
EOF
}

dump_config() {
  ensure_default_env_file
  load_agentic_env
  cat <<EOF
HARNESS_ROOT=$HARNESS_ROOT
PROFILE_NAME=$PROFILE_NAME
PROFILE_ROOT=$PROFILE_ROOT
PROFILE_ENV_FILE=$PROFILE_ENV_FILE
CODEBASE_ROOT=$CODEBASE_ROOT
STATE_ROOT=$STATE_ROOT
AGENTIC_ENV_FILE=$AGENTIC_ENV_FILE
DEFAULT_TASK_FILE=$DEFAULT_TASK_FILE
REVIEW_FILE=$REVIEW_FILE
TEST_RESULT_FILE=$TEST_RESULT_FILE
TESTING_DOC_FILE=$TESTING_DOC_FILE
CONTEXT_FILE=$CONTEXT_FILE
LOOP_COHERENCY_RULES_FILE=$LOOP_COHERENCY_RULES_FILE
REVIEW_BASE_COMMIT=$REVIEW_BASE_COMMIT
WORKER_PROMPT_FILE=$WORKER_PROMPT_FILE
REVIEWER_PROMPT_FILE=$REVIEWER_PROMPT_FILE
ORCHESTRATOR_PROMPT_FILE=$ORCHESTRATOR_PROMPT_FILE
WORKER_OUTPUT_FILE=$WORKER_OUTPUT_FILE
ORCHESTRATOR_OUTPUT_FILE=$ORCHESTRATOR_OUTPUT_FILE
BUILD_LOG_FILE=$BUILD_LOG_FILE
UPDATE_LOG_FILE=$UPDATE_LOG_FILE
TEST_LOG_FILE=$TEST_LOG_FILE
AGENT_SESSION_DIR=$AGENT_SESSION_DIR
WORKER_SESSION_ID=$WORKER_SESSION_ID
REVIEWER_SESSION_ID=$REVIEWER_SESSION_ID
ORCHESTRATOR_SESSION_ID=$ORCHESTRATOR_SESSION_ID
WORKER_SESSION_FILE=$WORKER_SESSION_FILE
REVIEWER_SESSION_FILE=$REVIEWER_SESSION_FILE
ORCHESTRATOR_SESSION_FILE=$ORCHESTRATOR_SESSION_FILE
WORKER_AGENT_NAME=$WORKER_AGENT_NAME
REVIEWER_AGENT_NAME=$REVIEWER_AGENT_NAME
ORCHESTRATOR_AGENT_NAME=$ORCHESTRATOR_AGENT_NAME
WORKER_AGENT_MODEL=$WORKER_AGENT_MODEL
REVIEWER_AGENT_MODEL=$REVIEWER_AGENT_MODEL
ORCHESTRATOR_AGENT_MODEL=$ORCHESTRATOR_AGENT_MODEL
WORKER_AGENT_EFFORT=$WORKER_AGENT_EFFORT
REVIEWER_AGENT_EFFORT=$REVIEWER_AGENT_EFFORT
ORCHESTRATOR_AGENT_EFFORT=$ORCHESTRATOR_AGENT_EFFORT
CURSOR_CREATE_CHAT_TIMEOUT_SECONDS=$CURSOR_CREATE_CHAT_TIMEOUT_SECONDS
AGENT_BUILD_COMMAND=$AGENT_BUILD_COMMAND
WRITER_GUIDANCE_FILE=$WRITER_GUIDANCE_FILE
REVIEWER_GUIDANCE_FILE=$REVIEWER_GUIDANCE_FILE
COORDINATOR_GUIDANCE_FILE=$COORDINATOR_GUIDANCE_FILE
MAX_ITERATIONS=$MAX_ITERATIONS
RETRY_DELAY=$RETRY_DELAY
VERBOSE_CONFIG=$VERBOSE_CONFIG
AGENTIC_STREAM_OUTPUT=$AGENTIC_STREAM_OUTPUT
AGENT_HEARTBEAT_SECONDS=$AGENT_HEARTBEAT_SECONDS
AGENTIC_STOP_FILE=$AGENTIC_STOP_FILE
AGENTIC_STATUS_LOG_FILE=$AGENTIC_STATUS_LOG_FILE
REMOTE_TEST_TARGET=$REMOTE_TEST_TARGET
REMOTE_TEST_SSH_KEY=$REMOTE_TEST_SSH_KEY
REMOTE_REBOOT_COMMAND=$REMOTE_REBOOT_COMMAND
REMOTE_MOUNT_COMMAND=$REMOTE_MOUNT_COMMAND
REMOTE_READY_COMMAND=$REMOTE_READY_COMMAND
REMOTE_LINUX_DIR=$REMOTE_LINUX_DIR
REMOTE_VALIDATION_COMMAND=$REMOTE_VALIDATION_COMMAND
REMOTE_REBOOT_WAIT_SECONDS=$REMOTE_REBOOT_WAIT_SECONDS
REMOTE_POLL_INTERVAL_SECONDS=$REMOTE_POLL_INTERVAL_SECONDS
REMOTE_READY_TIMEOUT_SECONDS=$REMOTE_READY_TIMEOUT_SECONDS
REMOTE_TEST_ARTIFACTS_ROOT=$REMOTE_TEST_ARTIFACTS_ROOT
AGENTIC_REMOTE_TEST_WRAPPER=$AGENTIC_REMOTE_TEST_WRAPPER
AGENTIC_CODE_READY=$AGENTIC_CODE_READY
AGENTIC_ACTION=$AGENTIC_ACTION
AGENTIC_TASK_FILE=$AGENTIC_TASK_FILE
AGENTIC_COMMIT_MESSAGE=$AGENTIC_COMMIT_MESSAGE
EOF
}

ensure_file_parent() {
  mkdir -p "$(dirname "$1")"
}

ensure_loop_files() {
  ensure_file_parent "$AGENTIC_TASK_FILE"
  ensure_file_parent "$REVIEW_FILE"
  ensure_file_parent "$TEST_RESULT_FILE"
  ensure_file_parent "$WORKER_OUTPUT_FILE"
  ensure_file_parent "$ORCHESTRATOR_OUTPUT_FILE"
  ensure_file_parent "$BUILD_LOG_FILE"
  touch "$AGENTIC_TASK_FILE" "$REVIEW_FILE" "$TEST_RESULT_FILE" "$WORKER_OUTPUT_FILE" "$ORCHESTRATOR_OUTPUT_FILE" "$BUILD_LOG_FILE"
}

file_has_non_whitespace() {
  local path="$1"
  [[ -f "$path" ]] && grep -q '[^[:space:]]' "$path"
}

append_prompt_guidance() {
  local title="$1"
  local path="$2"

  if ! file_has_non_whitespace "$path"; then
    return 0
  fi

  cat <<EOF

${title} (${path}):
$(cat "$path")
EOF
}

append_control_state_error() {
  local message="$1"
  if [[ -n "$AGENTIC_CONTROL_STATE_ERROR" ]]; then
    AGENTIC_CONTROL_STATE_ERROR+=" "
  fi
  AGENTIC_CONTROL_STATE_ERROR+="$message"
}

validate_loaded_control_state() {
  local task_has_content=0
  if file_has_non_whitespace "$AGENTIC_TASK_FILE"; then
    task_has_content=1
  fi

  case "$AGENTIC_ACTION" in
    continue)
      if [[ "$task_has_content" -eq 0 ]]; then
        append_control_state_error "AGENTIC_ACTION=continue requires non-empty ${AGENTIC_TASK_FILE}."
      fi
      ;;
    commit|test|stop)
      if [[ "$task_has_content" -eq 1 ]]; then
        append_control_state_error "AGENTIC_ACTION=${AGENTIC_ACTION} requires empty ${AGENTIC_TASK_FILE}."
      fi
      ;;
  esac
}

remote_test_summary() {
  cat <<EOF
External validation flow:
1. Run ${AGENTIC_REMOTE_TEST_WRAPPER} with --out-dir and --test-result-file.
2. Let the profile wrapper decide whether validation is local, remote, or multi-stage.
3. Review ${TEST_RESULT_FILE} as the machine-readable result contract.
EOF
}

init_agent_sessions() {
  mkdir -p "$AGENT_SESSION_DIR"

  if [[ -f "$WORKER_SESSION_FILE" ]]; then
    WORKER_SESSION_ID="$(cat "$WORKER_SESSION_FILE")"
    if ! is_valid_uuid "$WORKER_SESSION_ID"; then
      log "Invalid worker session id '$WORKER_SESSION_ID'; resetting."
      rm -f "$WORKER_SESSION_FILE"
      WORKER_SESSION_ID="$WORKER_AGENT_NAME"
    fi
  fi

  if [[ -f "$REVIEWER_SESSION_FILE" ]]; then
    REVIEWER_SESSION_ID="$(cat "$REVIEWER_SESSION_FILE")"
    if ! is_valid_uuid "$REVIEWER_SESSION_ID"; then
      log "Invalid reviewer session id '$REVIEWER_SESSION_ID'; resetting."
      rm -f "$REVIEWER_SESSION_FILE"
      REVIEWER_SESSION_ID="$REVIEWER_AGENT_NAME"
    fi
  fi

  if [[ -f "$ORCHESTRATOR_SESSION_FILE" ]]; then
    ORCHESTRATOR_SESSION_ID="$(cat "$ORCHESTRATOR_SESSION_FILE")"
    if ! is_valid_uuid "$ORCHESTRATOR_SESSION_ID"; then
      log "Invalid orchestrator session id '$ORCHESTRATOR_SESSION_ID'; resetting."
      rm -f "$ORCHESTRATOR_SESSION_FILE"
      ORCHESTRATOR_SESSION_ID="$ORCHESTRATOR_AGENT_NAME"
    fi
  fi
}

reset_agent_sessions() {
  rm -f "$WORKER_SESSION_FILE" "$REVIEWER_SESSION_FILE" "$ORCHESTRATOR_SESSION_FILE"
  WORKER_SESSION_ID="$WORKER_AGENT_NAME"
  REVIEWER_SESSION_ID="$REVIEWER_AGENT_NAME"
  ORCHESTRATOR_SESSION_ID="$ORCHESTRATOR_AGENT_NAME"
  write_agentic_env 0 continue "$DEFAULT_TASK_FILE" "agentic auto commit"
  log "Reset agent sessions and control state."
}

agentic_session_file() {
  case "$1" in
    worker) printf '%s\n' "$WORKER_SESSION_FILE" ;;
    reviewer) printf '%s\n' "$REVIEWER_SESSION_FILE" ;;
    orchestrator) printf '%s\n' "$ORCHESTRATOR_SESSION_FILE" ;;
    *) return 1 ;;
  esac
}

agentic_session_exists() {
  local session_file
  session_file="$(agentic_session_file "$1")"
  [[ -s "$session_file" ]]
}

run_agent_output() {
  local label="$1"
  local output_file="$2"
  shift 2

  local child_pid=0
  local heartbeat_pid=0
  local rc=0

  if [[ "$AGENTIC_STREAM_OUTPUT" == "1" ]]; then
    "$@" > >(tee "$output_file") 2>&1 &
  else
    "$@" >"$output_file" 2>&1 &
  fi
  child_pid=$!

  (
    local start_epoch=0
    local now_epoch=0
    local elapsed=0
    local output_bytes=0
    local idle_seconds=-1
    local mtime_epoch=0

    start_epoch="$(date +%s)"
    while kill -0 "$child_pid" 2>/dev/null; do
      sleep "$AGENT_HEARTBEAT_SECONDS"
      if ! kill -0 "$child_pid" 2>/dev/null; then
        break
      fi

      output_bytes=0
      if [[ -f "$output_file" ]]; then
        output_bytes="$(wc -c <"$output_file" | tr -d '[:space:]')"
      fi

      now_epoch="$(date +%s)"
      elapsed=$((now_epoch - start_epoch))
      if mtime_epoch="$(stat -c %Y "$output_file" 2>/dev/null)"; then
        idle_seconds=$((now_epoch - mtime_epoch))
      else
        idle_seconds=-1
      fi

      log "${label} still running after ${elapsed}s (pid=${child_pid}, output_bytes=${output_bytes}, output_idle=${idle_seconds}s)"
    done
  ) &
  heartbeat_pid=$!

  wait "$child_pid" || rc=$?
  kill "$heartbeat_pid" 2>/dev/null || true
  wait "$heartbeat_pid" 2>/dev/null || true
  return "$rc"
}

run_claude_bootstrap_agent() {
  local prompt="$1"
  local output_file="$2"
  local session_file="$3"
  local session_name="$4"
  local model="$5"
  local effort="$6"
  local session_id=""

  if ! command -v claude >/dev/null 2>&1; then
    log "claude command not available."
    return 1
  fi

  if command -v uuidgen >/dev/null 2>&1; then
    session_id="$(uuidgen)"
  elif [[ -r /proc/sys/kernel/random/uuid ]]; then
    session_id="$(cat /proc/sys/kernel/random/uuid)"
  else
    log "Unable to generate a UUID for claude session bootstrap."
    return 1
  fi

  printf '%s\n' "$session_id" >"$session_file"
  log "Worker bootstrap start: session_id=${session_id}"
  if ! run_agent_output "Worker bootstrap" "$output_file" claude -n "$session_name" --session-id "$session_id" --model "$model" --effort "$effort" --dangerously-skip-permissions -p "$prompt"; then
    rm -f "$session_file"
    return 1
  fi
  WORKER_SESSION_ID="$session_id"
}

run_claude_resume_agent() {
  local prompt="$1"
  local output_file="$2"
  local session_id="$3"
  local effort="$4"

  if ! command -v claude >/dev/null 2>&1; then
    log "claude command not available."
    return 1
  fi
  if [[ -z "$session_id" ]] || ! is_valid_uuid "$session_id"; then
    log "Worker resume start: invalid session id '${session_id}'"
    return 1
  fi

  log "Worker resume start: session_id=${session_id}"
  run_agent_output "Worker resume" "$output_file" claude -r "$session_id" --effort "$effort" --dangerously-skip-permissions -p "$prompt"
}

run_cursor_bootstrap_agent() {
  local prompt="$1"
  local output_file="$2"
  local session_file="$3"
  local model="$4"
  local create_output=""
  local create_output_file=""
  local create_timeout="$CURSOR_CREATE_CHAT_TIMEOUT_SECONDS"
  local chat_id=""
  local rc=0

  if ! command -v cursor-agent >/dev/null 2>&1; then
    log "cursor-agent command not available."
    return 1
  fi

  if [[ ! -f .cursor/cli.json ]]; then
    mkdir -p .cursor
    cat >.cursor/cli.json <<'EOF'
{"permissions":{"allow":[],"deny":[]}}
EOF
  fi

  create_output_file="$(mktemp "${TMPDIR:-/tmp}/cursor-create-chat.XXXXXX")"
  if timeout --signal=INT "${create_timeout}" cursor-agent create-chat >"$create_output_file" 2>&1; then
    rc=0
  else
    rc=$?
  fi
  create_output="$(cat "$create_output_file")"
  rm -f "$create_output_file"

  chat_id="$(printf '%s\n' "$create_output" | tr -d '\r' | grep -Eo '[0-9a-fA-F-]{36}' | tail -n 1)"
  if [[ -z "$chat_id" ]]; then
    if [[ "$rc" -ne 0 ]]; then
      log "cursor-agent bootstrap failed: create-chat exited ${rc} and no chat id was parsed"
    else
      log "cursor-agent bootstrap failed: unable to parse chat id from create-chat output"
    fi
    log "$create_output"
    if [[ "$rc" -ne 0 ]]; then
      return "$rc"
    fi
    return 1
  fi

  if [[ "$rc" -ne 0 ]]; then
    log "cursor-agent create-chat exited ${rc} after returning chat id ${chat_id}; proceeding with parsed session id"
    log "$create_output"
  fi

  printf '%s\n' "$chat_id" >"$session_file"
  log "Cursor bootstrap start: session_id=${chat_id}"
  run_agent_output "Cursor bootstrap review/orchestration" "$output_file" cursor-agent --print --trust --yolo --model "$model" --resume "$chat_id" "$prompt"
}

run_cursor_resume_agent() {
  local prompt="$1"
  local output_file="$2"
  local session_file="$3"
  local model="$4"
  local chat_id=""

  if ! command -v cursor-agent >/dev/null 2>&1; then
    log "cursor-agent command not available."
    return 1
  fi

  if [[ -f "$session_file" ]]; then
    chat_id="$(cat "$session_file")"
  fi
  if [[ -z "$chat_id" ]] || ! is_valid_uuid "$chat_id"; then
    log "Cursor resume start: invalid or missing session id '${chat_id}'"
    return 1
  fi

  log "Cursor resume start: session_id=${chat_id}"
  run_agent_output "Cursor resume review/orchestration" "$output_file" cursor-agent --print --trust --yolo --model "$model" --resume "$chat_id" "$prompt"
}

run_agent() {
  local role="$1"
  local prompt_file="$2"
  local output_file="$3"
  local role_key="$4"
  local use_resume="$5"
  local prompt=""
  local session_file=""
  local session_id=""

  prompt="$(cat "$prompt_file")"

  case "$role_key" in
    worker)
      session_file="$WORKER_SESSION_FILE"
      if [[ "$use_resume" == "1" ]]; then
        run_claude_resume_agent "$prompt" "$output_file" "$WORKER_SESSION_ID" "$WORKER_AGENT_EFFORT"
      else
        run_claude_bootstrap_agent "$prompt" "$output_file" "$session_file" "$WORKER_AGENT_NAME" "$WORKER_AGENT_MODEL" "$WORKER_AGENT_EFFORT"
      fi
      ;;
    reviewer)
      session_file="$REVIEWER_SESSION_FILE"
      if [[ "$use_resume" == "1" ]]; then
        run_cursor_resume_agent "$prompt" "$output_file" "$session_file" "$REVIEWER_AGENT_MODEL"
      else
        run_cursor_bootstrap_agent "$prompt" "$output_file" "$session_file" "$REVIEWER_AGENT_MODEL"
      fi
      ;;
    orchestrator)
      session_file="$ORCHESTRATOR_SESSION_FILE"
      if [[ "$use_resume" == "1" ]]; then
        run_cursor_resume_agent "$prompt" "$output_file" "$session_file" "$ORCHESTRATOR_AGENT_MODEL"
      else
        run_cursor_bootstrap_agent "$prompt" "$output_file" "$session_file" "$ORCHESTRATOR_AGENT_MODEL"
      fi
      ;;
    *)
      log "Unknown role key for run_agent: ${role_key}"
      return 1
      ;;
  esac
}

worker_bootstrap_prompt() {
  cat <<EOF
You are the Writer (Worker) agent.
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
The target codebase root is ${CODEBASE_ROOT}.
The authoritative local build command for this repo is:
${AGENT_BUILD_COMMAND}
If you decide to build manually inside the agent harness, use exactly that command.
$(append_prompt_guidance "Additional writer guidance" "$WORKER_GUIDANCE_FILE")
Your standing work-turn prompt is:
read ${AGENTIC_TASK_FILE} and fix accordingly

Current turn:
read ${AGENTIC_TASK_FILE} and fix accordingly
EOF
}

worker_resume_prompt() {
  printf 'read %s and fix accordingly\n' "$AGENTIC_TASK_FILE"
}

# TODO: Feed explicit orchestrator rebuttals and project-specific design guidance back into Reviewer-1 on follow-up passes so review severity can converge across iterations.

reviewer_bootstrap_prompt() {
  local build_status="$1"
  local worker_status="$2"
  cat <<EOF
You are Reviewer-1.
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
The target codebase root is ${CODEBASE_ROOT}.
$(append_prompt_guidance "Additional reviewer guidance" "$REVIEWER_GUIDANCE_FILE")
Your standing review prompt is:
review all code changes since ${REVIEW_BASE_COMMIT} and give an accurate assessment of the code quality and readiness
Write only the review text. The harness will capture your response in ${REVIEW_FILE}.
Consult the current codebase state directly, including uncommitted changes, and consider ${BUILD_LOG_FILE}.

Current turn:
review all code changes since ${REVIEW_BASE_COMMIT} and give an accurate assessment of the code quality and readiness
Write only the review text. The harness will capture your response in ${REVIEW_FILE}.
Worker status: ${worker_status}
Local build status: ${build_status}
Local build log: ${BUILD_LOG_FILE}
EOF
}

reviewer_resume_prompt() {
  local build_status="$1"
  local worker_status="$2"
  cat <<EOF
review all code changes since ${REVIEW_BASE_COMMIT} and give an accurate assessment of the code quality and readiness
Write only the review text. The harness will capture your response in ${REVIEW_FILE}.
Worker status: ${worker_status}
Local build status: ${build_status}
Local build log: ${BUILD_LOG_FILE}
EOF
}

orchestrator_bootstrap_prefix() {
  cat <<EOF
You are the Coordinator (Orchestrator).
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
Read ${LOOP_COHERENCY_RULES_FILE} and follow it strictly.
Consult ${TESTING_DOC_FILE} when the testing results need interpretation.
The target codebase root is ${CODEBASE_ROOT}.
$(append_prompt_guidance "Additional coordinator guidance" "$ORCHESTRATOR_GUIDANCE_FILE")
$(remote_test_summary)

When you update ${AGENTIC_ENV_FILE}, write only these keys:
AGENTIC_CODE_READY=0|1
AGENTIC_ACTION=continue|test|commit|stop
AGENTIC_TASK_FILE=${AGENTIC_TASK_FILE}
AGENTIC_COMMIT_MESSAGE=<text>
The literal AGENTIC_ACTION value must be exactly one of continue, test, commit, stop.
Never write synonyms or alternatives such as validate, ready, halt, done, rerun, or ask.
Keep the code clean, tight, and in scope. Do not preserve loose ends, vestigial branches, speculative future-improvement scaffolding, or stale comments that are outside the current task.
If you identify a legitimate question, record it briefly under an Open questions heading in your response, then still choose one valid action and keep the loop moving.
Do not ask the user questions, do not present options, and do not say you are waiting for guidance. Resolve the state decisively.
Be strict about vestigial code from obsolete manual-reset designs. The current tree should keep only code and comments needed by the latest v2 teardown/state-machine design. If you find dead reconnect-generation bookkeeping, stale comments, or other legacy artifacts that are not required by the latest design, prefer cleanup before advancing.
EOF
}

orchestrator_coherency_prompt_body() {
  cat <<EOF
We are returning to this task with saved loop state and prior run artifacts. Before the main loop resumes, reconcile the on-disk state into one coherent control state.
Read ${LOOP_COHERENCY_RULES_FILE} and follow it strictly.
Review the relevant files if they exist: ${REVIEW_FILE}, ${TEST_RESULT_FILE}, ${BUILD_LOG_FILE}, ${TEST_LOG_FILE}, ${AGENTIC_ENV_FILE}, and ${AGENTIC_TASK_FILE}.
Consult the current codebase directly, including uncommitted changes.
Make ${AGENTIC_ENV_FILE} and ${AGENTIC_TASK_FILE} coherent so the next loop step is unambiguous and the Worker knows exactly what to do next.
If more code changes are needed, set AGENTIC_ACTION=continue, set AGENTIC_CODE_READY=0, and write concrete worker instructions to ${AGENTIC_TASK_FILE}.
If the branch should be committed and pushed before remote testing, set AGENTIC_ACTION=commit, set AGENTIC_CODE_READY=0, provide AGENTIC_COMMIT_MESSAGE, and leave ${AGENTIC_TASK_FILE} empty.
If the branch is already committed and pushed and should go straight to remote testing, set AGENTIC_ACTION=test, set AGENTIC_CODE_READY=0, and leave ${AGENTIC_TASK_FILE} empty.
If the work is complete, set AGENTIC_ACTION=stop, set AGENTIC_CODE_READY=1, and leave ${AGENTIC_TASK_FILE} empty.
If you identify a legitimate question, record it briefly under an Open questions heading in your response, then still choose one valid action and keep the loop coherent.
Do not ask the user questions. Do not present multiple options. Resolve to one coherent state.
Current phase: coherency_recovery
Review file: ${REVIEW_FILE}
Test result file: ${TEST_RESULT_FILE}
Build log: ${BUILD_LOG_FILE}
Test log: ${TEST_LOG_FILE}
Task file: ${AGENTIC_TASK_FILE}
Control file: ${AGENTIC_ENV_FILE}
EOF
}

orchestrator_review_prompt_body() {
  local build_status="$1"
  local worker_status="$2"
  cat <<EOF
read ${REVIEW_FILE} and write detailed instructions to ${AGENTIC_TASK_FILE} consult the code if needed. if the code is ready for testing update the ${AGENTIC_ENV_FILE} file accordingly and leave no task instructions.
If no more fixes are needed after review and the branch should be committed and pushed before remote testing, set AGENTIC_ACTION=commit and provide AGENTIC_COMMIT_MESSAGE.
If the branch is already committed and pushed and is ready for remote testing, set AGENTIC_ACTION=test.
If more fixes are needed, set AGENTIC_ACTION=continue and write detailed instructions to ${AGENTIC_TASK_FILE}.
If the work is done and no further action is required, set AGENTIC_CODE_READY=1 and AGENTIC_ACTION=stop.
Use exactly one AGENTIC_ACTION value from continue, test, commit, stop.
If you identify a legitimate question, record it briefly under an Open questions heading in your response, then still choose one valid action.
Do not ask the user questions or present options.
Current phase: post_review
Worker status: ${worker_status}
Local build status: ${build_status}
Review file: ${REVIEW_FILE}
Task file: ${AGENTIC_TASK_FILE}
EOF
}

orchestrator_test_prompt_body() {
  local test_status="$1"
  cat <<EOF
read ${TEST_RESULT_FILE} and write detailed instructions to ${AGENTIC_TASK_FILE} consult the code if needed. if the test results are good according to the testing scripts and docs update the ${AGENTIC_ENV_FILE} accordingly.
If more fixes are needed, set AGENTIC_ACTION=continue and write detailed instructions to ${AGENTIC_TASK_FILE}.
If the test should be rerun without new code changes, set AGENTIC_ACTION=test and leave no task instructions.
If the test results are good, set AGENTIC_CODE_READY=1 and AGENTIC_ACTION=stop and leave no task instructions.
Use exactly one AGENTIC_ACTION value from continue, test, commit, stop.
If you identify a legitimate question, record it briefly under an Open questions heading in your response, then still choose one valid action.
Do not ask the user questions or present options.
Current phase: post_test
Recorded test status: ${test_status}
Testing docs: ${TESTING_DOC_FILE}
Test result file: ${TEST_RESULT_FILE}
Task file: ${AGENTIC_TASK_FILE}
EOF
}

build_orchestrator_review_prompt() {
  local use_resume="$1"
  local build_status="$2"
  local worker_status="$3"
  if [[ "$use_resume" == "1" ]]; then
    orchestrator_review_prompt_body "$build_status" "$worker_status"
  else
    {
      orchestrator_bootstrap_prefix
      echo
      orchestrator_review_prompt_body "$build_status" "$worker_status"
    }
  fi
}

build_orchestrator_coherency_prompt() {
  local use_resume="$1"
  if [[ "$use_resume" == "1" ]]; then
    orchestrator_coherency_prompt_body
  else
    {
      orchestrator_bootstrap_prefix
      echo
      orchestrator_coherency_prompt_body
    }
  fi
}

build_orchestrator_test_prompt() {
  local use_resume="$1"
  local test_status="$2"
  if [[ "$use_resume" == "1" ]]; then
    orchestrator_test_prompt_body "$test_status"
  else
    {
      orchestrator_bootstrap_prefix
      echo
      orchestrator_test_prompt_body "$test_status"
    }
  fi
}

run_worker() {
  local iteration="$1"
  local use_resume=0

  if agentic_session_exists worker; then
    use_resume=1
    WORKER_SESSION_ID="$(cat "$WORKER_SESSION_FILE")"
  fi

  if [[ "$use_resume" == "1" ]]; then
    worker_resume_prompt >"$WORKER_PROMPT_FILE"
    log "Starting Worker with resume (session_id=${WORKER_SESSION_ID})"
  else
    worker_bootstrap_prompt >"$WORKER_PROMPT_FILE"
    log "Starting Worker with bootstrap (session_id=${WORKER_AGENT_NAME})"
  fi

  : >"$WORKER_OUTPUT_FILE"
  if ! run_agent "Worker" "$WORKER_PROMPT_FILE" "$WORKER_OUTPUT_FILE" worker "$use_resume"; then
    return 1
  fi

  if [[ "$use_resume" == "0" && -f "$WORKER_SESSION_FILE" ]]; then
    WORKER_SESSION_ID="$(cat "$WORKER_SESSION_FILE")"
  fi
}

run_reviewer() {
  local build_status="$1"
  local worker_status="$2"
  local use_resume=0

  if agentic_session_exists reviewer; then
    use_resume=1
    REVIEWER_SESSION_ID="$(cat "$REVIEWER_SESSION_FILE")"
  fi

  if [[ "$use_resume" == "1" ]]; then
    reviewer_resume_prompt "$build_status" "$worker_status" >"$REVIEWER_PROMPT_FILE"
    log "Starting Reviewer-1 with resume (session_id=${REVIEWER_SESSION_ID})"
  else
    reviewer_bootstrap_prompt "$build_status" "$worker_status" >"$REVIEWER_PROMPT_FILE"
    log "Starting Reviewer-1 with bootstrap"
  fi

  : >"$REVIEW_FILE"
  if ! run_agent "Reviewer-1" "$REVIEWER_PROMPT_FILE" "$REVIEW_FILE" reviewer "$use_resume"; then
    return 1
  fi
}

run_orchestrator_review() {
  local build_status="$1"
  local worker_status="$2"
  local use_resume=0

  if agentic_session_exists orchestrator; then
    use_resume=1
    ORCHESTRATOR_SESSION_ID="$(cat "$ORCHESTRATOR_SESSION_FILE")"
  fi

  build_orchestrator_review_prompt "$use_resume" "$build_status" "$worker_status" >"$ORCHESTRATOR_PROMPT_FILE"
  : >"$ORCHESTRATOR_OUTPUT_FILE"
  if [[ "$use_resume" == "1" ]]; then
    log "Starting Orchestrator with resume (session_id=${ORCHESTRATOR_SESSION_ID})"
  else
    log "Starting Orchestrator with bootstrap"
  fi

  run_agent "Orchestrator" "$ORCHESTRATOR_PROMPT_FILE" "$ORCHESTRATOR_OUTPUT_FILE" orchestrator "$use_resume"
}

run_orchestrator_post_test() {
  local test_status="$1"
  local use_resume=0

  if agentic_session_exists orchestrator; then
    use_resume=1
    ORCHESTRATOR_SESSION_ID="$(cat "$ORCHESTRATOR_SESSION_FILE")"
  fi

  build_orchestrator_test_prompt "$use_resume" "$test_status" >"$ORCHESTRATOR_PROMPT_FILE"
  : >"$ORCHESTRATOR_OUTPUT_FILE"
  if [[ "$use_resume" == "1" ]]; then
    log "Starting Orchestrator post-test with resume (session_id=${ORCHESTRATOR_SESSION_ID})"
  else
    log "Starting Orchestrator post-test with bootstrap"
  fi

  run_agent "Orchestrator" "$ORCHESTRATOR_PROMPT_FILE" "$ORCHESTRATOR_OUTPUT_FILE" orchestrator "$use_resume"
}

run_orchestrator_coherency_pass() {
  local use_resume=0

  if agentic_session_exists orchestrator; then
    use_resume=1
    ORCHESTRATOR_SESSION_ID="$(cat "$ORCHESTRATOR_SESSION_FILE")"
  fi

  build_orchestrator_coherency_prompt "$use_resume" >"$ORCHESTRATOR_PROMPT_FILE"
  : >"$ORCHESTRATOR_OUTPUT_FILE"
  if [[ "$use_resume" == "1" ]]; then
    log "Starting Orchestrator coherency pass with resume (session_id=${ORCHESTRATOR_SESSION_ID})"
  else
    log "Starting Orchestrator coherency pass with bootstrap"
  fi

  run_agent "Orchestrator" "$ORCHESTRATOR_PROMPT_FILE" "$ORCHESTRATOR_OUTPUT_FILE" orchestrator "$use_resume"
}

run_build() {
  local iteration="$1"
  log "Build iteration ${iteration}: ${AGENT_BUILD_COMMAND}"
  if [[ "$AGENTIC_STREAM_OUTPUT" == "1" ]]; then
    bash -lc "$AGENT_BUILD_COMMAND" 2>&1 | tee "$BUILD_LOG_FILE"
  else
    bash -lc "$AGENT_BUILD_COMMAND" >"$BUILD_LOG_FILE" 2>&1
  fi
}

should_skip_commit_path() {
  case "$1" in
    .cursor|.cursor/*|agentic_dev_loop.sh|client_reset_dir|client_reset_dir/*|.agentic_env|.agentic_sessions|.agentic_sessions/*|.agentic_*|task.md|review.md|test_result.txt|build.log|agentic_worker_output.txt|agentic_orchestrator_output.txt|agentic_update.log|agentic_tests.log)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

stage_commit_changes() {
  local path=""
  while IFS= read -r -d '' path; do
    if should_skip_commit_path "$path"; then
      log "Skipping DO NOT COMMIT path: ${path}"
      continue
    fi
    git add --update -- "$path"
    if [[ -e "$path" ]]; then
      git add -- "$path"
    fi
  done < <(
    git diff --name-only -z -- ./
    git ls-files --others --exclude-standard -z
  )
}

commit_and_push() {
  stage_commit_changes
  if [[ -n "$(git diff --cached --name-only)" ]]; then
    git commit -m "$AGENTIC_COMMIT_MESSAGE"
  else
    log "No staged changes to commit; pushing current branch only."
  fi
  git push --force-with-lease
}

write_test_failure_result() {
  local summary="$1"
  cat >"$TEST_RESULT_FILE" <<EOF
# Remote Client Reset Test Result
result=fail
summary=${summary}
EOF
}

run_tests() {
  mkdir -p "$REMOTE_TEST_ARTIFACTS_ROOT"
  if [[ ! -f "$AGENTIC_REMOTE_TEST_WRAPPER" ]]; then
    log "Remote test wrapper missing: ${AGENTIC_REMOTE_TEST_WRAPPER}"
    write_test_failure_result "missing remote test wrapper ${AGENTIC_REMOTE_TEST_WRAPPER}"
    return 1
  fi

  if [[ "$AGENTIC_STREAM_OUTPUT" == "1" ]]; then
    bash "$AGENTIC_REMOTE_TEST_WRAPPER" --out-dir "$REMOTE_TEST_ARTIFACTS_ROOT/$(date +%Y%m%d-%H%M%S)" --test-result-file "$TEST_RESULT_FILE" 2>&1 | tee "$TEST_LOG_FILE"
  else
    bash "$AGENTIC_REMOTE_TEST_WRAPPER" --out-dir "$REMOTE_TEST_ARTIFACTS_ROOT/$(date +%Y%m%d-%H%M%S)" --test-result-file "$TEST_RESULT_FILE" >"$TEST_LOG_FILE" 2>&1
  fi
}

run_agent_bootstrap_probe() {
  local role="$1"
  local prompt_file="$2"
  local output_file="$3"
  local role_key="$4"
  local bootstrap_prompt="$5"

  printf '%s\n' "$bootstrap_prompt" >"$prompt_file"
  : >"$output_file"
  run_agent "$role" "$prompt_file" "$output_file" "$role_key" 0
}

run_agent_resume_probe() {
  local role="$1"
  local prompt_file="$2"
  local output_file="$3"
  local role_key="$4"
  local session_file="$5"
  local session_id=""

  if [[ ! -s "$session_file" ]]; then
    log "Resume probe for ${role} failed: missing session file ${session_file}"
    return 1
  fi
  session_id="$(cat "$session_file")"
  if ! is_valid_uuid "$session_id"; then
    log "Resume probe for ${role} failed: invalid session id '${session_id}'"
    return 1
  fi

  if [[ "$role_key" == "worker" ]]; then
    WORKER_SESSION_ID="$session_id"
  fi

  printf '%s\n' "$AGENTIC_RESUME_TEST_PROMPT" >"$prompt_file"
  : >"$output_file"
  run_agent "$role" "$prompt_file" "$output_file" "$role_key" 1
}

run_agent_resume_smoke_test() {
  local saved_agentic_env_file="$AGENTIC_ENV_FILE"
  local saved_default_task_file="$DEFAULT_TASK_FILE"
  local saved_review_file="$REVIEW_FILE"
  local saved_test_result_file="$TEST_RESULT_FILE"
  local saved_context_file="$CONTEXT_FILE"
  local saved_testing_doc_file="$TESTING_DOC_FILE"
  local saved_agent_session_dir="$AGENT_SESSION_DIR"
  local saved_worker_prompt_file="$WORKER_PROMPT_FILE"
  local saved_reviewer_prompt_file="$REVIEWER_PROMPT_FILE"
  local saved_orchestrator_prompt_file="$ORCHESTRATOR_PROMPT_FILE"
  local saved_worker_output_file="$WORKER_OUTPUT_FILE"
  local saved_orchestrator_output_file="$ORCHESTRATOR_OUTPUT_FILE"
  local saved_build_log_file="$BUILD_LOG_FILE"
  local saved_worker_session_file="$WORKER_SESSION_FILE"
  local saved_reviewer_session_file="$REVIEWER_SESSION_FILE"
  local saved_orchestrator_session_file="$ORCHESTRATOR_SESSION_FILE"
  local saved_worker_session_id="$WORKER_SESSION_ID"
  local saved_reviewer_session_id="$REVIEWER_SESSION_ID"
  local saved_orchestrator_session_id="$ORCHESTRATOR_SESSION_ID"
  local saved_stream_output="$AGENTIC_STREAM_OUTPUT"
  local saved_remote_test_artifacts_root="$REMOTE_TEST_ARTIFACTS_ROOT"
  local saved_test_log_file="$TEST_LOG_FILE"
  local test_root=""
  local worker_resume_output=""
  local reviewer_resume_output=""
  local orchestrator_resume_output=""
  local failures=0
  local rc=0

  test_root="$(mktemp -d "${PWD}/.agentic_resume_test.XXXXXX")"
  log "Agent resume smoke test artifacts: ${test_root}"

  AGENTIC_ENV_FILE="${test_root}/.agentic_env"
  DEFAULT_TASK_FILE="${test_root}/task.md"
  REVIEW_FILE="${test_root}/review.md"
  TEST_RESULT_FILE="${test_root}/test_result.txt"
  AGENT_SESSION_DIR="${test_root}/.agentic_sessions"
  WORKER_PROMPT_FILE="${test_root}/worker.prompt.txt"
  REVIEWER_PROMPT_FILE="${test_root}/reviewer.prompt.txt"
  ORCHESTRATOR_PROMPT_FILE="${test_root}/orchestrator.prompt.txt"
  WORKER_OUTPUT_FILE="${test_root}/worker.bootstrap.txt"
  ORCHESTRATOR_OUTPUT_FILE="${test_root}/orchestrator.bootstrap.txt"
  BUILD_LOG_FILE="${test_root}/build.log"
  TEST_LOG_FILE="${test_root}/agentic_resume_test.log"
  WORKER_SESSION_FILE="${AGENT_SESSION_DIR}/worker.session"
  REVIEWER_SESSION_FILE="${AGENT_SESSION_DIR}/reviewer.session"
  ORCHESTRATOR_SESSION_FILE="${AGENT_SESSION_DIR}/orchestrator.session"
  WORKER_SESSION_ID="$WORKER_AGENT_NAME"
  REVIEWER_SESSION_ID="$REVIEWER_AGENT_NAME"
  ORCHESTRATOR_SESSION_ID="$ORCHESTRATOR_AGENT_NAME"
  REMOTE_TEST_ARTIFACTS_ROOT="${test_root}/remote-test-artifacts"
  AGENTIC_STREAM_OUTPUT=1

  worker_resume_output="${test_root}/worker.resume.txt"
  reviewer_resume_output="${test_root}/reviewer.resume.txt"
  orchestrator_resume_output="${test_root}/orchestrator.resume.txt"

  ensure_default_env_file
  init_agent_sessions
  ensure_loop_files

  log "Agent resume smoke test: bootstrap pass"
  if ! run_agent_bootstrap_probe "Worker" "$WORKER_PROMPT_FILE" "$WORKER_OUTPUT_FILE" worker "You are the Worker agent.
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
The authoritative local build command for this repo is:
${AGENT_BUILD_COMMAND}
Your task is to read ${DEFAULT_TASK_FILE} and fix accordingly.
For now, briefly introduce yourself and state your task."; then
    ((failures += 1))
  fi
  if ! run_agent_bootstrap_probe "Reviewer-1" "$REVIEWER_PROMPT_FILE" "$REVIEW_FILE" reviewer "You are Reviewer-1.
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
Your task is to review all code changes since ${REVIEW_BASE_COMMIT} and give an accurate assessment of the code quality and readiness.
For now, briefly introduce yourself and state your task."; then
    ((failures += 1))
  fi
  if ! run_agent_bootstrap_probe "Orchestrator" "$ORCHESTRATOR_PROMPT_FILE" "$ORCHESTRATOR_OUTPUT_FILE" orchestrator "You are the Orchestrator.
Before doing anything else, read ${CONTEXT_FILE} and retain the relevant project context for later resume turns.
Your task is to read ${REVIEW_FILE} and ${TEST_RESULT_FILE}, write detailed instructions to ${DEFAULT_TASK_FILE}, and update ${AGENTIC_ENV_FILE} when the code is ready to test or stop.
For now, briefly introduce yourself and state your task."; then
    ((failures += 1))
  fi

  log "Agent resume smoke test: resume probe"
  if ! run_agent_resume_probe "Worker" "$WORKER_PROMPT_FILE" "$worker_resume_output" worker "$WORKER_SESSION_FILE"; then
    ((failures += 1))
  fi
  if ! run_agent_resume_probe "Reviewer-1" "$REVIEWER_PROMPT_FILE" "$reviewer_resume_output" reviewer "$REVIEWER_SESSION_FILE"; then
    ((failures += 1))
  fi
  if ! run_agent_resume_probe "Orchestrator" "$ORCHESTRATOR_PROMPT_FILE" "$orchestrator_resume_output" orchestrator "$ORCHESTRATOR_SESSION_FILE"; then
    ((failures += 1))
  fi

  if [[ "$failures" -ne 0 ]]; then
    rc=1
  fi

  {
    echo "# Agent resume smoke test results"
    echo "result=$(if [[ "$rc" -eq 0 ]]; then echo pass; else echo fail; fi)"
    echo "artifacts_dir=${test_root}"
    echo "task_file=${DEFAULT_TASK_FILE}"
    echo "review_file=${REVIEW_FILE}"
    echo "test_result_file=${TEST_RESULT_FILE}"
    echo "resume_prompt=${AGENTIC_RESUME_TEST_PROMPT}"
    echo "worker_bootstrap_output=${WORKER_OUTPUT_FILE}"
    echo "worker_resume_output=${worker_resume_output}"
    echo "reviewer_bootstrap_output=${REVIEW_FILE}"
    echo "reviewer_resume_output=${reviewer_resume_output}"
    echo "orchestrator_bootstrap_output=${ORCHESTRATOR_OUTPUT_FILE}"
    echo "orchestrator_resume_output=${orchestrator_resume_output}"
  } | tee "$AGENTIC_RESUME_TEST_LOG"

  AGENTIC_ENV_FILE="$saved_agentic_env_file"
  DEFAULT_TASK_FILE="$saved_default_task_file"
  REVIEW_FILE="$saved_review_file"
  TEST_RESULT_FILE="$saved_test_result_file"
  CONTEXT_FILE="$saved_context_file"
  TESTING_DOC_FILE="$saved_testing_doc_file"
  AGENT_SESSION_DIR="$saved_agent_session_dir"
  WORKER_PROMPT_FILE="$saved_worker_prompt_file"
  REVIEWER_PROMPT_FILE="$saved_reviewer_prompt_file"
  ORCHESTRATOR_PROMPT_FILE="$saved_orchestrator_prompt_file"
  WORKER_OUTPUT_FILE="$saved_worker_output_file"
  ORCHESTRATOR_OUTPUT_FILE="$saved_orchestrator_output_file"
  BUILD_LOG_FILE="$saved_build_log_file"
  WORKER_SESSION_FILE="$saved_worker_session_file"
  REVIEWER_SESSION_FILE="$saved_reviewer_session_file"
  ORCHESTRATOR_SESSION_FILE="$saved_orchestrator_session_file"
  WORKER_SESSION_ID="$saved_worker_session_id"
  REVIEWER_SESSION_ID="$saved_reviewer_session_id"
  ORCHESTRATOR_SESSION_ID="$saved_orchestrator_session_id"
  AGENTIC_STREAM_OUTPUT="$saved_stream_output"
  REMOTE_TEST_ARTIFACTS_ROOT="$saved_remote_test_artifacts_root"
  TEST_LOG_FILE="$saved_test_log_file"

  return "$rc"
}

main_loop() {
  local iteration=0
  local worker_status="skipped"
  local build_status="not_run"
  local test_status="not_run"
  local action=""

  set_loop_context "-" startup "$AGENTIC_ENV_FILE"
  log "Initializing main loop."
  ensure_default_env_file
  if [[ "$RESET_SESSIONS" == "1" ]]; then
    set_loop_context "-" reset "$AGENTIC_ENV_FILE"
    log "Resetting saved sessions."
    reset_agent_sessions
  fi
  init_agent_sessions
  ensure_loop_files

  if [[ "$RESET_SESSIONS" != "1" ]]; then
    set_loop_context "-" coherency "$ORCHESTRATOR_OUTPUT_FILE"
    log "Running Orchestrator coherency pass before resumed loop."
    if ! run_orchestrator_coherency_pass; then
      log "Orchestrator failed during coherency pass."
      return 1
    fi
  fi

  if honor_stop_request "startup"; then
    return 0
  fi

  while true; do
    set_loop_context "$iteration" load "$AGENTIC_ENV_FILE"
    load_agentic_env
    ensure_loop_files

    if ! ensure_valid_control_state "loop load"; then
      return 1
    fi
    if honor_stop_request "loop load"; then
      return 0
    fi

    if [[ "$AGENTIC_CODE_READY" == "1" ]]; then
      log "AGENTIC_CODE_READY=1 in ${AGENTIC_ENV_FILE}; exiting."
      break
    fi

    action="$(lowercase "$AGENTIC_ACTION")"
    case "$action" in
      commit)
        ((iteration += 1))
        set_loop_context "$iteration" commit "$AGENTIC_ENV_FILE"
        log "Resuming pending commit action before worker/review."
        if commit_and_push; then
          test_status="pass"
          set_loop_context "$iteration" remote "$TEST_LOG_FILE"
          log "Running remote validation after commit."
          if ! run_tests; then
            test_status="fail"
          fi
        else
          log "Commit/push failed; remote testing skipped."
          test_status="fail"
          write_test_failure_result "commit or push failed before remote testing"
        fi
        set_loop_context "$iteration" orch_test "$ORCHESTRATOR_OUTPUT_FILE"
        log "Running Orchestrator on test results."
        if honor_stop_request "pending commit remote validation"; then
          return 0
        fi
        if ! run_orchestrator_post_test "$test_status"; then
          log "Orchestrator failed during post-test phase after commit action."
          return 1
        fi
        if honor_stop_request "pending commit post-test orchestration"; then
          return 0
        fi
        continue
        ;;
      test)
        ((iteration += 1))
        set_loop_context "$iteration" remote "$TEST_LOG_FILE"
        log "Resuming pending remote testing before worker/review."
        test_status="pass"
        if ! run_tests; then
          test_status="fail"
        fi
        set_loop_context "$iteration" orch_test "$ORCHESTRATOR_OUTPUT_FILE"
        log "Running Orchestrator on test results."
        if honor_stop_request "pending remote validation"; then
          return 0
        fi
        if ! run_orchestrator_post_test "$test_status"; then
          log "Orchestrator failed during post-test phase after test action."
          return 1
        fi
        if honor_stop_request "pending test post-test orchestration"; then
          return 0
        fi
        continue
        ;;
    esac

    ((iteration += 1))
    set_loop_context "$iteration" iter "$AGENTIC_TASK_FILE"
    log "Starting iteration ${iteration}."
    if [[ "$MAX_ITERATIONS" -ne 0 && "$iteration" -gt "$MAX_ITERATIONS" ]]; then
      log "Reached MAX_ITERATIONS=${MAX_ITERATIONS}; exiting."
      break
    fi

    worker_status="skipped"
    if file_has_non_whitespace "$AGENTIC_TASK_FILE"; then
      worker_status="pass"
      set_loop_context "$iteration" worker "$WORKER_OUTPUT_FILE"
      log "Running Worker."
      if ! run_worker "$iteration"; then
        worker_status="fail"
        log "Worker agent invocation failed during iteration ${iteration}."
      fi
      if honor_stop_request "worker phase"; then
        return 0
      fi
    else
      set_loop_context "$iteration" skip "$AGENTIC_TASK_FILE"
      : >"$WORKER_OUTPUT_FILE"
      log "Task file ${AGENTIC_TASK_FILE} is empty; skipping Worker."
    fi

    build_status="fail"
    set_loop_context "$iteration" build "$BUILD_LOG_FILE"
    log "Running local build."
    if run_build "$iteration"; then
      build_status="pass"
    else
      log "Local build failed during iteration ${iteration}."
    fi
    if honor_stop_request "build phase"; then
      return 0
    fi

    set_loop_context "$iteration" review "$REVIEW_FILE"
    log "Running Reviewer-1."
    if ! run_reviewer "$build_status" "$worker_status"; then
      log "Reviewer failed during iteration ${iteration}."
      sleep "$RETRY_DELAY"
      continue
    fi
    if honor_stop_request "review phase"; then
      return 0
    fi

    set_loop_context "$iteration" orch_review "$ORCHESTRATOR_OUTPUT_FILE"
    log "Running Orchestrator on review results."
    if ! run_orchestrator_review "$build_status" "$worker_status"; then
      log "Orchestrator failed during post-review phase of iteration ${iteration}."
      sleep "$RETRY_DELAY"
      continue
    fi
    if honor_stop_request "post-review orchestration"; then
      return 0
    fi

    set_loop_context "$iteration" load "$AGENTIC_ENV_FILE"
    load_agentic_env
    if ! ensure_valid_control_state "post-review orchestration"; then
      return 1
    fi
    action="$(lowercase "$AGENTIC_ACTION")"
    case "$action" in
      continue)
        set_loop_context "$iteration" continue "$AGENTIC_ENV_FILE"
        log "Orchestrator requested continue."
        ;;
      commit)
        set_loop_context "$iteration" commit "$AGENTIC_ENV_FILE"
        log "Orchestrator requested commit before remote testing."
        if commit_and_push; then
          test_status="pass"
          set_loop_context "$iteration" remote "$TEST_LOG_FILE"
          log "Running remote validation after commit."
          if ! run_tests; then
            test_status="fail"
          fi
        else
          log "Commit/push failed; remote testing skipped."
          test_status="fail"
          write_test_failure_result "commit or push failed before remote testing"
        fi
        set_loop_context "$iteration" orch_test "$ORCHESTRATOR_OUTPUT_FILE"
        log "Running Orchestrator on test results."
        if honor_stop_request "commit remote validation"; then
          return 0
        fi
        if ! run_orchestrator_post_test "$test_status"; then
          log "Orchestrator failed during post-test phase after commit action."
          return 1
        fi
        if honor_stop_request "commit post-test orchestration"; then
          return 0
        fi
        ;;
      test)
        set_loop_context "$iteration" remote "$TEST_LOG_FILE"
        log "Orchestrator requested remote testing."
        test_status="pass"
        if ! run_tests; then
          test_status="fail"
        fi
        set_loop_context "$iteration" orch_test "$ORCHESTRATOR_OUTPUT_FILE"
        log "Running Orchestrator on test results."
        if honor_stop_request "test remote validation"; then
          return 0
        fi
        if ! run_orchestrator_post_test "$test_status"; then
          log "Orchestrator failed during post-test phase after test action."
          return 1
        fi
        if honor_stop_request "test post-test orchestration"; then
          return 0
        fi
        ;;
      stop)
        set_loop_context "$iteration" stop "$AGENTIC_ENV_FILE"
        log "Orchestrator requested stop."
        break
        ;;
      *)
        AGENTIC_CONTROL_STATE_ERROR="Unsupported AGENTIC_ACTION='${AGENTIC_ACTION}' reached action dispatch."
        if ! recover_coherent_control_state "action dispatch"; then
          return 1
        fi
        continue
        ;;
    esac

    set_loop_context "$iteration" load "$AGENTIC_ENV_FILE"
    load_agentic_env
    if ! ensure_valid_control_state "post-test orchestration"; then
      return 1
    fi
    if [[ "$AGENTIC_CODE_READY" == "1" ]]; then
      log "AGENTIC_CODE_READY=1 after orchestrator decision; exiting."
      break
    fi
  done
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      [[ $# -ge 2 ]] || die "--profile requires a value"
      AGENTIC_PROFILE="$2"
      shift 2
      ;;
    --profile-env)
      [[ $# -ge 2 ]] || die "--profile-env requires a value"
      PROFILE_ENV_FILE="$2"
      shift 2
      ;;
    --test)
      RUN_MODE="test"
      shift
      ;;
    --reset)
      RESET_SESSIONS=1
      shift
      ;;
    -v|--verbose)
      VERBOSE_CONFIG=1
      shift
      ;;
    -h|--help)
      show_usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      show_usage
      exit 1
      ;;
  esac
done

load_profile
cd "$CODEBASE_ROOT"

if [[ "$VERBOSE_CONFIG" == "1" ]]; then
  dump_config
fi

init_status_log

if [[ "$RUN_MODE" == "test" ]]; then
  set_loop_context "-" test "$AGENTIC_RESUME_TEST_LOG"
  log "Running isolated bootstrap/resume smoke test."
  run_agent_resume_smoke_test
else
  main_loop
fi
