#!/usr/bin/env bash

set -euo pipefail

course_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
examples_dir="$course_dir/Examples"

required_files=(
  "$course_dir/README.md"
  "$course_dir/01-Swift与JavaScript双向通信.md"
  "$course_dir/02-跨端技术选型.md"
  "$course_dir/03-从Flexbox到SwiftUI.md"
  "$course_dir/04-端侧渲染全景.md"
  "$course_dir/05-动态化与合规边界.md"
  "$examples_dir/JavaScriptBridge/BridgeProtocol.swift"
  "$examples_dir/ServerDrivenUI/SDUIModel.swift"
)

for required_file in "${required_files[@]}"; do
  if [[ ! -f "$required_file" ]]; then
    echo "Missing required file: $required_file" >&2
    exit 1
  fi
done

for required_directory in \
  JavaScriptBridge NativeAndWeb SwiftUILayout RenderingDiagnostics ServerDrivenUI; do
  if [[ ! -d "$examples_dir/$required_directory" ]]; then
    echo "Missing example directory: $examples_dir/$required_directory" >&2
    exit 1
  fi
done

if rg -n 'TBD|TODO|待补充|占位文本' "$course_dir" \
  -g '*.md' -g '*.swift' -g '*.html'; then
  echo "Placeholder content found" >&2
  exit 1
fi

if rg -n '性能一定|一定比原生|最终赢家|可以绕过审核' "$course_dir" \
  -g '*.md' -g '*.swift' -g '*.html'; then
  echo "Unsafe absolute claim found" >&2
  exit 1
fi

swiftc -typecheck "$examples_dir/JavaScriptBridge/BridgeProtocol.swift"
swiftc -typecheck "$examples_dir/ServerDrivenUI/SDUIModel.swift"

temporary_dir="$(mktemp -d)"
trap 'rm -rf "$temporary_dir"' EXIT

xcodegen generate \
  --quiet \
  --spec "$examples_dir/project.yml" \
  --project "$temporary_dir" \
  --project-root "$examples_dir"

if [[ ! -d "$temporary_dir/NativeWebLabs.xcodeproj" ]]; then
  echo "XcodeGen did not generate NativeWebLabs.xcodeproj" >&2
  exit 1
fi

echo "Course verification passed."
