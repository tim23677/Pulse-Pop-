# Architecture

```
scripts/core/       PulseRng, deterministic 64-bit LCG (same boards on every platform)
scripts/gameplay/   PulseGame (pure rules, RefCounted, no nodes), PulseBots (test players, beam search), TimeBonus
scripts/data/       Challenges, ChallengeSolutions (replayable), Achievements, Cosmetics, Tutorial
scripts/systems/    save_data.gd (autoload "Save"), Inventory, Progression, audio_manager.gd (autoload "Sfx")
scripts/services/   AdPolicy, AdService, PurchaseService, Analytics, SaveMerge, OnlineService (all optional, off by default)
scripts/ui/         main, screens, game_screen, tutorial_screen, board_view, stone_node, ring_fx, background_fx, ui_kit
tests/              run_tests.gd and suite_*.gd (unit and simulation), ui_smoke.tscn, shots.tscn (screenshots)
tools/              run_all_tests.sh, security_check.sh, solve_challenges.gd
backend/supabase/   migrations/0001_init.sql (not deployed)
```

## Rules and presentation are separate
`PulseGame.apply_pulse()` mutates the model and returns an ordered event list (`wave`, `move`, `clear`, `blast`, `recolor`, `bonus`,
`perfect`, `spawn`, `game_over`). `BoardView.play()` turns the events into tweens, particles and sounds. The rules never touch a node,
so they run headless in tests, in bots and in the solver. Every game is a pure function of (seed, config, tap log); `PulseGame.replay()`
is the basis for challenge solutions and for a future server-side score check.

## Persistence
One file `user://pulse_pop_save.dat`: first line `PULSEPOP2 <sha256 of body>`, then JSON. A save writes a temp file, reads it back and
verifies the checksum, copies the previous file to `.bak`, then renames. A file with a wrong checksum is copied to `.corrupt` and the
backup is tried; a file from a newer format is copied to `.future` and never overwritten silently. v1 files (`pulse_pop_save.json`) are
migrated and kept as `.v1.bak`. Loaded data is sanitised (ranges, unknown ids). The checksum finds accidental damage, it does not stop a
player from editing their own file.

## Optional services
Ads, purchases, analytics and cloud sync are written against interfaces with inert default providers, so the offline game never depends on
them. Entitlements are recorded only from a verification result, never from a UI flag. See docs/KNOWN_LIMITATIONS.md for what is wired.

## Rendering
Godot 2D, GL Compatibility renderer. Everything is drawn with `_draw`, tweens and `CPUParticles2D`; no image assets. The reduced
effects setting disables glow, particles, background motion and shake.
