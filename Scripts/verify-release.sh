#!/bin/bash
# Read-only release assessment. Does not sign, submit, grant access or alter xattrs.
set -euo pipefail
app=${1:?Usage: bash Scripts/verify-release.sh APP REPORT.md}
report=${2:?Provide an output report path}
test -d "$app/Contents/MacOS"
scratch=$(mktemp -d /private/tmp/heymuse-verify.XXXXXX)
trap 'rm -rf "$scratch"' EXIT
plist="$app/Contents/Info.plist"
/usr/bin/plutil -lint "$plist" > "$scratch/plist" 2>&1
identifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")
test "$identifier" = io.heymuse.lite
executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
test "$executable" = HeyMuseLite
test -x "$app/Contents/MacOS/$executable"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")
architectures=$(/usr/bin/lipo -archs "$app/Contents/MacOS/$executable")
signature=FAIL
if /usr/bin/codesign --verify --strict --verbose=2 "$app" > "$scratch/verify" 2>&1; then signature=PASS; fi
/usr/bin/codesign -dv --verbose=2 "$app" > "$scratch/signature" 2>&1 || true
identity="Unrecognized or unsigned"
if /usr/bin/grep -q 'Signature=adhoc' "$scratch/signature"; then
  identity="Ad-hoc local development; no Developer ID identity"
elif /usr/bin/grep -q 'Authority=Developer ID Application:' "$scratch/signature"; then
  identity="Developer ID Application"
elif /usr/bin/grep -q '^Authority=' "$scratch/signature"; then
  identity="Certificate signature; Developer ID distribution identity not confirmed"
fi
runtime=FAIL
if /usr/bin/grep -q 'flags=.*runtime' "$scratch/signature"; then runtime=PASS; fi
nested=PASS
nested_count=0
while IFS= read -r -d '' component; do
  nested_count=$((nested_count + 1))
  if ! /usr/bin/codesign --verify --strict "$component" >> "$scratch/nested" 2>&1; then nested=FAIL; fi
done < <(/usr/bin/find "$app/Contents" \( -type d \( -name '*.app' -o -name '*.framework' -o -name '*.xpc' -o -name '*.appex' \) -o -type f -name '*.dylib' \) -print0)
ticket="Not validated"
if /usr/bin/xcrun --find stapler > /dev/null 2>&1; then
  if /usr/bin/xcrun stapler validate "$app" > "$scratch/stapler" 2>&1; then
    ticket="PASS: valid stapled Apple ticket"
  else
    ticket="NOT PASSED: no valid stapled Apple ticket"
  fi
else
  ticket="Unavailable: stapler is missing from this toolchain"
fi
gatekeeper="NOT PASSED"
if /usr/sbin/spctl --assess --type execute --verbose=2 "$app" > "$scratch/gatekeeper" 2>&1; then gatekeeper=PASS; fi
mkdir -p "$(dirname "$report")"
{
  printf '# HeyMuse Lite signing verification\n\n'
  printf 'Generated: %s (UTC). Version: %s. Architecture: %s.\n\n' "$(date -u '+%Y-%m-%d %H:%M:%S')" "$version" "$architectures"
  printf '| Check | Observed result |\n|---|---|\n'
  printf '| Bundle / Info.plist / executable | PASS |\n'
  printf '| Bundle identifier | `%s` |\n' "$identifier"
  printf '| Local signature integrity | %s |\n' "$signature"
  printf '| Signing identity | %s |\n' "$identity"
  printf '| Hardened Runtime flag | %s |\n' "$runtime"
  printf '| Nested signed components | %s (%s found) |\n' "$nested" "$nested_count"
  printf '| Apple ticket validation | %s |\n' "$ticket"
  printf '| Gatekeeper assessment | %s |\n\n' "$gatekeeper"
  printf 'Signature integrity does not establish Developer ID trust, notarization or successful voice wake. No Apple notarization submission is performed by this script. A missing ticket alone does not prove that an app has never been notarized.\n\n'
  printf 'This development build uses AVAudioEngine for offline keyword spotting and Accessibility for Muse call control. Microphone usage text and audio-input entitlement are included. Models and runtime dependencies are bundled. Each Mac must grant normal system permissions; those grants are not included in the package.\n\n'
  printf 'The assessment did not disable Gatekeeper/SIP, remove quarantine or export credentials.\n'
} > "$report"
printf 'Report: %s\nLocal signature: %s; runtime: %s; nested: %s; Gatekeeper: %s\n' "$report" "$signature" "$runtime" "$nested" "$gatekeeper"
test "$signature" = PASS && test "$runtime" = PASS && test "$nested" = PASS
