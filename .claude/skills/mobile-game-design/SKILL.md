---
name: mobile-game-design
description: "Use when designing or changing Pulse Pop game modes, progression, rewards, session length, retention loops or onboarding. Keeps new ideas consistent with docs/GAMEPLAY_RULES.md and the offline-first, no-dark-patterns design."
---

# Mobile game design for Pulse Pop

Product: portrait, one-thumb, offline puzzle. Tap a cell, four rays pull stones in, groups of 3+ pop, echoes
chain. Modes today:
Classic, Daily Pulse (seed from UTC day), Time Attack (60 s), Endless, 50 Challenges. Source of truth for
rules:
`docs/GAMEPLAY_RULES.md`; roadmap `docs/ROADMAP.md`; competitors `docs/COMPETITOR_ANALYSIS.md`.

## Principles
1. Session length 2 to 4 minutes (14 pulses). A round must be finishable on a bus; Endless/Time Attack are the
   opt-in long forms.
2. Skill over luck: spawns use the seeded RNG and the fairness rule (a spawn is skipped if it would strand the
   player). Any new
   random element must be seeded and replayable.
3. Never colour-only information: every colour has its own shape. New stone types need a shape/icon and a
   reduced-effects variant.
4. Feedback hierarchy: pop sound + particles for chain level, bigger effects for chain 3+, perfect clear. Keep
   haptics short and
   respect the user setting.
5. Meta layer (coins, cosmetics, achievements, quests in `scripts/systems/progression.gd`) is cosmetic only:
   no pay-to-win, no
   energy/lives gates, no timers that punish offline play.
6. Offline first: nothing in the core loop may need a network. Online boards, cloud save and ads are optional
   adapters.

## Adding a mode or mechanic
- Describe it in `docs/GAMEPLAY_RULES.md` (rules table row, formula, edge cases) before coding.
- Implement as configuration of `PulseGame` (`setup(seed, cfg)`) where possible rather than a branch in
  `apply_pulse`.
- Add a bot-driven simulation in tests (`PulseBots`) and a determinism test: same seed and taps give the same
  events and score.
- Decide the reward in coins and achievements; check `scripts/data/achievements.gd` for overlap.
- Update tutorial text only if the first-run flow (`scripts/data/tutorial.gd`) is affected.

## Retention without manipulation
- Daily Pulse is the daily hook; the streak reward uses an effective day that never moves backwards
  (`progression.gd`).
- Reward ads only when the player asked for them; interstitials only via `AdPolicy` (off by default, never in
  the first 4 rounds,
  240 s minimum gap, max 3 per session, never for `remove_ads`).
- No fake urgency, no loss-aversion countdowns, no purchasable currency (coins are earned only, see
  docs/KNOWN_LIMITATIONS.md).

## Evidence rules
Balance statements must cite a simulation or a playtest. Current tuning came from automated bots only; say so.
Hand over numbers
with the command that produced them (see `puzzle-game-balancing`).
