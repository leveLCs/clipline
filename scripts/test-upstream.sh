#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/checks
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/ModuleCache}"
sources=()
for source in Sources/Clipline/*.swift; do
  [[ "$source" == */main.swift ]] || sources+=("$source")
done
swiftc -module-name Clipline -parse-as-library -o .build/checks/upstream-checks "${sources[@]}" Tests/CliplineTests/UpstreamTests.swift
.build/checks/upstream-checks --malformed-heic
.build/checks/upstream-checks
