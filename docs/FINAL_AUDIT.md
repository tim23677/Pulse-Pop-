> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Final audit

Status labels: IMPLEMENTED / TESTED / VERIFIED / BLOCKED / NOT IMPLEMENTED (definitions in docs/KNOWN_LIMITATIONS.md).
"TESTED" means an automated test in this repository covers it and passed in the run recorded in docs/TEST_REPORT.md (commit id and
timestamp inside). Nothing is VERIFIED on a device or against a live service.

## Priority 0, stability
| Item | Status |
|---|---|
| Rules core, determinism, replay, clone, serialisation | IMPLEMENTED, TESTED (10,000 simulated random games, invariants checked, state round trip through JSON) |
| Save v2: checksum, atomic write, backup, quarantine, migration from v1, sanitising | IMPLEMENTED, TESTED |
| CI: no error suppression, test report with commit id, secret scan | IMPLEMENTED. The workflow itself has not run on GitHub from this session, so it is not TESTED there |
| Lint | IMPLEMENTED, TESTED (gdlint passes with the rules in gdlintrc; three rules are disabled on purpose: max-returns, max-public-methods, class-definitions-order) |
| Input during animation, double tap | IMPLEMENTED, TESTED in the UI smoke test |
| Security review | IMPLEMENTED (docs/SECURITY_REVIEW.md, self-review) |

## Priority 1, gameplay
| Item | Status |
|---|---|
| Undo, hint, resume of an interrupted round | IMPLEMENTED, TESTED |
| Five special stone kinds (bomb, row bolt, column bolt as one family, multiplier, chameleon, magnet) with drawing, sound, rules and tests | IMPLEMENTED, TESTED. Drawing checked on one software-rendered screenshot only |
| Special stone frequency and strength configurable | IMPLEMENTED in the rules config, TESTED. No settings screen |
| In-game explanation of special stones | IMPLEMENTED (tutorial step and rules screen) |
| Interactive, skippable, replayable tutorial; rules screen | IMPLEMENTED, TESTED (scripted taps through the real screen) |
| Daily Pulse reproducible | IMPLEMENTED, TESTED (seed from the day number) |
| Time Attack time bonuses | IMPLEMENTED, TESTED |
| 50 challenges validated | IMPLEMENTED, TESTED. Each has a stored tap log that a test replays on the real rules and that meets the goal. Two chain goals (32, 42) were eased from 4 to 3 and one colour goal (28) was corrected because the target colour was not in play. Solutions come from a beam search, so this shows solvability, not that the difficulty curve is good |
| Balance | IMPLEMENTED from bot simulation only. No human playtest |
| Audio for specials, rate limit | IMPLEMENTED. Audio output never listened to on a device. Haptics NOT VERIFIED |
| Effects architecture, low-effects mode | IMPLEMENTED (existing setting disables glow, particles, shake) |

## Priority 2, progression
| Item | Status |
|---|---|
| XP and levels | IMPLEMENTED, TESTED |
| Achievements with coin rewards and progress helper | IMPLEMENTED, TESTED partly (unlock logic). Progress bars on the trophy screen NOT IMPLEMENTED |
| Daily reward, streak, freeze, clock rollback guard | IMPLEMENTED, TESTED, screen exists |
| Daily and weekly quests | IMPLEMENTED, TESTED, screen exists |
| Seasons, 30 tiers, cosmetic rewards, no pay-to-win | IMPLEMENTED, TESTED, claim screen exists. Season pass purchase NOT IMPLEMENTED |
| Profile frames, cosmetics catalogue with rarities, preview | Catalogue IMPLEMENTED, TESTED. Preview NOT IMPLEMENTED. Frames and some skins, backgrounds and particles are catalogue entries without a visible effect in the game yet |
| Inventory, purchase confirmation, restore | IMPLEMENTED, TESTED (two-tap confirmation in the UI, coin purchase logic tested) |

## Priority 3, online
SQL migration with row level security and compare-and-set save: IMPLEMENTED, not run against a database.
Client service, merge logic, mock transport tests: IMPLEMENTED, TESTED against the mock only.
Accounts and sign-in screens, leaderboard screens: NOT IMPLEMENTED. HTTP transport: NOT IMPLEMENTED.
Server-side score verification: NOT IMPLEMENTED. Supabase deployment: BLOCKED (needs the publisher's project).

## Priority 4, monetisation
Ad policy, rewarded ad gate, purchase gate with server verification callback: IMPLEMENTED, TESTED with test providers.
Real ad SDK, store billing plugin, receipt verification server: BLOCKED / NOT IMPLEMENTED. Nothing can be shown or bought.

## Priority 5, release
Android export: BLOCKED. iOS export: BLOCKED. Store texts English and German: drafts, IMPLEMENTED. Store screenshots: NOT IMPLEMENTED.
Analytics with consent and offline buffer: IMPLEMENTED, TESTED as a library, not connected to the game.
Privacy text in the game matches the current behaviour (offline, nothing collected).
Performance report: engine numbers only (docs/PERFORMANCE_REPORT.md).

## Bugs found and fixed during this work
- Cloning a game dropped its tap log, which made solver output unusable (found when the replay test failed for 49 of 50 challenges).
- Challenge 28 asked for stones of a colour that never appears.
- Magnet moves carried a position in a field the board view converted with bool(); changed to a presence check.
- Level label in the menu wrapped letter by letter after the menu row grew.
- An older test assumed a damaged save falls back to defaults; with a backup it now restores from the backup (test updated for the new behaviour).
- A test that capped solution length by the starting pulse budget ignored pulse refunds. The check was replaced by a correct one (taps must be legal while the game is running).
