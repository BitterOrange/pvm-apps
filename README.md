# pvm-apps

Official signed PVM app plugin index (`index.json` + `index.json.sig`).

## Official Plugins

- [`BitterOrange/pvm-app-claude-code`](https://github.com/BitterOrange/pvm-app-claude-code) (`claude-code`)
- [`BitterOrange/pvm-app-claude-desktop`](https://github.com/BitterOrange/pvm-app-claude-desktop) (`claude-desktop`)
- [`BitterOrange/pvm-app-codex`](https://github.com/BitterOrange/pvm-app-codex) (`codex`)

## Trust & Verification

- Each plugin release artifact (`.pvmapp` and `manifest.json`) is attested via GitHub Actions OIDC (`actions/attest-build-provenance@v2`) and verified with `gh attestation verify` before aggregation.
- `index.json` is signed with the pinned OpenSSH ECDSA P-384 key (`signing-key.pub`, namespace `pvm-app-index@v1`, fingerprint `SHA256:Z3HUI0D1YUwiVvCMDedn80FjovmbhvsYJMXRfNpEGc4`).
- `pvm` embeds `signing-key.pub` and verifies `index.json.sig` + per-package SHA-256 on every sync and plugin install.
