#!/usr/bin/env bash
set -euo pipefail

# Replace with the authoritative build or validation command for the target repo.
# This script is meant to be referenced by AGENT_BUILD_COMMAND.

make -j"$(nproc)"
