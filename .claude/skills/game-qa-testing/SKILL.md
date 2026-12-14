---
name: game-qa-testing
description: "Use when writing tests, running the test suite, investigating a failing test, or deciding whether a Pulse Pop change is verified. Explains the headless runner tests/run_tests.gd, the suites, tools/run_all_tests.sh and what is not covered."
---

# QA and testing for Pulse Pop

## The test stack
- `tests/run_tests.gd` is the project's own headless runner (`extends SceneTree`, `check(cond, label)`, prints
  `  FAIL: <label>`,
  final line `Result: ...`, non-zero exit on failure). It calls `test_*` functions and the suites
`tests/suite_*.gd`
  (specials, challenges, save, services, online, tutorial). No GUT/gdUnit4 dependency: see
docs/TOOLS_AND_INTEGRATIONS.md.
- `tests/ui_smoke.tscn` builds all screens headless and prints `UI smoke: N passed, M failed`.
- `tools/run_all_tests.sh` runs, in order: `godot --headless --path . --import` (fails on `SCRIPT
  ERROR`/`Parse Error`),
  `-s tests/run_tests.gd` with `PULSE_SIM_GAMES` (default 2000, local deep run 10000), the UI smoke test,
`gdlint scripts tests`;
  it writes `docs/TEST_REPORT.md` with commit and timestamp and exits non-zero on any failure.
- `tools/security_check.sh` scans tracked files for secrets and for `|| true` in workflows.

## Commands
```
tools/run_all_tests.sh                                   # everything, writes docs/TEST_REPORT.md
PULSE_SIM_GAMES=10000 tools/run_all_tests.sh             # deeper simulation
godot --headless --path . -s tests/run_tests.gd          # unit + simulation only
godot --headless --path . res://tests/ui_smoke.tscn      # UI smoke only
tools/security_check.sh
```

## Writing a good test
- Build positions with `empty_game(cfg)` (fill 0, spawn 0) and place stones explicitly; assert on the returned
  event list and on
  state (score, pulses, board cells), not on animations.
- Determinism: run the same `(seed, cfg, taps)` twice and compare events and final score; replay challenge
  solutions through
  `PulseGame.replay()`.
- Properties over many seeded games: no exceptions, game terminates, invariants (no 3-group left standing
  after resolution,
  stone count never negative, score monotonic).
- Services: use the mock/test providers (`PurchaseService.TestProvider`, mock `OnlineService.Transport`).
  Tests must never touch the
  network, the real `user://` save of a player, or wall-clock time (inject `now_unix`).
- Register new suites in `tests/run_tests.gd`; keep test files under the same lint rules.

## Bug workflow
1. Reproduce with a seed and tap list; add a failing test first.
2. Fix; run the single suite, then `tools/run_all_tests.sh`.
3. Report: failing test name, root cause, the fix, the full-run result line. Never report "passes" from a
   partial run.

## Manual checklist (not automated, mark NOT VERIFIED unless done on a device)
Install and first launch, tutorial, each mode, undo and hint, pause and resume, rotate/lock, kill and relaunch
(save intact),
low storage, airplane mode, sound off, reduced effects, small and tall screens, vibration permission only,
back button behaviour.

## Honesty rule
Status vocabulary from docs/KNOWN_LIMITATIONS.md: IMPLEMENTED, TESTED, VERIFIED (real device), BLOCKED, NOT
IMPLEMENTED. Headless
success is TESTED, never VERIFIED. Do not edit `docs/TEST_REPORT.md` by hand; the script owns it.
