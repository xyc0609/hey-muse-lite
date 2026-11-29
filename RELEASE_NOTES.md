# Hey Muse Lite v1.0.0

**Recommended GitHub status: pre-release (publication candidate).**

HeyMuse Lite brings offline “Hey Muse” keyword detection to Apple Silicon Macs, then opens the official Muse app and requests a native voice call.

### Included

- Native SwiftUI interface with Chinese/English and system appearance.
- Bundled ARM64 offline engine and INT8 model; no end-user developer tools or extra runtime downloads.
- Adjustable sensitivity, repeat-trigger protection, microphone handoff, native call checks and menu-bar controls.
- Configurable Smart Battery Saver (default 20% stop / 40% resume), optional AC restoration and launch at login.
- Ad-hoc signing; no Developer ID or Apple notarization.

### Installation

Download `Hey-Muse-Lite-v1.0.0-arm64.dmg` and `SHA256SUMS.txt`. Drag the app to Applications. Follow macOS's normal Privacy & Security → Open Anyway flow if offered, then grant Microphone and Accessibility. Do not disable system protections or remove quarantine.

### Tested and pending

The earlier installed development build was user-confirmed functional on one M4 Max/macOS 27.2.1/Muse 14.1 setup. This rebuilt release candidate is a different binary and still needs full voice regression. Other Macs, energy consumption, long runs and several lifecycle scenarios remain untested. No universal compatibility, power-saving percentage or notarization pass is claimed.

Original app code is MIT; bundled components retain their own licenses and included notices. This is an unofficial project, unaffiliated with Muse or its provider. Report reproducible issues without credentials, recordings or private chat data.
