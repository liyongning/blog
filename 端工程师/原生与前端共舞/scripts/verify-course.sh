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

for article in "$course_dir"/0*.md; do
  for required_heading in \
    '本讲要解决的问题' 前端 实验 常见误区 工程 检查题 延伸资料; do
    if ! rg -q "$required_heading" "$article"; then
      echo "Missing section '$required_heading' in $article" >&2
      exit 1
    fi
  done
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

temporary_dir="$(mktemp -d)"
trap 'rm -rf "$temporary_dir"' EXIT

bridge_test_binary="$temporary_dir/BridgeProtocolTests"
swiftc -parse-as-library \
  "$examples_dir/JavaScriptBridge/BridgeProtocol.swift" \
  "$examples_dir/ModelTests/BridgeProtocolTests.swift" \
  -o "$bridge_test_binary"
"$bridge_test_binary"

sdui_test_binary="$temporary_dir/SDUIModelTests"
swiftc -parse-as-library \
  "$examples_dir/ServerDrivenUI/SDUIModel.swift" \
  "$examples_dir/ModelTests/SDUIModelTests.swift" \
  -o "$sdui_test_binary"
"$sdui_test_binary"

while IFS= read -r -d '' source_file; do
  swiftc -frontend -parse "$source_file"
done < <(rg --files -0 "$examples_dir" -g '*.swift')

xcodegen generate \
  --quiet \
  --spec "$examples_dir/project.yml" \
  --project "$temporary_dir" \
  --project-root "$examples_dir"

if [[ ! -d "$temporary_dir/NativeWebLabs.xcodeproj" ]]; then
  echo "XcodeGen did not generate NativeWebLabs.xcodeproj" >&2
  exit 1
fi

project_file="$temporary_dir/NativeWebLabs.xcodeproj/project.pbxproj"
for target in \
  JavaScriptBridge NativeAndWeb SwiftUILayout RenderingDiagnostics ServerDrivenUI; do
  if ! rg -q "name = $target;" "$project_file"; then
    echo "Generated project is missing target: $target" >&2
    exit 1
  fi
done

xcode_developer_dir="${DEVELOPER_DIR:-}"
if [[ -z "$xcode_developer_dir" ]] \
  && [[ -x /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild ]]; then
  xcode_developer_dir=/Applications/Xcode.app/Contents/Developer
fi

if [[ -n "$xcode_developer_dir" ]] \
  && [[ -x "$xcode_developer_dir/usr/bin/xcodebuild" ]]; then
  for scheme in \
    JavaScriptBridge NativeAndWeb SwiftUILayout \
    RenderingDiagnostics ServerDrivenUI; do
    DEVELOPER_DIR="$xcode_developer_dir" \
      "$xcode_developer_dir/usr/bin/xcodebuild" \
      -quiet \
      -project "$temporary_dir/NativeWebLabs.xcodeproj" \
      -scheme "$scheme" \
      -destination 'generic/platform=iOS Simulator' \
      -derivedDataPath "$temporary_dir/DerivedData" \
      CODE_SIGNING_ALLOWED=NO \
      build
  done
  echo "Five iOS Simulator targets built successfully."
else
  echo "Skipped iOS build: full Xcode was not found."
fi

while IFS= read -r -d '' markdown_file; do
  while IFS= read -r target; do
    case "$target" in
      http://*|https://*|mailto:*|\#*|'')
        continue
        ;;
    esac

    target="${target%%#*}"
    if [[ ! -e "$(dirname "$markdown_file")/$target" ]]; then
      echo "Broken local link '$target' in $markdown_file" >&2
      exit 1
    fi
  done < <(
    rg -o '\]\(([^)]+)\)' "$markdown_file" \
      | sed -E 's/^\]\((.*)\)$/\1/'
  )
done < <(rg --files -0 "$course_dir" -g '*.md')

echo "Course verification passed."
