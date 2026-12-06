# Resume maintenance

Read AGENTS.md, PROJECT_PLAN.md, PROGRESS.md and docs/VALIDATION.md. Continue the existing repository and use Git history for versions.

Current source: v1.0.1-dev build 8. Enabling voice wake must never start or prewarm Muse. Only the wake handler may invoke CallEngine.start. Preserve adaptive readiness and the fallback, capture release, cancellation, call guards, exit recovery and power policy.

Artifacts: dist/candidate/Hey-Muse-Lite-v1.0.1-dev-arm64.dmg and matching checksums; dist/ is ignored. Do not rebuild/reinstall solely to collect evidence or repeatedly renew permissions. Preserve actual validation limits and the user's existing installation/settings.
