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
mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources" "$app_path/Contents/Frameworks"
cp "$binary_dir/AltTabForMac" "$app_path/Contents/MacOS/AltTabForMac"
cp Resources/Info.plist "$app_path/Contents/Info.plist"
swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app_path/Contents/Resources/AppIcon.icns"
sparkle_root="$PWD/.build/artifacts/sparkle/Sparkle"
ditto "$sparkle_root/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework" "$app_path/Contents/Frameworks/Sparkle.framework"
cp "$sparkle_root/LICENSE" "$app_path/Contents/Resources/Sparkle-LICENSE.txt"
if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  codesign --force --deep --preserve-metadata=entitlements --options runtime --sign "$SIGNING_IDENTITY" "$app_path/Contents/Frameworks/Sparkle.framework"
  codesign --force --options runtime --sign "$SIGNING_IDENTITY" "$app_path"
else
  # Ad-hoc signatures have no Team ID. Hardened library validation would reject
  # the embedded, upstream-signed Sparkle framework. Developer ID builds above
  # use matching signatures and the hardened runtime.
  codesign --force --sign - "$app_path"
fi
codesign --verify --deep --strict "$app_path"
printf '%s\n' "Built: $app_path"
