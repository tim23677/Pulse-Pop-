---
name: mobile-ui-ux
description: Build and review touch UI for Pulse Pop: layout, safe areas, touch targets, themes, animations, accessibility, screenshots. Use for any scene or screen change.
---

# Mobile UI and UX

- Build screens with `UIKit` helpers so style stays uniform. Minimum touch target about 90 px tall at 1080 wide.
- Respect the safe area (main.gd applies it). Test at 1080x1920 and at least one wider ratio and one tablet size.
- Labels in horizontal boxes need a minimum width and no word wrap, otherwise they wrap letter by letter.
- Every button must do something. No placeholder buttons. Items that are not implemented are hidden, not shown disabled as finished.
- Animations: short, skippable through `low_fx` and reduced motion. Never block input longer than the board animation.
- User-facing strings are English and German through the localisation system. Do not hard-code text in new components.
- Verify visually: `xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots`, then look at the PNGs. Software rendering is not a device test.
