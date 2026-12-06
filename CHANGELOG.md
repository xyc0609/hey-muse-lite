# Changelog

## 1.0.1-dev — 2026-12-06 (pre-release)

- Launch/reopen Muse after the wake phrase when it is not running; turning the voice-wake switch on starts local listening only.
- Wait for exposed document-loading, input-ready and busy state before requesting a call. Stable observed readiness can skip the conservative cold-start grace; unsupported signals retain the fallback.
- Recover listening after Muse exits, without turning retryable call/launch failures into persistent microphone errors.
- Cancel pending startup/call waits on switch off, sleep and shutdown. Keep microphone release, duplicate-call guards and the single native call press.
- Add asynchronous startup, warmup, adaptive readiness and failure-recovery regression checks.

Validation: 54 automated checks passed. Final-build switch off/on with no Muse process was tested locally. Full adaptive cold calls were confirmed on the preceding development build; this package's complete voice regression, other Macs, energy and endurance tests remain pending. Ad-hoc signing only; no Apple notarization or Gatekeeper trust.

## 1.0.0 — publication candidate

- Package the existing ARM64 SwiftUI application for public source distribution.
- Include checksum-pinned offline keyword engine/model, microphone handoff, call-state management, sensitivity and power settings.
- Add bilingual documentation, actual interface screenshot, build instructions and third-party notices.

The initial release was a pre-release. Basic testing of an earlier installed development binary did not establish full acceptance of the rebuilt package.
