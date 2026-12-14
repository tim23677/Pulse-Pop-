# Changelog

## 0.1.0 (unreleased)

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
