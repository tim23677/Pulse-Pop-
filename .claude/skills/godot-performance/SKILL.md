---
name: godot-performance
description: Measure and improve performance in Pulse Pop: rules engine cost, hint calculation, drawing, particles, memory, start-up. Use for any performance work.
---

# Godot performance

- Measure first. `godot --headless --path . -s tools/bench.gd` gives rules-engine timings. The Godot profiler and monitors need a display session.
- Known hot spot: `PulseGame.suggest()` clones the game for every valid pulse. Cache results per board state or limit work per frame if it stalls on devices.
- Drawing: stones are polygons in `_draw`. Avoid `queue_redraw()` every frame except where needed (chameleon). Keep CPUParticles2D counts small and switch them off in low-effects mode.
- Audio is synthesised once at start-up. Keep voices limited and rate limited.
- Document real measurements only, with the machine they came from. Never invent device numbers. Record them in docs/PERFORMANCE_REPORT.md.
