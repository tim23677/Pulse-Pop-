# Setup guide

## Local development
1. Install Godot 4.5 (stable, standard build, not .NET) and `pip install "gdtoolkit>=4,<5"`.
   In Claude Code cloud sessions the SessionStart hook does this.
2. `godot --headless --path . --import` once, then open the project in the editor or run `godot --path .`.
3. `tools/run_all_tests.sh` runs import, unit and simulation tests, the UI smoke test and the linter and writes docs/TEST_REPORT.md.
   `PULSE_SIM_GAMES=10000` runs the long simulation. `tools/security_check.sh` scans for secrets.

## Android build (not run in this repository)
Needs the Android SDK with build tools, a JDK 17, Godot export templates for 4.5, and a release keystore you create yourself.
Set the repository secrets ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_USER and ANDROID_KEYSTORE_PASSWORD (see
.github/workflows/android-release.yml). Replace `com.pulsepop.game` with your own package name in export_presets.cfg first.
Never commit a keystore.

## iOS build (not run in this repository)
Needs a Mac runner, Xcode, an Apple developer account, a bundle id, a signing certificate and a provisioning profile.
Without them an iOS export is unsigned and must not be described as a release build.

## Supabase (optional)
1. Create your own Supabase project. Apply backend/supabase/migrations/0001_init.sql.
2. Enable anonymous sign-ins in Authentication if guest accounts should work.
3. Put the project URL and the public anon key into `user://online_config.json` on the device as `{"url": "...", "anon_key": "..."}`.
   The anon key is public by design. The service role key must never be put into the game or this repository.
4. Leaderboards stay empty until you add a server component that replays `tap_log` with the game rules and marks rows verified.
   That component does not exist yet.
