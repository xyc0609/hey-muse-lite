<div align="center">

<h1>Hey Muse Lite</h1>
<p><strong>Just say “Hey Muse” to start a voice chat on macOS.</strong></p>
<p>Offline wake-word detection. Native Apple Silicon app. No extra hardware.</p>

<p><img src="docs/images/platform-badges.svg" alt="macOS 15+, Apple Silicon, MIT app code, offline wake-word detection" width="530" /></p>

<a href="https://github.com/xyc0609/hey-muse-lite/releases/download/v1.0.1-dev/Hey-Muse-Lite-v1.0.1-dev-arm64.dmg"><img src="docs/images/download-macos.svg" alt="Download for macOS — ARM64 DMG" width="360" height="64" /></a>

<p><strong>v1.0.1-dev pre-release</strong> · Apple Silicon · macOS 15+</p>

[简体中文](README.zh-CN.md) · [All releases & checksums](https://github.com/xyc0609/hey-muse-lite/releases/tag/v1.0.1-dev) · [Installation](#install-and-use) · [Report an issue](https://github.com/xyc0609/hey-muse-lite/issues)

<p>🎙️ Hands-free voice activation &nbsp; · &nbsp; 📴 Offline keyword spotting &nbsp; · &nbsp; 🔋 Configurable battery saver</p>

<img src="docs/images/app.png" alt="Actual HeyMuse Lite interface showing voice wake, sensitivity, battery settings and permissions" width="680" />
<p><sub>Actual application screenshot, Chinese system language. Wake recognition runs offline; Muse conversations use Muse’s own service.</sub></p>

</div>

Say **Hey Muse** to open the official Muse app and request a voice call. The bundled local keyword-spotting engine needs no Apple Shortcuts, Vocal Shortcuts, cloud speech key, personal voice training or extra hardware.

> **Before downloading:** this is an ad-hoc signed, unnotarized pre-release. Switch-only listening was tested on the final build; adaptive cold-start calls were confirmed on the preceding development build. Full voice regression of this package and broader compatibility/energy testing remain pending. Read [validation scope](docs/VALIDATION.md) and [first-launch instructions](#first-launch-app-not-notarized).

## Features

- Native SwiftUI interface, system light/dark appearance and automatic Chinese/English text.
- Background keyword spotting, adjustable sensitivity, repeat-trigger guard, menu-bar controls and optional launch at login.
- Turning voice wake on starts listening only. Muse is discovered by application identifier and launched **only after Hey Muse is recognized**, if it is not already running.
- Adaptive startup readiness checks wait for the loaded, interactive Muse interface; a conservative fallback handles unavailable signals. Quitting Muse allows listening to recover according to power settings.
- Audio conversion to 16 kHz mono, capture shutdown and inference-resource release before requesting a Muse call.
- Native call-state checks, including picture-in-picture. Uncertain states pause listening conservatively.
- Smart Battery Saver: stop at or below **20%**, resume at or above **40%**, retain the prior state between thresholds, and optionally resume on AC. Thresholds are editable. Power settings never end a Muse call.

## Requirements

Apple Silicon Mac (M-series), macOS **15 or later**, and the official Muse macOS app installed and signed in. Intel is not supported. Other Mac models and supported macOS versions have not all been tested.

The DMG includes the engine, model and required libraries. End users need no developer tools, terminal commands, Python or additional recognition-engine installation. Muse conversations themselves require Muse's service; only wake recognition is offline.

## Install and use

1. Download the ARM64 DMG and `SHA256SUMS.txt` from [Releases](https://github.com/xyc0609/hey-muse-lite/releases).
2. Open the DMG, drag **HeyMuse Lite** into **Applications**, then eject the DMG.
3. Open the app from Applications and grant **Microphone** and **Accessibility** permissions through macOS.
4. Turn **Voice wake** on: this only starts local listening. Say **Hey Muse** to open Muse if needed and request a call when it is ready. Finish calls using Muse's normal controls.

### First launch: app not notarized

This build uses a free **ad-hoc signature**. It has no Developer ID identity and is **not notarized by Apple**. Local signature integrity does not mean Gatekeeper trust.

If macOS blocks first launch, dismiss the alert and open **System Settings → Privacy & Security → Open Anyway**, when macOS offers that option, then confirm opening the app. Follow [Apple's instructions](https://support.apple.com/en-us/102445). Managed Macs may restrict this option. If macOS reports malware or a damaged application, stop and report the exact warning. Do not disable Gatekeeper/SIP or remove quarantine.

### Permissions

Microphone access enables local wake detection. Accessibility enables starting and observing Muse calls. HeyMuse Lite does not request camera access. Installations and permissions are separate on each Mac. Keep one stable application location; ad-hoc code updates can require renewed grants. If an old Accessibility entry is enabled but the app remains denied, remove the old entry and add the current Applications copy using the normal system interface.

## Privacy

Listening audio is processed in memory and is **never saved or uploaded by HeyMuse Lite**. No telemetry or speech API keys are used. The app keeps bounded local operational event codes, without audio or chat transcripts. No separate background daemon is installed. Muse handles its own conversations under its own privacy and network policies.

## Build from source

An Apple Silicon Mac with Xcode Command Line Tools, Swift 5.9 or newer and an appropriate macOS SDK is required. Internet access is needed only to obtain the pinned build dependencies.

```sh
xcode-select --install
bash Scripts/bootstrap-dependencies.sh
bash Scripts/build.sh
```

Artifacts are written to `dist/`. Dependencies are downloaded from official upstream release assets, verified with SHA-256 and embedded during packaging. No global speech packages are installed. See [build notes](docs/BUILD.md) for overrides and validation.

## Licensing and acknowledgements

Original HeyMuse Lite code is [MIT](LICENSE). Bundled third-party components retain their own licenses: sherpa-onnx and the English KWS model (Apache-2.0), ONNX Runtime (MIT with third-party notices), Kaldi-derived components/OpenFST/simple-sentencepiece (Apache-2.0), KissFFT (BSD-3-Clause), utf8proc (MIT/Unicode notices), and Eigen (MPL-2.0 and its compatible file licenses). These components are **not relicensed as MIT**. See [all notices and source links](THIRD_PARTY_NOTICES.md).

## Limitations and feedback

Sensitivity is a decoder setting, not an accuracy percentage. False-wake rates, battery consumption and long-duration stability have not been quantified. Sleep recovery, audio-device switching, login behavior, English Muse controls and other Mac models need broader testing. Accessibility control depends on Muse's interface and can change with Muse updates. Earlier testing encountered temporary Muse input failure and stutter. Local adaptive cold-start calls later succeeded on the preceding development build; that result is not treated as complete acceptance of this final package. Readiness checks observe the interface, not an internal Muse service-health API.

Before reporting audio issues, turn wake listening off and check a manual Muse call. Include macOS/Muse versions, hardware and steps, without recordings, credentials or private conversations. Use [Issues](https://github.com/xyc0609/hey-muse-lite/issues).

**Unofficial project. Not affiliated with, endorsed by, or maintained by Muse or its provider.**
