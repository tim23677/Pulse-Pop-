---
name: gdscript-best-practices
description: "Use when writing, reviewing or refactoring GDScript in Pulse Pop. Style, typing, determinism, lint settings (gdlintrc), formatting with gdformat and the patterns the existing code follows."
---

# GDScript conventions for Pulse Pop

Tools: `gdlint scripts tests` (config `gdlintrc`: `max-line-length: 170`, disables `max-returns`,
`max-public-methods`,
`class-definitions-order`), `gdformat` (gdtoolkit 4.x). `tools/run_all_tests.sh` runs gdlint; run gdformat on
files you touched,
then re-run the tests, because formatting must not change behaviour.

## Style
- Tabs for indentation, snake_case functions/variables, PascalCase `class_name`, UPPER_CASE constants,
  `_private` prefix for helpers.
- Every function has typed parameters and a return type (`-> void`). Typed locals when the type is not
  obvious. Typed arrays
  (`Array[String]`), dictionaries documented in a comment (`## returns {"ok": bool, "reason": String}`).
- `##` doc comment under the `class_name`/`extends` line saying what the script is for and what it must not
  do.
- Small static functions for pure logic (see `AdPolicy.can_show_interstitial`, `SaveMerge`) so they are
  testable without nodes.
- No magic numbers for gameplay: use the config dictionary / constants in `pulse_game.gd` and
  `docs/GAMEPLAY_RULES.md` names.

## Determinism rules (rules core and anything replayed)
- Randomness only through `PulseRng` seeded from the game seed. No `randi`, `randf`, `Time.get_*`, `OS.get_*`,
  no dictionary
  iteration whose order was not inserted deterministically, no float accumulations that decide a rule outcome.
- Iterate cells in row-major order when order matters (echo pulls are specified row-major). Rays are processed
  up, right, down, left.
- A game is a pure function of `(seed, config, tap log)`. Do not add hidden state that `PulseGame.replay()`
  cannot rebuild, and keep
  undo restoring the RNG state too. `scripts/data/challenge_solutions.gd` tap logs and the planned server
replay depend on this.
- Changing any rule invalidates stored solutions: re-run `godot --headless --path . -s
  tools/solve_challenges.gd -- 40` and commit.

## Error handling and safety
- Parse external data defensively: `JSON.parse_string` returns `Variant`; check `is Dictionary`, keys, ranges
  (see `save_data.gd`
  sanitising and `online_service.gd`). Never `str_to_var`/`bytes_to_var` untrusted data with objects allowed.
- File I/O goes through `Save` (atomic write, checksum, `.bak`). Do not write ad hoc files to `user://`.
- Signals: connect with `Callable` syntax (`button.pressed.connect(_on_pressed)`), disconnect or free tweens
  when freeing nodes,
  guard with `is_instance_valid` after `await`.

## Patterns to avoid
- `get_node("../..")` chains; pass references or emit signals.
- `await get_tree().create_timer()` inside rules code (rules are synchronous).
- Autoload access (`Save`, `Sfx`) from `scripts/gameplay`, `scripts/core`, `scripts/data`.
- Silencing warnings with `@warning_ignore` without a comment explaining why.

## Checklist before reporting
1. `gdformat scripts tests` (or the touched files) and `gdlint scripts tests` clean.
2. `tools/run_all_tests.sh` passes.
3. New public behaviour has a test in the matching `tests/suite_*.gd` registered from `tests/run_tests.gd`.
