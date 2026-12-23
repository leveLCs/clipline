#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/checks
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/ModuleCache}"
swiftc -parse-as-library -o .build/checks/annotation-editor-checks \
 Sources/Clipline/AnnotationArchive.swift Sources/Clipline/AnnotationDocument.swift Sources/Clipline/AnnotationRenderer.swift \
 Sources/Clipline/AnnotationEditorSettings.swift Sources/Clipline/AnnotationRecognition.swift \
 Sources/Clipline/AnnotationCanvas.swift Sources/Clipline/AnnotationToolbar.swift \
 Sources/Clipline/AnnotationInspector.swift Sources/Clipline/Markup.swift \
 Sources/Clipline/TextRecognition.swift Sources/Clipline/DdddOCR.swift Sources/Clipline/Inbox.swift Sources/Clipline/InboxSettings.swift \
 Sources/Clipline/Localization.swift Tests/CliplineTests/AnnotationEditorTests.swift
CHECK_HOME="$(mktemp -d)"; trap 'rm -rf "$CHECK_HOME"' EXIT
mkdir -p "$CHECK_HOME/Library/Application Support"
# The editor keeps editable copies in Application Support; never the real one.
CFFIXED_USER_HOME="$CHECK_HOME" .build/checks/annotation-editor-checks
