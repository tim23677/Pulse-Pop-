---
name: godot-4-development
description: Work on the Pulse Pop Godot 4.5 project: project layout, autoloads, scenes, headless runs, import and test commands. Use for any change to scripts, scenes or project settings.
---

# Godot 4 development in this repository

- Engine: Godot 4.5 stable, GL Compatibility renderer, portrait 1080x1920, stretch canvas_items. Never use features from newer versions.
- Layout: `scripts/core` (PulseRng), `scripts/gameplay` (PulseGame, bots), `scripts/data`, `scripts/systems` (autoloads Save and Sfx, Inventory, Progression), `scripts/services`, `scripts/ui`, `tests`, `tools`.
- After adding or renaming a `class_name` script run `godot --headless --path . --import`, otherwise the class is unknown.
- `-s` scripts cannot see autoloads (`Save`, `Sfx`). UI tests must run as scenes: `godot --headless --path . res://tests/ui_smoke.tscn`.
- Keep rules and presentation apart: PulseGame emits events, BoardView plays them. Do not put rules into nodes.
- Never convert event fields with `bool()` unless the field is a bool (a Vector2i caused a crash risk once). Use `has()` for presence.
- Full local check: `tools/run_all_tests.sh`. Secret scan: `tools/security_check.sh`.
- A change is finished when import shows no errors, lint passes, the unit/simulation tests and the UI smoke test pass, and docs are updated.
