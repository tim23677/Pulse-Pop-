# Pulse Pop gameplay rules (rules version 2)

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
| Mode | Pulses | Undo | Notes |
|---|---|---|---|
| Classic | 14 (+refunds) | 1 | highscore |
| Daily Pulse | 14 (+refunds) | 1 | seed from the UTC day number. Only the first finished try of a day is ranked and earns the daily bonus, later rounds are practice |
| Time Attack | unlimited, no refunds | 1 | 60 seconds, chains add time |
| Endless | 12 (+refunds) | 1 | 4 colours at the start, more colours and spawns over time |
| Zen | unlimited | 9 | 4 colours, 2 spawns, 10 % specials. Ends when no move is left or with FINISH ROUND |
| Survival | 8 (+refunds) | none | 4 colours, faster ramp |
| Challenge | 6 to 16 to start (+refunds) | 1 | 60 levels in six chapters; goal types: score, chain, stones of one shape, stones popped. 3 stars for finishing with at least half of the starting pulses left, 2 for a quarter |
| Boss | 10 to 18 | 1 (board 5: none) | 5 boards: pulse range 2; many special stones; 3 colours; 5 spawns per pulse; no undo and no refunds |

Challenges are a map: a level opens once the one before it is won. Levels solved earlier stay open.

`scripts/gameplay/game_modes.gd` and `scripts/data/challenges.gd` / `bosses.gd` are the source of the numbers.

## Events
`scripts/data/events.gd`. A weekly event (Bomb Week, Long Wave, Three Colours, Frost Days, in turn) and a boss event that
changes every 28 days (one of the five bosses on a new board). Each is won like a challenge and pays once: 150 coins and 60 XP,
or 300 coins and 120 XP. `tools/check_events.gd` searches the coming events for winning lines.

## Stages
In Endless and Survival a banner marks every ten pulses. Survival pays 5 extra coins per ten pulses (at most 50).

## Special stones
A spawned stone is special with probability `special_rate` percent (default 8), never during the first `special_after`
pulses (default 2). A special stone keeps its colour and takes part in groups normally. Challenges use only the first five
kinds (`special_weights`), the other modes also the version 2 kinds (`special_weights2`).

- Bomb: when popped, also removes the 3 x 3 square around it (`bomb_radius`).
- Bolt (two kinds): when popped, removes its row or its column.
- Multiplier: adds 1 to the chain multiplier of that pop.
- Chameleon: steps to the next colour after every pulse.
- Magnet: never slides. A stone of its colour exactly 2 cells away with an empty cell between is pulled next to it.
- Prism: takes the colour of the neighbouring group that gives it the biggest group.
- Nova: when popped, removes a diamond of radius 2 around it.
- Time: when popped, refunds 1 pulse and adds 3 seconds in Time Attack.
- Freeze: when popped, the next spawn is skipped (up to 2 stored, the board is never left empty).
- Gravity: when popped, pulls stones within 2 cells towards its cell.

Blasts trigger further bombs, bolts and novas once each. Removed stones score 10 points times the current multiplier.

## Undo, hint and move preview
Undo restores the full state including the random generator and all goal counters, so the same spawns follow. Up to 5
pulses of history are kept; the history is not stored with a saved round. In Time Attack, undo also takes back the seconds
the pulse earned. The hint marks the pulse with the best immediate value. Holding a finger on a cell shows which stones
move and which pop at once (not the echoes or spawns); the preview can be switched off in the settings.

## Saved rounds
The running round is stored after every pulse. One saved round is offered in the menu; the Daily round is kept separately.

## Time Attack bonus
After a pulse: chain 2 adds 1 second, chain 3 adds 2, chain 4 adds 3, chain 5 or more adds 5, a perfect clear adds 5 more. The clock is capped at 90 seconds.

## Defaults and rule changes
- v1.0: initial design was range 3, 2 spawns, 5 colours, 20 stones. Simulation showed 74 % of random games ending by a full board ("stuck"). Changed to range 4, 3 spawns, 26 start stones **and** added the spawn fairness rule. Stuck endings in 10,000 random games: 0.
- Starting boards never contain a ready-made group.

## Known limits
- Rules were tuned with automated players (random and greedy). They have not been tuned with human playtests.
- Daily Pulse takes the day from the device clock; without a server the day can be changed locally (see SECURITY_REVIEW.md).
- 22 of 3000 seeded Classic start boards (0.7 %) have no pulse that pops at once. Survival and Zen: 3 of 3000.

## Seasonal events, trophies, mastery
- Seasonal events run Dec 1 to Jan 6, Mar 20 to Apr 20, Jun 21 to Jul 31 and Oct 15 to Nov 5 (device date). The first win
  gives 200 coins, 100 XP and that season's exclusive look. The first win against each boss gives a trophy look.
- Combo mastery: each pulse whose chain reaches 2, 3, 4, 5 or 6+ adds 1, 3, 6, 12 or 20 points. Ranks at 10, 50, 150, 400
  and 1000 points pay 30, 60, 100, 150 and 300 coins once.
- The season pass track adds 10 + tier coins per tier and one frame on tier 30. Reached rewards that were not collected are
  paid when the season ends.
- The optional chain preview runs the pulse on a copy of the board up to the point where new stones appear.
