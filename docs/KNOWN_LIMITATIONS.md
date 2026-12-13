# Known limitations

Status labels used in all documents: IMPLEMENTED (code exists), TESTED (an automated test in this repository runs it and passed on the
commit named in docs/TEST_REPORT.md), VERIFIED (confirmed on a real device or service), BLOCKED (needs something that is not available
here), NOT IMPLEMENTED. IMPLEMENTED does not imply TESTED, and TESTED does not imply VERIFIED.

Nothing in this project is VERIFIED on a real device. All checks ran headless in a Linux container.

## Platform and release
- Android export: BLOCKED. This container has no Android SDK and no Godot export templates. The preset and the release workflow
  exist but were never run. The application id `com.pulsepop.game` is a placeholder until the publisher decides on one.
- iOS export: BLOCKED. It needs macOS, Xcode, an Apple developer team and signing material. No iOS build was made and none is claimed signed.
- Store listing texts are drafts. Screenshots in the store sense (device frames, localized) were not produced.
- Haptics, audio output and touch handling were never tried on a device.

## Online features
- Supabase: IMPLEMENTED as SQL migration, client service and merge logic, TESTED against a mock transport only. Nothing was deployed.
  There is no user interface for sign-in, cloud sync or online leaderboards yet.
- Server-side score verification (replaying `tap_log`) is NOT IMPLEMENTED. The migration therefore gives clients no way to write scores,
  and the leaderboard view only returns rows marked verified. Without that component the online leaderboards stay empty.
  The in-game leaderboard screen shows local scores only.
- Account deletion exists as a SQL function but has no button in the game.

## Monetization
- No ad SDK and no store billing plugin is present. Rewarded ads and purchases are adapters with a test provider. With the default
  providers nothing can be watched or bought. Server-side receipt verification is NOT IMPLEMENTED. The ad policy is off by default.
- Shop screen only shows what exists. Coins are earned in play and cannot be bought.

## Gameplay and content
- Challenges: 44 of 50 have a stored reference solution that a test replays. The remaining ones are listed in docs/FINAL_AUDIT.md.
- Balance numbers come from bot simulations. No human playtest happened.
- The special stone frequency, strength and first appearance are configurable in the rules config (`special_rate`, `special_weights`,
  `special_after`, `bomb_radius`) but there is no settings screen for them.
- Quests, daily reward, season track and profile frames exist as logic and tests. Their screens are not built.

## Analytics
- The analytics buffer enforces consent and an allow-list, TESTED. No endpoint exists and no consent switch is shown in the settings,
  so the game sends nothing and records nothing.
