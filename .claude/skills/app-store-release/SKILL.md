---
name: app-store-release
description: "Use when preparing a Pulse Pop release for Google Play or the Apple App Store - versioning, signed AAB/APK export, CI release workflows, store listing assets, privacy/data-safety answers and the pre-release checklist."
---

# Releasing Pulse Pop

Files: `export_presets.cfg` (presets "Android" = signed AAB, "Android APK" = sideload APK, "iOS"),
`tools/android_setup.sh`,
`docs/ANDROID_BUILD.md`, `.github/workflows/{test,android-release,ios-release}.yml`,
`docs/RELEASE_CHECKLIST.md`,
`docs/STORE_LISTING.md`, `docs/PRIVACY_POLICY.md`, `docs/VERSIONING.md` (if present), `CHANGELOG.md`.

## Versioning
- Android: `version/code` (monotonic integer, never reused) and `version/name` in preset "Android" and
  "Android APK" (keep them equal).
  iOS: `application/short_version` and `application/version`. Tag `vX.Y.Z` triggers the Android release
workflow.
- Bump all of them together, update `CHANGELOG.md`, commit, then tag. Do not tag with failing tests.

## Pre-release gate (all must be true, with evidence)
1. `tools/run_all_tests.sh` exit 0 on the release commit; `tools/security_check.sh` clean;
   `docs/TEST_REPORT.md` shows that commit.
2. Debug APK installed and played on at least one real phone (never done yet; mark as NOT VERIFIED if
   skipped).
3. Release AAB built by CI from the tag, signed with the upload key; `jarsigner -verify` ok;
   `aapt2 dump badging` (APK) or `bundletool dump manifest` shows package `com.pulsepop.game`, minSdk 24,
targetSdk 34 (raise
   to the level Play requires at release time), permission VIBRATE only, ABIs arm64-v8a and armeabi-v7a.
4. Store texts match what the game does: offline, no data collected, no ads or purchases unless implemented
   (docs/STORE_LISTING.md).
5. Privacy policy URL live (docs/PRIVACY_POLICY.md must be hosted), data-safety form: no data collected / no
   data shared while the
   game stays offline and `INTERNET` is not requested.

## Google Play
- New personal accounts need a closed test (12 testers, 14 days) before production; plan for it. Use Play App
  Signing; upload the AAB
  signed with the upload key (secrets in GitHub, offline backup of the keystore).
- Required assets: 512x512 icon (`assets/icons/icon_512.png`), 1024x500 feature graphic, 2+ phone screenshots
  (`tests/shots.tscn` can
  generate raw captures; framing and localisation are manual), short (80) and full (4000) descriptions,
content rating questionnaire,
  target audience, ads declaration (none), data safety.
- 64-bit: arm64-v8a is included. Godot 4.5 requires `Android 24+`; `targetSdk` must meet the current Play
  policy.

## Apple App Store
- Needs macOS runner, Apple Developer Program membership, app id `com.pulsepop.game`, distribution
  certificate, provisioning
  profile, Team ID. The iOS workflow is UNTESTED; secrets are listed in its header. Icons 1024x1024 without
alpha, privacy nutrition
  label, age rating questionnaire, review notes.

## Never
Commit signing material; claim a build is store-ready without the checklist evidence; publish or upload to a
store console on
your own initiative (the owner does that); reuse a `version/code`.
