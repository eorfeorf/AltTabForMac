#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "${1:-}" == "--native" ]]; then
  swift build -c release
  binary_dir="$(swift build -c release --show-bin-path)"
else
  swift build -c release --arch arm64 --arch x86_64
  binary_dir="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"
fi
app_path="$PWD/build/AltTabForMac.app"
mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources"
cp "$binary_dir/AltTabForMac" "$app_path/Contents/MacOS/AltTabForMac"
cp Resources/Info.plist "$app_path/Contents/Info.plist"
swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app_path/Contents/Resources/AppIcon.icns"
codesign --force --options runtime --sign "${SIGNING_IDENTITY:--}" "$app_path"
codesign --verify --deep --strict "$app_path"
printf '%s\n' "Built: $app_path"
