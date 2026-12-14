---
name: puzzle-game-balancing
description: "Use when tuning Pulse Pop numbers (board fill, colours, range, spawns, special stone rates, scoring, Time Attack bonuses, challenge goals) or when judging difficulty. Uses the bot simulations in scripts/gameplay/bots.gd, tests/tune.gd and tools/solve_challenges.gd."
---

# Balancing Pulse Pop

Defaults (docs/GAMEPLAY_RULES.md): 7x7, 26 start stones, 4 to 6 colours, range 4, 3 spawns, 14 pulses,
`special_rate` 8 %,
`special_after` 2, bomb radius 1. Score per group `10 * n * (n-2) * chain`; chain 2-3 refunds 1 pulse, 4+
refunds 2; clear +500.
History worth remembering: range 3 / 2 spawns / 5 colours produced 74 % stuck games; the change to range 4, 3
spawns, 26 stones
plus the spawn fairness rule gave 0 stuck endings in 10,000 random games.

## Tools
- `PulseBots` (`scripts/gameplay/bots.gd`): `play_random(seed, cfg)`, `play_greedy(seed, cfg)`, beam search
  used by the solver.
- `godot --headless --path . -s tests/tune.gd` prints greedy vs random averages, pulses used and chain
  histogram per config.
  Edit the config list in the script; do not commit exploratory configs as the new default without the steps
below.
- `godot --headless --path . -s tools/solve_challenges.gd -- 40` re-solves challenges (width 40; pass `-- 80
  7,13` to widen for
  specific ids) and rewrites `scripts/data/challenge_solutions.gd`. Unsolved ids are listed in
docs/KNOWN_LIMITATIONS.md.
- `PULSE_SIM_GAMES=10000 godot --headless --path . -s tests/run_tests.gd` for bigger random runs.
  `tools/bench.gd` for cost.

## Method
1. State the hypothesis and the metric: stuck-rate, average pulses used, share of games reaching chain 3/4/5,
   greedy-vs-random
   score gap (skill expression), time-to-first-chain, challenge solvability.
2. Change one parameter at a time, run at least 1000 seeded games per config, record seeds so results are
   reproducible.
3. Guard rails (must hold after any change): stuck endings 0 in 10,000 random games; starting boards never
   contain a ready group;
   greedy beats random clearly (skill matters); chain 4+ is possible but rare (not in the majority of games);
a daily seed gives the
   same board on every platform.
4. Bots are not humans. Say so in every report; propose a playtest plan (5 to 10 players, first-session clear
   rate, rounds per
   session, quit points) instead of claiming "fun".
5. Time Attack: check the clock cap (90 s) cannot be farmed; bonuses are in `time_bonus.gd` (chain 2 +1, 3 +2,
   4 +3, 5+ +5, perfect +5).
6. Endless: colours rise 4 to 6 (+1 per 12 pulses), spawns 3 to 5 (+1 per 20 pulses); verify it still ends via
   the fairness rule.
7. Challenges: three stars at >= 50 % / >= 25 % pulses left; after any rule or RNG change re-solve and let
   `suite_challenges.gd` replay every stored solution.

## Changing a number is a rules change
Any change to board generation, RNG order, spawn rule, scoring or echo order alters outcomes for the same
seed. That invalidates
stored tap logs in `challenge_solutions.gd`, Daily Pulse comparability across app versions and any future
server replay. Bump the
documented rules version, update docs/GAMEPLAY_RULES.md, re-solve, run `tools/run_all_tests.sh`.
