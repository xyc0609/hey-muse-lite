# Build and verification

Run `bash Scripts/bootstrap-dependencies.sh` then `bash Scripts/build.sh` on Apple Silicon. The default cache is .release-cache/, build directory .build-work/, output dist/. Override HEYMUSE_DEPENDENCY_CACHE, HEYMUSE_BUILD_ROOT and HEYMUSE_OUTPUT_DIR as needed. Dependency archives are checksum-pinned; binary libraries/models are deliberately excluded from Git history and are embedded in the resulting app.

The release configuration uses CPU keyword inference with one thread. AVAudioConverter adapts the hardware format to 16 kHz mono. The listener removes its input tap, stops/resets the engine, drains queued inference, and destroys model resources when paused. Call initiation waits for three CoreAudio readings showing this process is no longer using input. Background call checks inspect native controls/HAL activity; a stable-idle gate prevents a single uncertain reading from reopening the microphone.

Use `bash Scripts/verify-release.sh APP REPORT.md` for separate signature, hardened-runtime, ticket and Gatekeeper checks. Ad-hoc integrity may pass while ticket and Gatekeeper trust do not. No notary credentials or security overrides are used.

Builds stage in a temporary directory and package sealed ZIP/DMG files before copying into synced folders. This avoids Finder metadata invalidating a bare signed bundle. Do not run the app from its build directory. An actual installer transfer/launch test on another Mac is still required.
