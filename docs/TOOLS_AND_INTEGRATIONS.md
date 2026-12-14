# Tools and integrations: environment analysis

Checked on 2026-12-14 in the Linux development container (Claude Code cloud session). "Works" means the command ran here;
it does not mean the thing was tried on a phone.

## Installed and working
| Tool | Version / state | Notes |
|---|---|---|
| Godot | 4.5.stable.official.876b29033 (`/usr/local/bin/godot`, from `/opt/godot`) | installed by `.claude/hooks/session-start.sh`; headless import, tests, export all run |
| gdtoolkit | gdlint 4.8.0, gdformat 4.8.0 | pip, installed by the session hook; config `gdlintrc` |
| Java | OpenJDK 21.0.13 | Godot needs 17 or newer |
| Android SDK | `~/android-sdk`: cmdline-tools 24.0.0, platform-tools 37.0.3, build-tools 35.0.0, platform android-35, CMake 3.10.2.4988404, NDK 28.1.13356709 | installed by `tools/android_setup.sh` (this task); 2.7 GB |
| adb | Android Debug Bridge 1.0.41 (`~/android-sdk/platform-tools/adb`, not on PATH) | no device or emulator is attached; `adb` prints "cannot connect to daemon" |
| Godot export templates | 4.5.stable in `~/.local/share/godot/export_templates/4.5.stable`, SHA-512 verified | android, ios, linux, macos, web, windows |
| Android debug keystore | `~/.android/debug.keystore` | debug builds only, never committed |
| Node 22.23.5 / npm | works | `npx --yes supabase --version` printed `3.6.0` (npm install allowed, the CLI runs) |
| Claude Code | 2.1.346 | `claude plugin list` works, see below |
| actionlint | 1.7.7 (official GitHub release, run from a scratch folder) | all three workflows pass |
| keytool, unzip, curl, python3 + pyyaml | present | used by scripts and YAML validation |

Result of the Android toolchain: a debug APK (164,882,091 bytes) and a release AAB (52,425,022 bytes, throwaway test signature) were
produced. Details and exact commands: docs/ANDROID_BUILD.md. Nothing was run on a device.

## Missing or limited
- **Docker:** CLI 29.9.3 is installed but there is no daemon (`failed to connect to the docker API`). `supabase start` (local
  stack) therefore cannot run here; SQL in `backend/supabase/` was never executed against Postgres.
- **GitHub CLI:** `gh` is installed, but `gh auth status` reports that the token in `GH_TOKEN` is invalid. Repository access in this
  session therefore must go through the GitHub connector or the session's git remote; do not rely on `gh` for push or PR work until
  the token is refreshed. (No token value was printed or stored.)
- **macOS / Xcode / Apple account:** none. iOS export, signing and `.github/workflows/ios-release.yml` are UNTESTED.
- **Real device or emulator:** none. Touch, haptics, audio output, frame time, memory and battery are NOT VERIFIED.
- **shellcheck:** not installed, so actionlint did not shell-check the `run:` blocks of the workflows.
- **Play Console, App Store Connect, Supabase project, ad networks, billing:** no accounts or projects are connected or created.
- Network: outbound HTTPS goes through an egress proxy; Maven Central answered one Gradle download with HTTP 429, a retry worked.

## Claude Code plugins and MCP servers present in this session
`claude plugin list` shows (all "synced" from the user's claude.ai account unless noted): typescript-patterns-enforcer,
react-native-best-practices, superpowers, supabase, expo, asodev-skills, appskyline, claude-code-setup, and built-in
cc-plugin-agents-md, plugin-authoring, privacy, telemetry, you-should-know. `claude mcp list`: supabase (needs authentication),
expo (needs authentication), appskyline (connected). Nothing was added by this task.

Relevance for this project: Godot/GDScript is not covered by any of them. The Expo and React Native plugins do not apply (the game
is not React Native). Supabase and ASO plugins apply only to the optional online layer and to store listing work.

## Recommendations (official sources only, nothing installed)
1. Keep the repository skills and agents in `.claude/skills/` and `.claude/agents/`; they encode the project rules and cost nothing.
2. Supabase: use the official Supabase plugin/MCP (https://mcp.supabase.com) only after the owner creates a project, scoped to that
   project and preferably read-only; use `npx supabase` for migrations. Do not point it at a production project from an agent.
3. GitHub: the official GitHub MCP server or `gh` with a fresh fine-grained token limited to this repository.
4. Android: Google's command-line tools (`dl.google.com`) as scripted in `tools/android_setup.sh`; bundletool from
   github.com/google/bundletool if AAB inspection or APK-set testing is needed.
5. Godot: no official Godot MCP server exists. Community Godot MCP servers and editor plugins were NOT installed (unknown
   provenance, they can run code in the editor); evaluate them only with a supply-chain review.
6. Do not install analytics, crash reporting or ad SDKs before the privacy text, consent flow and store data-safety answers are
   updated (docs/SECURITY_REVIEW.md).

## Test tooling decision: own headless runner, no GUT or gdUnit4
The project tests with `tests/run_tests.gd` (a `SceneTree` script) plus `tests/suite_*.gd` and `tests/ui_smoke.tscn`, wrapped by
`tools/run_all_tests.sh` and CI. GUT and gdUnit4 were not added because:
- The code under test is pure, node-free GDScript (`PulseGame`, `PulseRng`, services) driven by seeds; a `check(cond, label)` helper
  and loops over thousands of seeded games are all that is needed.
- No addon means no extra supply chain, no `addons/` tree in the exported package, no version coupling to Godot 4.5, and one command
  (`godot --headless -s tests/run_tests.gd`) that exits non-zero on failure in CI without installing anything.
- The runner is small enough to read in a few minutes and `tools/run_all_tests.sh` already adds import checking, lint and a UI smoke test.
Reasons to revisit: a growing need for mocks/spies, parameterised tests, scene-runner based UI interaction tests, or JUnit XML for CI
dashboards. gdUnit4 would then be the first candidate (it has a scene runner and CLI report output); adopt it deliberately, pin the
version, and keep the existing suites running until they are migrated.

## Manual setup still needed
Android upload keystore and Play Console account; Apple Developer account and signing; GitHub Actions secrets for the release
workflows (listed in the header of each workflow file); a valid GitHub token for `gh`; store listing contact data; hosting for the
privacy policy; a decision on monetisation; a real phone for the first play test.
