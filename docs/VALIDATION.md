# Validation scope — v1.0.1-dev

## Build and package checks

- ARM64 release build; macOS 15+ deployment target.
- 54 automated checks: 2 execution-lock, 8 asynchronous readiness, 9 warmup/stability, 11 adaptive-readiness/fallback, 8 battery-policy, 8 call anti-flapping and 8 failure-recovery checks.
- Local ad-hoc signature/Hardened Runtime and DMG integrity assessed; see [signing report](SIGNING_REPORT.md).
- Engine/model are bundled. No new dependency or licensing change in this update.

These are automated/packaging checks, not real-human accuracy or physical energy measurements.

## Actual local observations

Testing used one Apple Silicon Mac with macOS 27.2.1 and Chinese Muse 15.0.

- On the preceding development build 7, the user confirmed adaptive wake from a fully exited Muse process opened Muse and connected. Fixed operational events recorded detection, capture stop, microphone release, launch, readiness and call connection.
- On the final build 8, voice wake was turned off and on. The interface went Off → Loading → Listening while the Muse process remained absent. Enabling listening does not launch Muse.
- Local development testing observed Muse exit followed by listening recovery. Earlier builds exposed startup/timeout-latch failures that were corrected.

The final build 8 removes enable-time preparation while retaining the adaptive wake-time call flow. It has not separately received a complete human voice/call/exit/re-wake acceptance run. Prior binary acceptance is not automatically inherited. Audio quality was not separately reconfirmed in the final acceptance messages.

## Not established

- Another Mac, a clean quarantined GitHub installation, every macOS 15+ version or English Muse controls.
- Quantitative wake success/false-trigger rates, CPU/memory/energy, latency benchmarks or battery-life improvement.
- Long-duration stability, physical battery threshold crossings, headset/Continuity switching, sleep recovery or login acceptance.
- Developer ID signing, Apple notarization or Gatekeeper trust.

The package remains a pre-release with these limitations. Only keyword spotting runs offline; Muse conversations use Muse's service.
