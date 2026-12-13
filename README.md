# Pulse Pop

One tap. One pulse. A chain reaction. A minimalist chain-reaction puzzle for mobile, built with Godot 4.5 and GDScript.

Tap a cell: stones within reach slide towards it. Three or more connected stones of one colour pop, the emptied cells pull their neighbours in, and that can pop more. Chains multiply points and refund pulses.

## Status: v0.1.0 playable prototype with full feature set, not store-ready
Working and tested: rules core, Classic / Daily Pulse / Time Attack / Endless / 50 Challenges, XP, levels, 32 achievements, statistics, cosmetics, settings, local scores, synthesised sound, animations and particles.
Not done: Android/iOS release builds, real-device tests, human playtests, online features, ads, purchases, store assets. See `docs/RELEASE_CHECKLIST.md` and `docs/TEST_REPORT.md`.

## Run
```
godot --path .                       # play (desktop window, portrait)
godot --headless --path . -s tests/run_tests.gd          # unit + simulation tests
godot --headless --path . res://tests/ui_smoke.tscn      # UI integration test
```
First run after cloning: `godot --headless --path . --import`.

## Docs
`docs/GAMEPLAY_RULES.md`, `ARCHITECTURE.md`, `TEST_REPORT.md`, `SECURITY_REVIEW.md`, `TOOLS_AND_INTEGRATIONS.md`, `COMPETITOR_ANALYSIS.md`, `RELEASE_CHECKLIST.md`, `ROADMAP.md`, `STORE_LISTING.md`.

## Licence
Not chosen yet (see release checklist). Until then all rights are reserved.
