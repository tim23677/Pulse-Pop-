---
name: godot-4-development
description: "Use when adding or changing any Godot 4.5 code, scenes, autoloads, project settings or exports in Pulse Pop. Covers the repo layout, the rules/presentation split, how to run the project headless and which commands prove a change works."
---

# Godot 4.5 development in Pulse Pop

Engine: Godot 4.5-stable, GL Compatibility renderer, portrait 1080x1920 (`project.godot`), no image assets
(everything is drawn with
`_draw`, tweens and `CPUParticles2D`). Binary: `godot` (symlink to `/opt/godot/...`, installed by
`.claude/hooks/session-start.sh`).

## Layout (see docs/ARCHITECTURE.md)
- `scripts/core/pulse_rng.gd` deterministic 64-bit LCG. Never use `randi()`/`randf()` in anything that affects
  a board.
- `scripts/gameplay/pulse_game.gd` the rules (`PulseGame`, `RefCounted`). `bots.gd` test players,
  `time_bonus.gd` Time Attack clock.
- `scripts/data/` static content (challenges, `challenge_solutions.gd`, achievements, cosmetics, tutorial).
- `scripts/systems/` autoloads `Save` (`save_data.gd`) and `Sfx` (`audio_manager.gd`), plus `inventory.gd`,
  `progression.gd`.
- `scripts/services/` optional adapters (ads, purchases, analytics, online, save merge). Inert by default.
- `scripts/ui/` screens built from code via `UIKit`; `board_view.gd` plays the event list returned by the
  rules.

## The one architectural rule
`PulseGame.apply_pulse()` mutates the model and returns an ordered event list. `BoardView.play()` turns events
into tweens, particles
and sound. Rules code must not reference `Node`, `Control`, `Tween`, `Sfx`, `Save`, `OS` time or files. New
feature that needs
animation: add an event type to the list, test the event headless, then render it in `board_view.gd`.

## Workflow for a change
1. Read the touched file and its test suite (`tests/suite_*.gd`, `tests/run_tests.gd`).
2. Write or extend a test first when it is rules, save, services or data logic (headless, deterministic).
3. Implement. Keep new `class_name` scripts in the matching folder; commit the generated `.gd.uid` files that
   Godot creates next to them.
4. `godot --headless --path . --import` once after adding files or `class_name` so the global class cache
   (`.godot/`, ignored) is rebuilt.
5. Run `tools/run_all_tests.sh` (import, unit + simulation, UI smoke, `gdlint scripts tests`). It writes
   `docs/TEST_REPORT.md`.
6. For UI changes also run `godot --headless --path . res://tests/ui_smoke.tscn`; screenshots come from
   `tests/shots.tscn` (needs Xvfb).

## Godot 4 specifics that bite in this repo
- Typed everything: `var x: int`, `-> void`, `Array[String]`. gdlint config is `gdlintrc` (max line 170).
- Autoload names `Save`/`Sfx` exist only when running the project; unit suites that run via `-s
  tests/run_tests.gd` must not touch them
  unless the suite constructs the object itself.
- `.import/`, `.godot/` are ignored. `export_presets.cfg` is tracked but must never contain passwords; signing
  values come from the
  environment (`GODOT_ANDROID_KEYSTORE_RELEASE_*`).
- Scenes are mostly empty shells (`scenes/`); UI is code. Prefer editing `scripts/ui/*.gd` to hand-editing
  `.tscn`.
- `emulate_mouse_from_touch=true`: handle `InputEventMouseButton` only, do not also handle touch events or
  taps fire twice.
- Android export needs JDK 17+, SDK build-tools 35.0.0, platform android-35, NDK 28.1.13356709 and the
  4.5.stable templates. Run
  `tools/android_setup.sh`; details and honest status in docs/ANDROID_BUILD.md.

## Done means
All of `tools/run_all_tests.sh` passes (non-zero exit otherwise), `tools/security_check.sh` has no findings,
and the change is described
with the exact commands that were run. Never claim device behaviour that was only checked headless.
