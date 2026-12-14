---
name: puzzle-game-balancing
description: Balance Pulse Pop with bot simulations: pulse budget, spawn rate, special stone rates, challenge difficulty, Time Attack bonuses. Use when changing numbers.
---

# Puzzle game balancing

- Tools: `PulseBots.play_random`, `play_greedy`, `PulseBots.search` (beam search), `tools/solve_challenges.gd`, `tests/tune.gd`, `tools/bench.gd`.
- Measure before changing: average and median score, share of games ending stuck, best-chain histogram, share of challenges the greedy bot completes.
- Change one parameter at a time and rerun at least 2,000 games. Record before and after in docs/GAMEPLAY_RULES.md.
- Challenge goals must be solvable: after editing a challenge run `godot --headless --path . -s tools/solve_challenges.gd -- 150`, which stores replayable tap logs in `scripts/data/challenge_solutions.gd`. The test suite replays every stored solution.
- Bots are not humans. State clearly that balance comes from simulation until a human playtest exists.
