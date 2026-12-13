# Architecture

```
scripts/core/       PulseRng – deterministic 64-bit LCG (same boards on every platform)
scripts/gameplay/   PulseGame – pure rules (RefCounted, no nodes). PulseBots – test players
scripts/data/       Challenges (50), Achievements (32), Cosmetics (themes, pulse effects)
scripts/systems/    save_data.gd (autoload "Save": JSON persistence, XP, streaks, achievements)
                    audio_manager.gd (autoload "Sfx": all sounds synthesised at start-up)
scripts/ui/         main.gd (router, safe area), screens.gd (menus), game_screen.gd (round),
                    board_view.gd (rendering + animation of PulseGame events), stone_node.gd,
                    ring_fx.gd, background_fx.gd, ui_kit.gd
tests/              run_tests.gd (unit + simulation), ui_smoke.tscn (UI integration), shots.tscn (screenshots)
backend/supabase/   schema.sql (planned online layer, not deployed)
```

## Separation of logic and presentation
`PulseGame.apply_pulse()` mutates the model and returns an ordered list of events (`wave`, `move`, `clear`, `bonus`, `perfect`, `spawn`, `game_over`). `BoardView.play()` turns those events into tweens, particles and sounds. The rules never touch a node, so they run headless in tests and could be replayed on a server for score validation.

## Persistence
One JSON file (`user://pulse_pop_save.json`), written atomically via a temp file and rename. Corrupt or missing files fall back to defaults. No network access anywhere in the client.

## Rendering
Godot 2D, GL Compatibility renderer (widest device support, low power). Everything is drawn with `_draw`, tweens and `CPUParticles2D`; there are no image assets. The "Reduced effects" setting disables glow, particles, background motion and screen shake.
