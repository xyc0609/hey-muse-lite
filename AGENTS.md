# HeyMuse Lite maintenance

Continue this existing ARM64/macOS 15+ project. Read PROJECT_PLAN.md, PROGRESS.md and RESUME.md before changes. Use Git branches/commits; do not create versioned project copies. Keep app/DMG artifacts under ignored dist/.

Preserve offline AVAudioEngine/sherpa-onnx listening, microphone release during Muse calls, native call controls, power hysteresis and privacy. No Shortcuts dependency or recording/uploading listening audio. Resolve Muse through its bundle identifier, not a developer-specific path. Do not end production calls, bypass TCC/Gatekeeper or alter system databases. Ad-hoc signature integrity is not notarization or Gatekeeper trust.

Latest user requirement: turning voice wake on must ONLY start local listening, never launch or prewarm Muse. CallEngine.start is invoked only from a recognized wake. Keep adaptive loaded/interactive UI detection during that wake-time cold launch/reopen. Never press call repeatedly. Cancel pending call/startup waits on off/sleep/shutdown. Keep explicit launch/connection/error states. Preserve user settings and use one stable installation; batch binary changes to avoid repeated permission renewal.

Run Scripts/build.sh and meaningful cold-start/lifecycle regressions. Distinguish automated, synthetic, actual local and cross-device evidence. Update checkpoints honestly. Do not overwrite published release assets or publish a new release without the user's instruction.
