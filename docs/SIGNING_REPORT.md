# HeyMuse Lite signing verification

Generated: 2026-12-06 17:30:25 (UTC). Version: 1.0.1-dev. Architecture: arm64.

| Check | Observed result |
|---|---|
| Bundle / Info.plist / executable | PASS |
| Bundle identifier | `io.heymuse.lite` |
| Local signature integrity | PASS |
| Signing identity | Ad-hoc local development; no Developer ID identity |
| Hardened Runtime flag | PASS |
| Nested signed components | PASS (0 found) |
| Apple ticket validation | NOT PASSED: no valid stapled Apple ticket |
| Gatekeeper assessment | NOT PASSED |

Signature integrity does not establish Developer ID trust, notarization or successful voice wake. No Apple notarization submission is performed by this script. A missing ticket alone does not prove that an app has never been notarized.

This development build uses AVAudioEngine for offline keyword spotting and Accessibility for Muse call control. Microphone usage text and audio-input entitlement are included. Models and runtime dependencies are bundled. Each Mac must grant normal system permissions; those grants are not included in the package.

The assessment did not disable Gatekeeper/SIP, remove quarantine or export credentials.
