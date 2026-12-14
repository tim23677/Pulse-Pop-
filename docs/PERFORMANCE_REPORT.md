# Performance report

Measured with `godot --headless --path . -s tools/bench.gd` on the Linux container used for development (CPU only, no GPU, no display).
These numbers describe the rules engine. They say nothing about frame rate, memory, battery or heat on a phone, which were NOT MEASURED.

| Measurement | Result |
|---|---|
| Random full games (300), average cost per pulse including spawns and chain resolution | 1.3 to 1.5 ms (2 runs, 2026-12-14) |
| `valid_pulses()` on a start board | 0.12 to 0.14 ms |
| `suggest()` (hint, tries every valid pulse on a clone) | 40 to 44 ms |

Notes
- The hint costs about 40 ms on this machine. A low-end phone may be several times slower, so a short stall on the hint button is possible. Not measured on a device.
- Rendering design: no image assets, stones are drawn polygons, particles are CPUParticles2D with small counts, glow and screen shake switch off in
  the reduced-effects setting. The chameleon stone redraws every frame while it is on the board (unless reduced effects are on).
- Audio: sounds are synthesised once at start-up into memory, 8 voices, per-sound minimum gap of 35 ms. Start-up synthesis time was not measured.
- Not done: frame time capture on a device, memory profile, battery test, start-up time measurement.
