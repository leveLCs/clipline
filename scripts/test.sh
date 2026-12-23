#!/bin/bash
# Run actual production code without requiring Xcode's XCTest framework.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/checks
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/ModuleCache}"
swiftc -parse-as-library -o .build/checks/capture-checks \
  Sources/Clipline/CaptureSelection.swift Sources/Clipline/TextRecognition.swift \
  Sources/Clipline/DdddOCR.swift Sources/Clipline/Localization.swift \
  Sources/Clipline/Inbox.swift Sources/Clipline/InboxSettings.swift Tests/CliplineTests/CaptureTests.swift
.build/checks/capture-checks
scripts/test-annotations.sh
scripts/test-annotation-editor.sh
scripts/test-upstream.sh
scripts/test-inbox.sh
scripts/test-reveal.sh
scripts/test-selection.sh
