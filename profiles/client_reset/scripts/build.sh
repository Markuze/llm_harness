#!/usr/bin/env bash
set -euo pipefail

cd "$CODEBASE_ROOT"

make -j"$(nproc)" LLVM=1 LLVM_IAS=1 CC='ccache clang' -s ARCH=x86_64
