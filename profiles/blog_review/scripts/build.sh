#!/usr/bin/env bash
set -euo pipefail

cd "$CODEBASE_ROOT"

git rev-parse --is-inside-work-tree >/dev/null

# This profile is review/prep only for now. Keep the local gate focused on
# patch hygiene until a real build command is provided.
git diff --check HEAD --

printf 'blog_review local check: patch-hygiene pass; runtime testing deferred\n' >&2
