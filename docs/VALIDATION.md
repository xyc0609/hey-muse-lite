# Validation scope

## Existing installed build

Basic real-device use was confirmed by the user on an M4 Max running macOS 27.2.1 with Chinese Muse 14.1. Independent keyword detection and native call connection were observed. CoreAudio snapshots showed HeyMuse input while listening and Muse input without HeyMuse during a call. Temporary Muse microphone failures/stutter were reported earlier; the final user report said current use worked.

## Publication candidate

This is a rebuilt candidate from the existing source, which contains newer call-monitor changes than the user-tested installation. The prior pass does not establish this binary's full voice acceptance. Packaging validation is reported separately in SIGNING_REPORT.md. No new recordings or private conversations are included.

## Not established

- Another Mac, clean quarantined GitHub download, or every macOS 15+ version.
- Intel support (not targeted), English Muse interface compatibility.
- Quantitative wake success/false-trigger rates, latency, CPU/energy or battery-life claims.
- Long-duration background stability, physical power threshold crossings, headset/Continuity switching, sleep recovery or login acceptance.
- Apple notarization, Developer ID trust or automatic Gatekeeper acceptance.

The first release should be marked **pre-release**, with the above limits, until the candidate is accepted. No core functionality was changed during publication preparation.
