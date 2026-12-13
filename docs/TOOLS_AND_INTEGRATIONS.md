# Tools and integrations

## Used in this build
| Tool | Use | Result |
|---|---|---|
| Godot 4.5-stable (official Linux binary, `/opt/godot`) | engine, headless tests, screenshots via Xvfb + llvmpipe | works |
| gdtoolkit 4.8 (`gdparse`, `gdlint`, `gdformat`) | GDScript lint/format | installed by the SessionStart hook (`.claude/hooks/session-start.sh`) |
| Firecrawl search | one competitor search | used, see COMPETITOR_ANALYSIS.md |
| GitHub via `gh` | push to `tim23677/Pulse-Pop-` | works for the attached repository |

## Not available or not used
- **Creating the new repository `pulse-pop`:** `gh api user/repos` returned 403 "Resource not accessible by integration". The work lives in the already attached repository `tim23677/Pulse-Pop-` on branch `claude/great-lovelace-c4uynx`. To use the requested name, create the private repo manually (or grant the GitHub integration repo-creation permission) and push this branch there.
- **Supabase:** a connector exists but no project was created (could incur cost, and the game does not need it). `backend/supabase/schema.sql` documents the plan; nothing is deployed or tested.
- **Android/iOS toolchains:** no Android SDK, JDK or export templates are installed here, so no APK/AAB was built. iOS needs macOS and Apple credentials. Export presets and workflows are provided but **untested**.
- **Figma, Sentry, PostHog, ad networks, store billing plugins:** not connected, not used. Analytics are deliberately absent (privacy).
- **Audio/image generation connectors:** not used. All sounds are synthesised in code and all graphics are drawn in code, so no third-party asset licences apply.
- No third-party Godot plugins and no extra skills or MCP servers were installed.

## Manual setup still needed
Android keystore and Play Console account; Apple Developer account and signing; GitHub secrets for the release workflows; store listing contact data; decision on monetisation.
