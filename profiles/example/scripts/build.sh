#!/usr/bin/env bash
set -euo pipefail

cd "$CODEBASE_ROOT"

bash -n bin/agentic-loop.sh
bash -n bin/create-profile.sh
