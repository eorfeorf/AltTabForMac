#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app_path="$PWD/build/AltTabForMac.app"
if [[ ! -d "$app_path" ]]; then scripts/build.sh; fi
lipo "$app_path/Contents/MacOS/AltTabForMac" -verify_arch arm64 x86_64
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app_path/Contents/Info.plist")"
release_name="AltTabForMac-${version}-universal"
mkdir -p dist
ditto -c -k --sequesterRsrc --keepParent "$app_path" "dist/$release_name.zip"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "dist/$release_name.zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$app_path"
  ditto -c -k --sequesterRsrc --keepParent "$app_path" "dist/$release_name.zip"
fi
staging="$(mktemp -d "$PWD/build/dmg.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
ditto "$app_path" "$staging/AltTabForMac.app"
ln -s /Applications "$staging/Applications"
cp docs/INSTALL-ja.md "$staging/はじめに.txt"
cp docs/INSTALL.md "$staging/READ ME FIRST.txt"
hdiutil create -volname AltTabForMac -srcfolder "$staging" -ov -format UDZO "dist/$release_name.dmg"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "dist/$release_name.dmg" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "dist/$release_name.dmg"
fi
(cd dist && shasum -a 256 "$release_name.zip" "$release_name.dmg" > SHA256SUMS.txt)
printf '%s\n' "Packaged release $version in $PWD/dist"
