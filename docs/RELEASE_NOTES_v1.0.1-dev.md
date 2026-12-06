# Hey Muse Lite v1.0.1-dev

**Pre-release · Apple Silicon · macOS 15+ · Ad-hoc signed, not notarized**

Muse no longer needs to be opened manually before a wake request. Turn Voice wake on to start local listening only; say **Hey Muse** to launch Muse if needed and request a native voice call once its interface is ready.

## Changes

- Discover and launch/reopen Muse by application identifier after a recognized wake.
- Detect exposed loaded/interactive/busy state to end warmup when ready; retain a conservative fallback when signals are unavailable.
- Recover listening after Muse exits, without latching a retryable call error as a microphone failure.
- Cancel startup waits on wake-off, sleep or shutdown; preserve microphone release, power policy and duplicate-call guards.
- Keep the offline engine/model bundled; no additional runtime installation or cloud speech key.

## Install or update

Download `Hey-Muse-Lite-v1.0.1-dev-arm64.dmg` and `SHA256SUMS.txt`. Quit HeyMuse Lite, replace its existing Applications copy and eject the DMG. Keep one application location. Follow the [installation and first-launch instructions](https://github.com/xyc0609/hey-muse-lite#install-and-use). Ad-hoc updates may need renewed Microphone/Accessibility grants through normal System Settings. Muse must be installed, signed in and have its own microphone permission. Only wake recognition is offline.

## Verified scope and limitations

54 automated checks and ARM64 packaging validation passed. The final build was tested with Voice wake off/on while Muse remained absent. User-confirmed adaptive cold-call success applies to the preceding development build; the final package still needs its own complete voice/call regression. Other Macs, all supported OS versions, English Muse controls, quantified accuracy/energy and long-duration tests remain unverified. See [validation scope](https://github.com/xyc0609/hey-muse-lite/blob/main/docs/VALIDATION.md).

The package has a valid local ad-hoc signature and Hardened Runtime. It has no Developer ID identity, Apple notarization or Gatekeeper trust. Do not disable system security protections. Original app code remains MIT; bundled dependencies retain their licenses. This is an unofficial project, not affiliated with Muse.

## Download verification

DMG size: **13,801,839 bytes** (13.16 MiB).

SHA-256:

```text
d37211948e33fbcf7a9e08dd29e4d09ccd40c2f1d1792914fb308d29537df72d
```

`SHA256SUMS.txt` is attached to this release.
