---
name: app-store-release
description: Prepare Pulse Pop for Google Play and the Apple App Store: export presets, signing via CI secrets, store texts, assets, privacy forms, checklists. Use for release work.
---

# App store release

- Android: preset in `export_presets.cfg`, workflow `.github/workflows/android-release.yml`. Needs Android SDK, JDK 17, Godot export templates and a keystore from secrets. `com.pulsepop.game` is a placeholder until the owner picks an id. Do not change an id that has been published.
- iOS: needs a macOS runner, Xcode, team id, certificate and profile. Never label an unsigned build as signed.
- Store texts in English and German live in docs/STORE_LISTING.md. Screenshots must come from the real game. No fabricated reviews, downloads or ratings.
- Check current official store requirements before finalising (target API level, privacy labels, data safety form).
- Never publish or submit without the owner's explicit approval. Keep docs/RELEASE_CHECKLIST.md current and mark owner-only steps.
