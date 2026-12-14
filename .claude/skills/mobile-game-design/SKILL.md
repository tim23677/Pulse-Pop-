---
name: mobile-game-design
description: Design decisions for the Pulse Pop casual puzzle loop: session length, feedback, modes, special stones, onboarding. Use when proposing or changing gameplay.
---

# Mobile game design

- Core loop: tap, pulse, pop, chain. Sessions of 1 to 3 minutes. Keep one-thumb portrait play.
- Every new mechanic needs: rules text, a distinct shape or glyph (colour must never be the only cue), animation, sound, balance values in the config dictionary, tests, a tutorial or help entry.
- Specials must not break the economy of pulses. Check with the simulation (`PULSE_SIM_GAMES`) that the share of stuck games and the score distribution stay sane.
- Feedback first: invalid taps explain themselves, chains escalate in sound and effect, rewards are visible.
- Retention comes from variety (modes, daily board, quests, seasons), not from timers that punish players. No pay-to-win, no manipulative scarcity.
- New modes need their own rules, stats, save keys and tests. Add only modes that fit the pulse mechanic.
- Document rule changes in docs/GAMEPLAY_RULES.md and the changelog.
