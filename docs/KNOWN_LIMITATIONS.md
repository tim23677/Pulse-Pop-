# Known limitations

Status labels used in all documents: IMPLEMENTED (code exists), TESTED (an automated test in this repository runs it and passed),
VERIFIED (confirmed on a real device or service), BLOCKED (needs something that is not available here), NOT IMPLEMENTED.
IMPLEMENTED does not imply TESTED, and TESTED does not imply VERIFIED.

Nothing in this project is VERIFIED on a real device. All checks ran headless or under a virtual display in a Linux container.

## Platform and release
- Android: a debug APK was built (targetSdk 36, 16 KB aligned, only VIBRATE). It was not installed on any device. No release
  build with a real upload key exists; the release workflow has never run.
- iOS: BLOCKED. Needs macOS, Xcode and an Apple developer account. No build was made.
- Application id `com.pulsepop.game` is a placeholder until the publisher decides.
- Store texts are drafts. No store screenshots from real devices, no published privacy or support page.
- Haptics, audio output, touch, safe areas and frame rate were never tried on a device.

## Performance
Measured headless on a two-core Linux container, not on a phone:
- Writing the save file takes about 5 ms (36 KB, five long replays), so it is still written after every move.
- Building all sounds and the music at start takes about 180 ms. No precomputed audio files are shipped.
- Creating the particles for 49 cleared stones takes about 1.5 ms, eight score labels about 4 ms. Nothing is pooled.
  Rendering cost and frame rate were not measured.

## Online features
- Supabase: migrations 0001 to 0006, the Edge Functions `submit-score` and `verify-purchase`, the client (guest sign-in,
  cloud sync, submission, leaderboards, display name, e-mail recovery, account deletion) and the online page are IMPLEMENTED and TESTED locally (local Postgres, mocks, a stub server).
  Nothing is deployed and nothing ran against a real Supabase project.
- The online page is hidden unless an operator places `user://online_config.json` on the device. Android INTERNET is off, the
  in-game privacy text describes an offline game, and there is no release configuration.
- E-mail recovery needs e-mail templates and SMTP on the real project (docs/BACKEND_SETUP.md). Display names have a format
  check, unique default names, a word filter and player reports. The filter is a first barrier only; the publisher has to
  review `name_reports`, nothing is hidden automatically. The online features have no age check.
- Score verification replays taps. It cannot prove that a human played, cannot check the Time Attack clock (such runs are not
  offered). Ranked rounds need a single-use seed from the server, but the rules are public, so searching a seed offline
  stays possible, and a restart gets a new seed (30 per hour). A round started without a fetched seed cannot be submitted.
  Migrations, the functions and the game have to be deployed together.

## Monetization, analytics
- No ad SDK and no store billing plugin. Adapters and test providers only; with the defaults nothing can be watched or bought.
  The server records purchases only after a store verifier confirms them. Verifiers for Google Play and Apple exist and are
  tested against fake responses only; the game is not yet connected to them, and Google purchases are not acknowledged.
- The season pass track is IMPLEMENTED and TESTED but the pass cannot be bought. "Remove ads" has no effect to remove.
- A store restore after a guest reinstall would be refused: the purchase stays bound to the old account. Moving it needs a
  store-verified restore rule. Very large Apple receipts may exceed the 16 KiB body limit (suspected, not tested).
- Coins are earned in play and cannot be bought. Cosmetics are bought under "Looks".
- The analytics buffer is TESTED; there is no endpoint and no consent screen, so nothing is recorded or sent.

## Gameplay and content
- Events are derived from the device date. A clock set forward shows future events. Each pays once. Seasonal events and first boss
  wins give an exclusive look.
- All 60 challenges are open from the start. Chapters 5 and 6 are clearly harder: a one-move-ahead bot wins 2 of 10 in each
  (chapter 1: 10, 2: 9, 3: 6, 4: 7). Every level has a replayed reference solution.
- Balance rests on automated players only. No human playtest.
- About 0.7 % of Classic start boards have no pulse that pops at once (measured over 3000 seeds).
- The hint looks one pulse ahead only. The optional chain preview shows every chain step up
  to the moment new stones appear; what the new stones do cannot be known in advance.
- A saved round keeps no undo history. If the system kills a Time Attack round without a pause signal, the clock is restored from
  the last pulse.
- Only one round besides the Daily round can be saved at a time.
- German texts were not reviewed by a second native speaker. The long help and privacy texts are unchanged.
