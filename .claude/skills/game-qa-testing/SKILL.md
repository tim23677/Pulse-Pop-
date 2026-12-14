---
name: game-qa-testing
description: Test strategy for Pulse Pop: unit, simulation, replay, UI smoke, screenshot and regression tests, with honest reporting. Use before declaring any work done.
---

# Game QA and testing

- Run `tools/run_all_tests.sh` (import, unit and simulation, UI smoke, lint). It writes docs/TEST_REPORT.md with timestamp and commit id.
- Long run: `PULSE_SIM_GAMES=10000 tools/run_all_tests.sh`.
- Invariants checked on every simulated game: valid cell values, no special on an empty cell, no leftover groups, no negative score, game terminates, JSON round trip of the state, replay equals the live game.
- Write the failing test first for every bug. Never remove or weaken a test to get green. A wrong expectation may be corrected only with a written reason.
- Report results exactly: passed and failed counts, which steps were not run. Never claim device, audio, haptics or performance results that were not measured.
- Distinguish: implemented, automatically tested, verified on a device, verified against a real service, blocked.
