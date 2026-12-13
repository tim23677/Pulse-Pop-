# Pulse Pop

Mobile puzzle game for portrait phones, built with Godot 4.5 (GDScript). Tap a cell, send a pulse, pop groups, trigger chains.
The game runs fully offline. Rules: docs/GAMEPLAY_RULES.md. Architecture: docs/ARCHITECTURE.md.

Modes: Classic, Daily Pulse (same board for everyone each day), Time Attack, Endless, 50 Challenges. Six special stones, undo, hint,
tutorial, achievements, cosmetics, local statistics.

## Run and test
```
godot --path .                  # play (desktop window)
tools/run_all_tests.sh          # import, unit and simulation tests, UI smoke test, lint; writes docs/TEST_REPORT.md
tools/security_check.sh         # secret scan
```
Setup, Android, iOS and Supabase notes: docs/SETUP_GUIDE.md. What is not done or not verified: docs/KNOWN_LIMITATIONS.md.
Never commit keystores, certificates or API keys.
