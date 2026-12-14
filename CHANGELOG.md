# Changelog

## 0.1.0 (unreleased)

### Duel, sharing and more
- Duel codes: play a friend's board and try to beat the score; duel rounds set no records.
- Sharing with result picture (Android), optional daily reminder (Android, off by default), store rating request.
- Optional crash reports after consent (server function and table, not deployed), statistics events connected,
  interstitial placement between rounds (off).
- Spanish and French translations (not reviewed by native speakers).

### Fixes, security and interface work
- Fixed six rule, save and replay errors found in review.
- Ranked rounds use a single-use seed from the server, one shared token renewal, unique names with word filter and reports.
- Store verification for Google Play and Apple (server side), consent with age question before ads or analytics.
- Code split into pages and game parts, asynchronous ad and purchase calls, capped save lists, splash skippable.
- Drawn stars and check marks, challenge map with unlocking, progress page, scrolling pause and result views,
  day change time in the menu, separate music loop for rounds.

### 2026-12-14
- Fixed: progress loss with newer or damaged save files, Daily retries, restart after resume, Time Attack undo exploit, Android back
  quitting the app, unreadable profile and score rows, oversized particles, undo keeping colour-goal progress, and the CI security check.
- Added: move preview, dead-tap mark, saving after every pulse, Zen "finish round", server-side score verification (not deployed).
- Android target API 36.
- Added: weekly and boss events, a sixth challenge chapter (60 levels), goal progress, stage banners, purchase history, and the
  client side of the optional online layer (hidden unless configured).

- Deterministic rules core with seeded RNG, echo chain reactions, fairness rule for spawns.
- Modes: Classic, Daily Pulse, Time Attack, Endless, 50 Challenges.
- Progression: XP/levels, 32 achievements, daily streaks, statistics, local scores.
- Cosmetics: 6 colour themes, 3 pulse effects (level-gated, no gameplay effect).
- Synthesised sound effects and music, vibration, reduced-effects mode.
- Unit, simulation and UI smoke tests; GitHub Actions test workflow.

### Earlier additions
- Chain preview (setting, off by default), own sound and effect for each of the 11 special stones.
- Combo mastery with five ranks, extended profile statistics, progress bars for achievements.
- Seasonal events (winter, spring, summer, autumn) with exclusive looks, boss trophies, level-up message.
- Replay with pause, step and speed. Season pass track (not purchasable yet), automatic payout at season end.
- Display names and e-mail account recovery (online only), server-side purchase records with a pluggable store check.
- Special stones: bomb, row and column bolt, multiplier, chameleon, magnet, with drawing, sounds and tests; configurable rate, weights, first appearance and bomb radius.
- Undo, hint, resume of an interrupted round, protection against input during animations.
- Time Attack time bonuses.
- Interactive tutorial and rules screen.
- Save format v2 with checksum, backup, migration from v1, sanitising.
- Inventory with coins, expanded cosmetics catalogue with rarities, purchase confirmation.
- Quests, daily reward with streak freeze, seasons (logic and tests, screens still to do).
- Challenge reference solutions found by beam search and replayed by a test; unsolvable colour goal fixed; two chain goals eased.
- Optional service layer: ad policy, rewarded ads, purchases, analytics buffer, cloud save merge, online service, SQL migration.
- CI without error suppression, test report with timestamp and commit id, secret scan, lint rules in gdlintrc.
- Bug fix: cloning a game dropped the tap log.

### First playable version
First playable version: 7x7 board, pulse and chain rules, five modes, 50 challenges, achievements, local scores, procedural audio.
