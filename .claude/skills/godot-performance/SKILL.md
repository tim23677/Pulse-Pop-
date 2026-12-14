---
name: godot-performance
description: "Use when Pulse Pop feels slow, when adding effects, particles, tweens or per-frame code, or when asked for performance, memory, battery or start-up numbers. Profiling approach for Godot 4.5 on low-end Android and what is measured vs not measured."
---

# Performance for Pulse Pop

Known data (docs/PERFORMANCE_REPORT.md, CPU headless only, NOT a phone): about 1.2 ms per pulse including
spawns and chains;
`valid_pulses()` 0.12 ms; `suggest()` (hint) about 32 ms, which can be several times slower on a low-end
phone. Frame time, memory,
battery, heat and start-up on a device were NOT MEASURED. Never quote the headless numbers as device
performance.

## Design that keeps it cheap
- GL Compatibility renderer, 2D only, drawn polygons instead of textures, `CPUParticles2D` with small counts
  (GPU particles are
  avoided for Compatibility/low-end drivers). Keep it that way; do not switch to Forward+/Mobile renderer
without measurements.
- Audio is synthesised once at start-up (8 voices, 35 ms minimum gap per sound). Start-up synthesis cost is
  unmeasured, so any
  new sound must be synthesised lazily or measured.
- The chameleon stone redraws each frame while present (unless reduced effects). New per-frame redraws need
  the same guard.

## Rules for new code
1. No allocation in `_process`/`_draw` hot paths: reuse `PackedVector2Array`, `Color` constants,
   `StyleBoxFlat` (see `UIKit.style`;
   cache styles instead of creating them per frame).
2. Call `queue_redraw()` only when state changes; avoid `_process` when a Tween or signal can drive the
   change; set
   `set_process(false)` for idle nodes.
3. Cap particles (< 64 per emitter), free finished effect nodes, reuse stone nodes (`stone_node.gd`) across
   rounds.
4. Rules compute must stay < 5 ms per pulse on a mid phone: avoid cloning the whole game for every candidate
   unless in the hint;
   the hint should run once per button press, and if it grows, show feedback or spread it across frames.
5. Keep texture/audio memory near zero; no imported assets means no VRAM compression issues
   (`textures/vram_compression/import_etc2_astc` is already on for future art).

## Measuring
- Rules cost: `godot --headless --path . -s tools/bench.gd` (prints `BENCH ... ms_per_pulse` and
  `suggest_ms`). Record before and
  after; run 3 times and take the median because the container is noisy.
- Frame time on a device: enable Debug > Visible monitors or print
  `Performance.get_monitor(Performance.TIME_PROCESS)` and
  `Performance.TIME_FPS`, `OBJECT_COUNT`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME` in a debug overlay; run
  `adb shell dumpsys gfxinfo com.pulsepop.game framestats` and `adb shell dumpsys meminfo com.pulsepop.game`
on a real phone
  (needs a debug APK, see docs/ANDROID_BUILD.md and `adb` from `~/android-sdk/platform-tools`).
- Targets to propose: 60 fps on a 2019 mid-range phone, 99th percentile frame < 20 ms, cold start < 3 s,
  resident memory < 150 MB,
  no sustained CPU when idle on the menu (battery).

## Reporting
Say what was measured, where (headless container vs device), how many runs, and what is still NOT MEASURED.
Update
docs/PERFORMANCE_REPORT.md only with numbers that a command produced.
