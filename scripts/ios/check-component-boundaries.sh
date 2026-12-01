#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
component_root="$project_root/iosApp/Shared/Components"
if [[ ! -d "$component_root" ]]; then
    echo "Skipping component check: iosApp/Shared/Components is absent."
    exit 0
fi

sources=()
while IFS= read -r -d '' source; do
    sources+=("$source")
done < <(find "$component_root" -type f -name '*.swift' -print0)
if (( ${#sources[@]} == 0 )); then
    echo "No Swift sources found in $component_root" >&2
    exit 1
fi

build_dir="$(mktemp -d "${TMPDIR:-/tmp}/rudolstadt-component-check.XXXXXXXX")"
trap 'rm -rf "$build_dir"' EXIT

check_components() {
    local sdk="$1"
    local target="$2"
    local sdk_path
    sdk_path="$(xcrun --sdk "$sdk" --show-sdk-path)"

    echo "Checking standalone SwiftUI components for $target"
    xcrun --sdk "$sdk" swiftc -typecheck -parse-as-library -swift-version 5 -D DEBUG \
        -module-name RudolstadtComponents -module-cache-path "$build_dir/$sdk" \
        -sdk "$sdk_path" -target "$target" "${sources[@]}"
}

check_components iphoneos arm64-apple-ios18.0
check_components macosx "$(uname -m)-apple-macosx12.2"
