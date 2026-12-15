# Architecture

```
scripts/core/       PulseRng, deterministic 64-bit LCG (same boards on every platform)
scripts/gameplay/   PulseGame (pure rules, RefCounted, no nodes), GameModes, PulsePreview, PulseBots (test players), TimeBonus
scripts/data/       Challenges, Bosses (both with replayable solutions), Events, Achievements, Cosmetics, Tutorial, HelpTexts
scripts/systems/    save_data.gd (autoload "Save"), Inventory, Progression, audio_manager.gd (autoload "Sfx")
scripts/services/   AdPolicy, AdService, PurchaseService, Analytics, SaveMerge, OnlineService (all optional, off by default)
scripts/ui/         main, screens (one file per page in pages/), game_screen (HUD, overlays, replay, saving in game/), tutorial_screen, board_view, stone_node, ring_fx, background_fx, ui_kit
tests/              run_tests.gd and suite_*.gd (unit and simulation), ui_smoke.tscn, shots.tscn (screenshots)
tools/              run_all_tests.sh, security_check.sh, solve_challenges.gd
backend/supabase/   migrations 0001 to 0007, Edge Functions submit-score (TypeScript port of the rules), verify-purchase and crash-report (not deployed)
```

## Rules and presentation are separate
`PulseGame.apply_pulse()` mutates the model and returns an ordered event list (`wave`, `move`, `clear`, `blast`, `recolor`, `bonus`,
`perfect`, `spawn`, `game_over`). `BoardView.play()` turns the events into tweens, particles and sounds. The rules never touch a node,
so they run headless in tests, in bots and in the solver. Every game is a pure function of (seed, config, tap log); `PulseGame.replay()`
is the basis for challenge solutions. The server check is a TypeScript port of the ranked rules; `tools/make_vectors.gd` records runs from
the GDScript rules and CI fails if the port or the recorded vectors drift apart.

GameScreen owns a MoveHint instance. The worker receives copied board arrays and a deep copy of configuration. The main thread checks the current position before displaying a result. An exact snapshot comparison protects the single cached result against hash collisions. Screen exit cancels and joins outstanding work. BoardGesture tracks one press through release or cancellation.

## Persistence
One file `user://pulse_pop_save.dat`: first line `PULSEPOP2 <sha256 of body>`, then JSON. A save writes a temp file, reads it back and
verifies the checksum, checks a staged copy of the previous valid generation in `.bak.tmp`, rotates it to `.bak`, then renames the new file. A failed rotation aborts the write. A file with a wrong checksum is copied to `.corrupt` and the
backup is tried; a file from a newer format is copied to `.future` and never overwritten silently. v1 files (`pulse_pop_save.json`) are
migrated and kept as `.v1.bak`. Loaded data is sanitised (ranges, unknown ids). The checksum finds accidental damage, it does not stop a
player from editing their own file.

## Saved rounds
The running round is written after every pulse. `resume` holds the one round offered in the menu, `daily_run` the ranked Daily round.
Each round carries an id, so a game only replaces or clears its own stored round. The outcome of the last pulse is recorded before its
animation. A file from a newer version is loaded read-only.

## Optional services
The online client (`scripts/services/online_service.gd`, `scripts/ui/online_screen.gd`) stays hidden without a configuration file.
Ads, purchases, analytics and cloud sync are written against interfaces with inert default providers, so the offline game never depends on
them. Entitlements are recorded only from a verification result, never from a UI flag. See docs/KNOWN_LIMITATIONS.md for what is wired.

## Rendering
Godot 2D, GL Compatibility renderer. Everything is drawn with `_draw`, tweens and `CPUParticles2D`; no image assets. The reduced
effects setting disables glow, particles, background motion and shake.
