# Project plan

## Current behavior

Apple Silicon/macOS 15+ offline wake detection. Switch enable only listens; the recognized wake phrase launches Muse and waits for exposed UI readiness before one call request. Keep microphone release, power hysteresis, call guards, cancellation and exit recovery. No Shortcuts dependency.

## v1.0.1-dev

Implementation and 54 automated checks complete. Final-build switch-only listening verified locally with Muse absent. Adaptive cold calls were confirmed on the preceding development build. See docs/VALIDATION.md for exact scope.

## Remaining validation

Final-package full human-call regression; other Apple Silicon Macs and supported OS versions; audio routes/sleep/login; measured accuracy, energy and long-duration behavior. Intel/Universal and formal Developer ID/notarization remain deferred.
