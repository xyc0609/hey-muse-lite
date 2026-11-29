# HeyMuse Lite

Lightweight, offline voice activation for Muse on macOS. Built natively for Apple Silicon.

[简体中文](README.zh-CN.md) · [Download DMG](https://github.com/xyc0609/hey-muse-lite/releases) · [Report an issue](https://github.com/xyc0609/hey-muse-lite/issues)

![Actual HeyMuse Lite application, Chinese system language](docs/images/app.png)

Say **Hey Muse** to open the official Muse app and start a voice call. Recognition runs locally using a bundled INT8 keyword model. No Apple Shortcuts, Vocal Shortcuts, cloud speech account, or personal voice training is needed.

> Publication candidate: the previously installed development build passed basic user testing on one Mac. This newly packaged build requires its own full voice regression. Cross-device, endurance and energy measurements remain pending. See [validation](docs/VALIDATION.md).

## Features

- Native SwiftUI interface, system light/dark appearance and automatic Chinese/English text.
- Background keyword spotting, adjustable sensitivity, repeat-trigger guard, menu-bar controls and optional launch at login.
- Automatic Muse discovery through its application identifier; a fixed personal installation path is not required.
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
4. Turn **Voice wake** on and say **Hey Muse**. Finish calls using Muse's normal controls.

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

Sensitivity is a decoder setting, not an accuracy percentage. False-wake rates, battery consumption and long-duration stability have not been quantified. Sleep recovery, audio-device switching, login behavior, English Muse controls and other Mac models need broader testing. Accessibility control depends on Muse's interface and can change with Muse updates. Earlier testing encountered temporary Muse input failure and stutter; the installed build was later user-confirmed working. This release candidate is not assumed to inherit that result.

Before reporting audio issues, turn wake listening off and check a manual Muse call. Include macOS/Muse versions, hardware and steps, without recordings, credentials or private conversations. Use [Issues](https://github.com/xyc0609/hey-muse-lite/issues).

**Unofficial project. Not affiliated with, endorsed by, or maintained by Muse or its provider.**
