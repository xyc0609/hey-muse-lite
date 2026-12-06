# Wake-triggered Muse startup

Voice-wake enable starts only the bundled offline keyword listener. It never launches, reopens or prewarms Muse. After recognizing Hey Muse, the app stops capture/inference, confirms microphone release, discovers Muse by bundle identifier, opens it if needed and waits for its native call control to become usable. It rechecks the control before one call request. Existing calls are left alone.

The bounded startup check observes optional document-loaded/loading-progress attributes, element-busy state, the main navigation, an enabled input composer and native call control. Continuous loaded/interactive evidence can end warmup without a fixed 12-second delay. Missing attributes retain a conservative cold-start grace and stable-interface check. Explicit loading, busy or disabled input does not become ready merely because time passed. The maximum readiness wait is approximately 45 seconds plus bounded accessibility work.

These are interface signals, not an internal Muse service-health API. Network, account, permission or Muse errors can still prevent a call. No repeated call press or undocumented service request is used. No chat text or microphone audio is recorded by these checks; bounded diagnostics contain operational codes and readiness booleans only.

Muse exit cancels pending startup observation and allows listening to recover under the power policy. It does not immediately relaunch Muse or clear an unrelated capture safety fault. Switching wake off, sleep or app shutdown also cancels pending work.

## Validation

See [validation scope](VALIDATION.md). Final build 8 passed the switch-only listening test with Muse absent. The preceding build 7 passed a user-confirmed local adaptive cold-call test; that is not asserted to prove every runtime case of build 8. 54 automated checks cover request readiness, cancellation, warmup/fallback, failure separation, power policy and duplicate/lifecycle protections. Other Macs, interfaces and energy/endurance claims remain unverified.

Exposed-state references: [Apple enabled-state documentation](https://developer.apple.com/documentation/applicationservices/kaxenabledattribute), the Apple SDK AXElementBusy definition and [WebKit document-loading accessibility notes](https://trac.webkit.org/timeline?authors=&daysback=4&from=2022-01-28).
