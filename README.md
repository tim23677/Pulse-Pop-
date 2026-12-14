# Pulse Pop

Mobile puzzle game for portrait phones, built with Godot 4.5 (GDScript). Tap a cell, send a pulse, pop groups, trigger chains.
The game runs fully offline. Rules: docs/GAMEPLAY_RULES.md. Architecture: docs/ARCHITECTURE.md.

Modes: Classic, Daily Pulse (same board for everyone each day), Time Attack, Endless, Zen, Survival, 60 Challenges, 5 bosses, weekly and boss events. Eleven
special stones, move preview, undo, hint, tutorial, achievements, quests, seasons, cosmetics, local statistics. English and German.

Current state and open points: docs/ULTIMATE_FINAL_AUDIT.md.

## Run and test
```
godot --path .                  # play (desktop window)
tools/run_all_tests.sh          # import, unit and simulation tests, UI smoke test, lint; writes docs/TEST_REPORT.md
tools/security_check.sh         # secret scan
```
Setup, Android, iOS and Supabase notes: docs/SETUP_GUIDE.md. What is not done or not verified: docs/KNOWN_LIMITATIONS.md.
Never commit keystores, certificates or API keys.
