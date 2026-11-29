#!/bin/bash
set -euo pipefail
project_root=$(cd "$(dirname "$0")/.." && pwd)
build_root=${HEYMUSE_BUILD_ROOT:-"$project_root/.build-work"}
output_root=${HEYMUSE_OUTPUT_DIR:-"$project_root/dist"}
build_system=${HEYMUSE_BUILD_SYSTEM:-native}
mkdir -p "$build_root" "$output_root"
if test ! -f "$project_root/Vendor/static/libonnxruntime.a" || test ! -f "$project_root/Resources/WakeModel/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx"; then
  bash "$project_root/Scripts/bootstrap-dependencies.sh"
fi
export CLANG_MODULE_CACHE_PATH="$build_root/module-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$build_root/module-cache"
swift build --build-system "$build_system" --package-path "$project_root" \
  --scratch-path "$build_root/swift" --cache-path "$build_root/cache" \
  --config-path "$build_root/config" --security-path "$build_root/security" -c release -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$project_root=." -Xcc "-ffile-prefix-map=$project_root=."
binary_dir=$(swift build --build-system "$build_system" --package-path "$project_root" \
  --scratch-path "$build_root/swift" --cache-path "$build_root/cache" \
  --config-path "$build_root/config" --security-path "$build_root/security" -c release -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$project_root=." -Xcc "-ffile-prefix-map=$project_root=." --show-bin-path)
"$binary_dir/HeyMuseChecks"
if test -n "${HEYMUSE_TEST_WAV:-}"; then
  "$binary_dir/HeyMuseWakeChecks" "$project_root/Resources/WakeModel" "$HEYMUSE_TEST_WAV"
else
  "$binary_dir/HeyMuseWakeChecks"
fi
staging=$(mktemp -d /private/tmp/heymuse-build.XXXXXX)
trap 'rm -rf "$staging"' EXIT
app="$staging/HeyMuse Lite.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks" "$build_root/AppIcon.iconset"
cp "$binary_dir/HeyMuseLite" "$app/Contents/MacOS/HeyMuseLite"
cp "$project_root/Resources/Info.plist" "$app/Contents/Info.plist"
cp -R "$project_root/Resources/WakeModel" "$project_root/Resources/ThirdParty" "$app/Contents/Resources/"
cp -R "$project_root/Resources/zh-Hans.lproj" "$project_root/Resources/en.lproj" "$app/Contents/Resources/"
# Never ship a dependency on the developer's toolchain directory.
while IFS= read -r rpath; do
  case "$rpath" in /Library/Developer/*|/Applications/Xcode*)
    install_name_tool -delete_rpath "$rpath" "$app/Contents/MacOS/HeyMuseLite" ;;
  esac
done < <(otool -l "$app/Contents/MacOS/HeyMuseLite" | awk '/cmd LC_RPATH/{getline;getline;print $2}')
test "$(lipo -archs "$app/Contents/MacOS/HeyMuseLite")" = arm64
strip -S "$app/Contents/MacOS/HeyMuseLite"
xcrun swift "$project_root/Scripts/MakeIcon.swift" "$build_root/AppIcon.iconset"
iconutil -c icns "$build_root/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
if test -f "$project_root/LICENSE"; then cp "$project_root/LICENSE" "$app/Contents/Resources/LICENSE"; fi

codesign --force --options runtime --entitlements "$project_root/Resources/HeyMuseLite.entitlements" --sign "${HEYMUSE_SIGN_ID:--}" "$app"
codesign --verify --strict --verbose=2 "$app"
# Package the verified clean staging copy before a synced output directory can
# attach Finder metadata. Never strip quarantine from a downloaded installation.
archive_name="Hey-Muse-Lite-v$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")-arm64.zip"
ditto -c -k --norsrc --noextattr --keepParent "$app" "$output_root/$archive_name"
shasum -a 256 "$output_root/$archive_name" > "$output_root/$archive_name.sha256"
ln -s /Applications "$staging/Applications"
hdiutil create -quiet -volname "HeyMuse Lite" -srcfolder "$staging" -format UDZO -ov "$output_root/${archive_name%.zip}.dmg"
(cd "$output_root" && shasum -a 256 "${archive_name%.zip}.dmg" > SHA256SUMS.txt)
if test -d "$output_root/HeyMuse Lite.app"; then
  mv "$output_root/HeyMuse Lite.app" "$build_root/previous-app-$(date +%Y%m%d-%H%M%S).app"
fi
# Synced Documents can attach FinderInfo after signing. Deliver sealed archives,
# never an intermittently invalid bare .app in that directory.
printf 'Packaged %s\n' "$output_root/$archive_name"
