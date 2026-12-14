---
name: mobile-security
description: "Use when touching saves, purchases, ads, analytics, online features, signing keys, CI secrets or anything that handles player data or trust in Pulse Pop. Threat model for an offline-first Godot mobile game, what the client can and cannot be trusted with, and the secret-handling rules."
---

# Mobile security for Pulse Pop

Reference: docs/SECURITY_REVIEW.md (status table), docs/KNOWN_LIMITATIONS.md, `tools/security_check.sh`.

## Trust model
- The client belongs to the player. Anything stored on the device (`user://pulse_pop_save.dat`) can be edited;
  the SHA-256 line
  only detects accidental damage. Never treat local state as proof of purchase, score or time.
- Authority lives on a server you control: purchase verification, score verification (replay of the tap log
  with
  `PulseGame.replay()` rules), server time for Daily Pulse boards. None of these exist yet (NOT IMPLEMENTED);
do not describe them as done.
- The game makes no network calls today. Any change that adds one needs: user-visible consent text, privacy
  text update
  (docs/PRIVACY_POLICY.md and the in-game text), data-safety answers for the stores, and a test with a mock
transport.

## Secrets
- Never commit: keystores (`*.keystore`, `*.jks`), `*.p12`, `*.p8`, `*.mobileprovision`, `.env`, Supabase
  `service_role` key, API keys.
  `.gitignore` covers file types; `tools/security_check.sh` scans tracked files for private keys, AWS/GitHub
tokens, JWT-like strings,
  `service_role`, tracked key files, and `|| true` in workflows. Run it before every commit; fix findings,
never edit the script to hide them.
- Only the public anon/publishable Supabase key may exist on a device, and it goes into
  `user://online_config.json` written by the
  operator, not into the repo or `project.godot`.
- Release signing material lives in GitHub Actions secrets (`ANDROID_KEYSTORE_BASE64`,
  `ANDROID_KEYSTORE_USER`,
  `ANDROID_KEYSTORE_PASSWORD`; iOS secrets in `ios-release.yml`). Workflows must check presence without
echoing values and decode keystores to
  `$RUNNER_TEMP`. Never `set -x` around secret use; never put secrets in `export_presets.cfg` (use
`GODOT_ANDROID_KEYSTORE_RELEASE_*`).
- Back up the upload keystore offline; losing it blocks updates (use Play App Signing). A debug keystore from
  `tools/android_setup.sh` is
  never used for a store build.

## Code rules
1. Parse and sanitise all loaded data (ranges, ids, lengths). Unknown newer save format goes to `.future`,
   never overwritten.
2. Entitlements are granted only from a verification result (`PurchaseService`: same product and transaction
   id, applied once).
   A UI flag must never grant anything.
3. Rewarded ads grant only after a completed view with an unused token. `AdPolicy` stays off by default.
4. `OnlineService` talks only through a `Transport`; tests use a mock; it never sends the service role key (a
   test asserts this).
5. Analytics: consent gate, allow-listed events/properties, bounded buffer, no identifiers. Do not add
   free-form properties.
6. Android: only the VIBRATE permission; `user_data_backup/allow=false`; no `INTERNET` until an online feature
   ships (then also
   add network_security_config with cleartext disabled and re-run the data-safety review).
7. No `OS.execute`, no loading `.pck`/GDExtensions/scripts from `user://` or the network (remote code
   execution).
8. Logs must not contain tokens, emails or save contents.

## Review checklist for a diff
Secrets scan clean; new network or storage use documented; permissions diff in the exported manifest
(`aapt2 dump badging <apk>`); dependency/plugin provenance (official sources only); tests added for the
failure path;
SECURITY_REVIEW.md row updated with TESTED/NOT IMPLEMENTED wording.
