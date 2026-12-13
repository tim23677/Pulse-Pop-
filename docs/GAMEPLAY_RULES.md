# Pulse Pop – Gameplay Rules (v1)

The rules live in `scripts/gameplay/pulse_game.gd` and are fully deterministic: same seed + same taps = same game.

## Board
7×7 grid. Each cell is empty or holds a stone of one of up to 6 colours (cyan, pink, orange, purple, yellow, green). Each colour also has its own shape (circle, diamond, rounded square, triangle, hexagon, star), so colours are never the only cue.

## Firing a pulse
1. The player taps any cell (empty or occupied). The cell is the *origin*.
2. Four rays leave the origin: up, right, down, left, each `range` cells long (default 4).
3. On each ray, nearest stone first, every stone slides towards the origin until it touches another stone or the origin cell (if the origin is occupied). Rays are processed in the order up, right, down, left, so when the origin is empty the first ray that has a stone fills it.
4. A pulse is **valid** only if at least one stone moves. Invalid taps cost nothing and change nothing.
5. A valid pulse costs one pulse.

## Popping
- A group is 3 or more orthogonally connected stones of the same colour.
- All groups pop at the same time. A round of popping is one *chain level* (1, 2, 3 …).
- Points per group: `10 × n × (n − 2) × chain level` (3 stones = 30, 4 = 80, 5 = 150, multiplied by the chain level).
- **Echo:** after a round, every emptied cell acts as a range-1 pulse and pulls its direct neighbours in (cells in row-major order). The new neighbourhoods are checked again; if new groups exist, the next chain level starts. This is the chain reaction. It always terminates because every round removes at least 3 stones and echoes never add any.
- A chain of 2 or 3 refunds 1 pulse, a chain of 4 or more refunds 2 (`bonus` option).
- Clearing the whole board gives +500 once.

## Spawning
After popping, `spawn` new stones (default 3) appear on random empty cells, chosen with the seeded generator. A new stone never completes a group if any colour avoids it. A spawn is skipped if it would remove the last possible valid pulse (fairness rule: bad luck cannot strand the player).

## End of game
- No pulses left, or
- no valid pulse exists (very rare, nearly always a full board).

## Modes
| Mode | Pulses | Special |
|---|---|---|
| Classic | 14 (+refunds) | highscore |
| Daily Pulse | 14 | seed derived from the UTC day number, same board for everybody |
| Time Attack | unlimited, no refunds | 60 seconds |
| Endless | 12 (+refunds) | colours rise from 4 to 6 (+1 every 12 pulses), spawns rise from 3 to 5 (+1 every 20 pulses) |
| Challenge | 5–16 | 50 levels; goal types: score, chain, stones of one colour, stones popped; 3 stars for finishing with ≥ 50 % of the pulses left, 2 for ≥ 25 % |

## Special stones
A spawned stone is special with probability `special_rate` percent (default 8), never during the first `special_after` pulses
(default 2). Weights `special_weights` pick the kind (default bomb 3, bolt 2, multiplier 2, chameleon 2, magnet 2). A special stone
keeps its colour and takes part in groups normally. When a group containing it pops:
- Bomb: also removes the stones in the square of radius `bomb_radius` (default 1, a 3 x 3 area) around it.
- Bolt: removes its whole row (horizontal arrows) or column (vertical arrows). The direction is fixed when it spawns.
- Multiplier: adds 1 to the chain multiplier of that pop.
- Chameleon (does not need to pop to act): steps to the next colour after every pulse, after new stones appeared.
- Magnet: does not slide and blocks like a wall. After the slide, a stone of its colour exactly 2 cells away in a straight line with an empty cell between is pulled next to it.
Bombs and bolts caught in a blast trigger once each. Blast stones score 10 points times the current multiplier each.

## Undo and hints
One undo is available per round (`undo` in the config). Undo restores the full state including the random generator, so the same
spawns follow. Up to 5 pulses of history are kept. The hint marks the pulse with the best immediate value and costs nothing.

## Time Attack bonus
After a pulse: chain 2 adds 1 second, chain 3 adds 2, chain 4 adds 3, chain 5 or more adds 5, a perfect clear adds 5 more. The clock is capped at 90 seconds.

## Defaults and rule changes
- v1.0: initial design was range 3, 2 spawns, 5 colours, 20 stones. Simulation showed 74 % of random games ending by a full board ("stuck"). Changed to range 4, 3 spawns, 26 start stones **and** added the spawn fairness rule. Stuck endings in 10,000 random games: 0.
- Starting boards never contain a ready-made group.

## Known limits
- Rules were tuned with automated players (random and greedy). They have not been tuned with human playtests.
- Daily Pulse takes the day from the device clock; without a server the day can be changed locally (see SECURITY_REVIEW.md).
