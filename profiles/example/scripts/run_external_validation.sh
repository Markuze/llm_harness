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

bash -n bin/agentic-loop.sh 2>&1 | tee "$OUT_DIR/agentic-loop.syntax.log"
bash -n bin/create-profile.sh 2>&1 | tee "$OUT_DIR/create-profile.syntax.log"

cat >"$TEST_RESULT_FILE" <<EOF
# External Test Result
result=pass
out_dir=$OUT_DIR
validation_summary=example profile syntax validation passed
scripted_validation_result=pass
EOF
