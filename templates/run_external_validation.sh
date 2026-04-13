#!/usr/bin/env bash
set -euo pipefail

OUT_DIR=""
TEST_RESULT_FILE="test_result.txt"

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
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$OUT_DIR" ]]; then
  echo "--out-dir is required" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
mkdir -p "$(dirname "$TEST_RESULT_FILE")"

# Replace this block with the real project-specific validation flow.
echo "running example external validation" | tee "$OUT_DIR/validation.log"

cat >"$TEST_RESULT_FILE" <<EOF
# External Test Result
result=pass
out_dir=$OUT_DIR
validation_summary=example validation passed
scripted_validation_result=pass
EOF
