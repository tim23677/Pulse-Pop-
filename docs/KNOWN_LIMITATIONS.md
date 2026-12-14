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

## Online features
- Supabase: SQL migrations 0001 and 0002, the Edge Function `submit-score` and the client service are IMPLEMENTED and TESTED locally
  (local Postgres, mock transport). Nothing is deployed.
- The game has no sign-in, cloud sync, score submission, online leaderboard or account deletion screen: NOT IMPLEMENTED. The client
  also has no real HTTP transport.
- Score verification replays taps. It cannot prove that a human played, cannot check the Time Attack clock (such runs are stored
  unverified) and cannot stop seed retries outside Daily.

## Monetization, analytics
- No ad SDK and no store billing plugin. Adapters and test providers only; with the defaults nothing can be watched or bought.
  Server-side receipt verification is NOT IMPLEMENTED.
- Coins are earned in play and cannot be bought. The "shop" screen is a note only; cosmetics are bought under "Looks".
- The analytics buffer is TESTED; there is no endpoint and no consent screen, so nothing is recorded or sent.

## Gameplay and content
- No weekly, monthly or seasonal events, no boss events, no limited modes, no cosmetic purchase history.
- No new challenges or bosses in this round; all challenges are open from the start.
- Balance rests on automated players only. No human playtest.
- About 0.7 % of Classic start boards have no pulse that pops at once (measured over 3000 seeds).
- The hint looks one pulse ahead only. The move preview shows the first pop, not echo chains.
- A saved round keeps no undo history. If the system kills a Time Attack round without a pause signal, the clock is restored from
  the last pulse.
- Only one round besides the Daily round can be saved at a time.
- German texts were not reviewed by a second native speaker.
