# Test report – v0.1.0

Environment: Godot 4.5-stable, Linux x86_64 container, headless (no GPU, no audio device). Run date: 2026-12-13.

## Executed
| Test | Command | Result |
|---|---|---|
| Unit + simulation | `godot --headless --path . -s tests/run_tests.gd` | **115 passed, 0 failed** (full run, 10,000 random games, 140 s) |
| UI integration | `godot --headless --path . res://tests/ui_smoke.tscn` | **26 checks, 0 failed** |
| Rendering | `xvfb-run godot --rendering-driver opengl3 res://tests/shots.tscn` (llvmpipe software GL) | rendered, screenshots inspected by eye for menu, board mid-animation and challenge list |

The earlier lint step reports style findings (line length, definition order); it does not gate CI.

## What the tests cover
- RNG determinism, clone, distribution (60,000 draws within ±5 % per bucket)
- Pulse reach, stacking, range limit, blocked origin, four-way pull, invalid pulses cost nothing
- Group detection, scoring (3-group 30 pts, 5-group 150 pts), perfect-clear bonus, echo moves, constructed 2-chain with multiplier and pulse refund
- Game over by pulses and by full board; no pulses after game over
- Daily seed equal for equal day, identical play gives identical result
- 500 starting boards: stone count 26, never a ready-made group
- 50 challenges exist, unique ids, descriptions
- Save store: persistence round trip, streak (consecutive, gap), challenge stars, level curve, corrupt file falls back to defaults
- UI: every menu screen builds; each of the 5 modes starts, plays to the end and is recorded; pause/resume; progress written to disk

## Simulation of 10,000 random games (random valid pulses)
- No invalid cell values, no unresolved groups on any final board, no negative score, every game ended, **0 "stuck" endings**.
- Average score 230, median 180, 90th percentile 500, average 14.7 pulses.
- Best chain per game, 0 / 1 / 2 / 3 / 4 / 5 / 6: 570 / 4,508 / 3,799 / 966 / 140 / 16 / 1 games. Chains are common, long chains are rare under random play.
- Greedy bot (picks the best immediate score): about 3× the random average in a 60-game sample (e.g. ≈ 900 vs ≈ 190–390 depending on configuration), so planning pays off.
- Greedy bot completes 32 of 50 challenges. Challenges 17, 22, 23, 27, 28, 31, 32, 36–38, 40–42, 45–48, 50 were not completed by the bot. **It is unknown whether a human can complete them**; they have not been playtested and may need easing.

## Not tested
- Real Android or iOS devices (no SDK, no device, no macOS), touch input on hardware, notch / safe area on real devices (code exists, only the desktop path ran)
- Performance (FPS, memory, battery) on any device; only a software renderer was available
- Audio output (the container has no sound device; the sounds are generated but were not listened to)
- Hardware vibration
- Background/foreground switching on a phone (the pause handler exists, unexercised)
- Human playtests, balance by human players
- Online features (not implemented), ads and purchases (not implemented)
- Android/iOS export workflows (never run)

## Known issues
- The HUD pulse counter is left-aligned on the left half; cosmetic.
- Wave rings can overdraw the HUD for a moment.
- The test `[save]` prints an engine "Parse JSON failed" error on purpose (corrupt file test).
