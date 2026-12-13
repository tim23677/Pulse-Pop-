# Continuation notes

Branch: `claude/great-lovelace-c4uynx` (also fast-forwarded to `main` once, at 4a038cc; later work is only on the branch).
Run `tools/run_all_tests.sh` for the full local check (writes docs/TEST_REPORT.md with timestamp and commit id) and
`tools/security_check.sh` for the secret scan. Godot 4.5 and gdtoolkit are installed by the SessionStart hook.

## Done and tested (see docs/TEST_REPORT.md for the last run)
- Rules core with 5 special stones, undo, serialisation, replay, preview, hint (tests/suite_specials.gd).
- Save format v2: checksum, atomic write, backup, quarantine of corrupt files, migration from v1, sanitising (tests/suite_save.gd).
- Inventory (coins, ownership, equipment), progression (quests, daily reward with streak freeze and clock-rollback guard, seasons).
- UI: special stone rendering, undo, hint, resume of an interrupted round, double-tap guard, Time Attack bonuses, tutorial, help screen,
  cosmetics page with purchase confirmation. UI smoke test drives these paths.
- CI without error suppression; lint passes with the rules in gdlintrc.

## Open work, in the user's priority order
- P1: challenge validation by solver (tools/solve_challenges.gd, PulseBots.search); balancing pass; effects polish; settings for
  special stone frequency (cfg keys exist: special_rate, special_after, special_weights, bomb_radius).
- P2: screens for quests, daily reward, season track, profile frames; achievement rewards display; level-up animation.
- P3: Supabase (schema, RLS, Edge Function that replays tap_log, client service with mockable transport). Nothing deployed.
- P4: ads and IAP adapters with null providers and tests. No SDK present, so real providers are BLOCKED.
- P5: Android export (no SDK and no export templates in this container), iOS, store assets, analytics with consent.
- Final documents listed in the task (FINAL_AUDIT, KNOWN_LIMITATIONS, PERFORMANCE_REPORT, SETUP_GUIDE, docs/CHANGELOG).

## Known limits of the verification so far
- Only headless Godot runs and software-rendered screenshots. No device, no audio playback check, no haptics, no performance numbers.
- Android and iOS exports were never run.
