# Release checklist

Status legend: [x] done, [ ] open, [!] needs the owner.

- [x] Unit, simulation, UI smoke, lint and secret scan pass in the container (`docs/TEST_REPORT.md`, commit id inside)
- [x] Android debug APK builds with targetSdk 36 (2026-12-14, not run on a device)
- [ ] Privacy text in the game and the store forms updated if any ad, analytics or online feature is switched on [!]
- [ ] Supabase: apply migrations 0001 to 0006 to the publisher's own project, deploy both functions, test the online page against it [!]
- [ ] Ads and purchases: add store plugins, connect the client to `verify-purchase`, then replace the inert providers [!]
- [ ] Human playtest on at least 3 devices (small phone, large phone, tablet)
- [ ] Performance check on a low-end Android device (60 FPS goal, battery)
- [ ] Android: install Godot export templates and Android SDK, create keystore [!], run `android-release.yml` (untested), test AAB on a device
- [ ] iOS: Apple Developer account [!], bundle id, signing, macOS runner, TestFlight build
- [ ] Final bundle id (`com.pulsepop.game` is a placeholder; check availability in both stores) [!]
- [ ] Store texts (`docs/STORE_LISTING.md`) reviewed [!]
- [ ] Screenshots (≥ 4 per store) and feature graphic, captured on real devices
- [ ] Privacy policy URL hosted [!]; Google Data Safety form (no data collected in v0.1.0); Apple privacy labels (no data collected)
- [ ] Age rating questionnaires [!]
- [ ] Support contact set in the app (Support screen) and in the stores [!]
- [ ] Decide monetisation [!]. If ads or IAP are added: official plugins, store-side purchase validation, update privacy docs
- [ ] Choose a licence for the repository [!] (none set yet; all rights reserved by default)
- [ ] Tag release and publish **only with the owner's explicit approval**
