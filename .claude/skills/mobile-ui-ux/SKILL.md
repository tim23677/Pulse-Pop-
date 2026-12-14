---
name: mobile-ui-ux
description: "Use when creating or changing Pulse Pop screens, buttons, board rendering, effects, accessibility options or layout. Touch targets, safe areas, portrait stretch settings, colour-blind safe shapes, reduced effects, and how to verify UI headless."
---

# Mobile UI/UX for Pulse Pop

All UI is built in code. Shared helpers: `scripts/ui/ui_kit.gd` (`UIKit.style`, `UIKit.lbl`, buttons, accent
from the equipped theme).
Screens: `screens.gd` + `scripts/ui/pages/`, `game_screen.gd`, `tutorial_screen.gd`, board in `board_view.gd` + `stone_node.gd`, FX
in `ring_fx.gd` and
`background_fx.gd`. Base viewport 1080x1920, `stretch/mode=canvas_items`, `aspect=expand`, orientation
portrait (`project.godot`).

## Layout rules
- Design in the 1080x1920 space; test also a short/wide aspect (`expand` gives extra space on tall phones,
  less on 16:9). Never
  hard-code positions that assume exactly 9:16; anchor to the container or compute from `get_viewport_rect()`.
- Touch targets at least 48 dp, which is about 135 px at this viewport on a 3x density phone; use at least 120
  px height for
  primary buttons, 24 px spacing between adjacent targets. The board cells must stay at least about 130 px.
- Keep important controls out of the top 80 px and bottom 120 px (notches, gesture bar); read
  `DisplayServer.get_display_safe_area()`
  when adding edge-anchored controls, and `window/handheld/orientation` stays portrait.
- One primary action per screen, text size at least 32 px, contrast at least 4.5:1 for text on the dark
  backgrounds.
- Text is drawn through `UIKit.lbl` with `AUTOWRAP_WORD_SMART`; long translations must wrap, never overflow.

## Accessibility (already promised in the rules doc)
- Colour is never the only cue: six colours map to six shapes. New stone or special kinds need their own
  silhouette.
- Low-effects setting (`low_fx` in `Save.data["settings"]`, plus `reduce_motion`) disables glow, particles,
  background motion and shake. Every new effect must check that flag
  (look at how `board_view.gd` and `background_fx.gd` read it from `Save`).
- Sound and haptics have separate toggles. Haptics go through `Sfx.vibrate(ms)` (`audio_manager.gd`) only; the
  Android
  preset requests only the VIBRATE permission.
- Do not rely on hover; `emulate_mouse_from_touch` is on, so handle mouse button events once.

## Feedback and flow
- Invalid tap: gentle shake or nothing, never a modal; it costs nothing and the UI must say so.
- Show pulses left, score, chain level; chain feedback scales with level. Undo and hint are one tap, hint is
  free.
- Ads/purchases UI (when added) must be behind clear labels, never covering the board, with a visible close
  that works
  immediately; the privacy text in the game must change before any online feature is on
(docs/SECURITY_REVIEW.md).

## Verify
1. `godot --headless --path . res://tests/ui_smoke.tscn` (builds every screen, checks no errors).
2. Screenshots: `tests/shots.tscn` under Xvfb with software GL; compare small and tall aspect ratios.
3. `tools/run_all_tests.sh` before reporting.
4. State clearly that nothing was tried on a physical device unless it was (see docs/KNOWN_LIMITATIONS.md).
