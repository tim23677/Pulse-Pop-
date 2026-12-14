# Android build

Status (checked in this container, Godot 4.5-stable, 2026-12-14):

| Step | Result |
|---|---|
| `tools/android_setup.sh` (SDK, templates, debug keystore, editor settings, Gradle template) | passed, exit 0 |
| `godot --headless --path . --import` | passed |
| Debug APK, preset "Android APK" | **built**: `/tmp/pulsepop-debug.apk`, 164,882,091 bytes (about 157 MiB; debug engine libraries, uncompressed) |
| Release AAB, preset "Android" | **built**: `/tmp/pulsepop-release.aab`, 52,425,022 bytes (about 50 MiB), `jarsigner -verify`: "jar verified". Signed with a THROWAWAY test keystore that was created for this check and is not the release key. It is not store-ready. |
| Run on a device or emulator | NOT DONE (no device, no emulator here). Nothing is VERIFIED on a phone. |
| `.github/workflows/android-release.yml` on GitHub | NOT RUN (written and linted with actionlint 1.7.7 only) |

Both files are outputs of one run. They are not committed (`*.apk`, `*.aab`, `export/`, `android/` are git-ignored).
Package contents of the debug APK (`aapt2 dump badging`): package `com.pulsepop.game`, versionCode 1, versionName 0.1.0,
minSdk 24, targetSdk 36, only `android.permission.VIBRATE`, native code `arm64-v8a` and `armeabi-v7a`, adaptive icon
(`res/mipmap-anydpi-v26/icon.xml`). `unzip -l`: `classes.dex`, `lib/arm64-v8a/libgodot_android.so` (76 MB),
`lib/armeabi-v7a/libgodot_android.so` (83 MB), `assets/.godot/exported/.../main.scn`, imported icons; 232 files.
The debug APK is signed with the debug certificate `CN=Android Debug`.

## What is needed (from the official Godot 4.5 "Exporting for Android" page)
OpenJDK 17 or newer (this container has 21), Android SDK platform-tools 35.0.0+, build-tools 35.0.0, platform android-35,
command-line tools (latest), CMake 3.10.2.4988404, NDK 28.1.13356709 (r28b), and the Godot 4.5.stable export templates.
Gradle build is on (`gradle_build/use_gradle_build=true`) because an AAB needs it; Gradle and its dependencies are downloaded
from services.gradle.org, Maven Central and Google Maven on the first export (the build needs internet access).

## Reproduce
```
tools/android_setup.sh                   # idempotent; installs into ~/android-sdk, ~/.local/share/godot, ~/.android, ~/.config/godot
godot --headless --path . --import
godot --headless --path . --export-debug "Android APK" /tmp/pulsepop-debug.apk
```
What the script does: downloads `commandlinetools-linux-17093898_latest.zip` from dl.google.com (SHA-1 checked), accepts licences,
installs the packages above with `sdkmanager`, downloads `Godot_v4.5-stable_export_templates.tpz` from github.com/godotengine and
verifies it against the release's `SHA512-SUMS.txt`, creates `~/.android/debug.keystore` (alias `androiddebugkey`, password
`android`, debug only), writes `export/android/android_sdk_path`, `java_sdk_path` and the debug keystore into
`~/.config/godot/editor_settings-4.5.tres`, and unpacks `android_source.zip` into `android/build` (what "Install Android Build
Template" does in the editor; `android/` is git-ignored).

Release AAB (needs your real upload keystore; the values never go into a file in the repository):
```
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<password>
godot --headless --path . --export-release "Android" export/pulse-pop-0.1.0-1.aab
jarsigner -verify export/pulse-pop-0.1.0-1.aab
```
Install the APK on a phone with USB debugging: `~/android-sdk/platform-tools/adb install -r /tmp/pulsepop-debug.apk`.

## Presets (export_presets.cfg)
- "Android": signed release AAB (`gradle_build/export_format=1`), export path `export/pulse-pop.aab`. Godot applies the export
  format to debug exports too, so a `.apk` target with this preset fails with "Android App Bundle requires the *.aab extension".
- "Android APK": same options with `export_format=0`, for sideload and `adb` tests.
- Both: package `com.pulsepop.game`, min SDK 24, target SDK 36, arm64-v8a and armeabi-v7a, only `permissions/vibrate`, no
  backup, icons from `res://assets/icons/` (192 px legacy, 432 px adaptive foreground, background and monochrome). Tests, docs,
  backend, tools and store files are excluded from the package. Keep `version/code` and `version/name` equal in both presets.
- "iOS": exports an Xcode project; UNTESTED (needs macOS).

## Problems seen and how they were handled
- First Gradle run failed once with HTTP 429 from Maven Central (shared egress). A retry after 20 seconds succeeded; the build
  script commands above can simply be re-run.
- Godot prints "Could not find version of build tools that matches Target SDK, using 35.0.0": harmless, build-tools 35.0.0 is the
  only version installed and it can build for target SDK 36.
- `adb` messages "cannot connect to daemon at tcp:5037" during export are harmless here (no device, no adb server).
- `sdkmanager` now prints a deprecation notice and downloads the new Android CLI; it still installs the packages.

## Before a store release
Use your own upload keystore (keep an offline backup), raise target SDK to the level Google Play requires at that time, play-test the
APK on real hardware, check the store listing (docs/STORE_LISTING.md), and follow docs/RELEASE_CHECKLIST.md. The target SDK 36 in the
preset follows the project brief and may be below Play's requirement when you publish.

## Build check on 2026-12-14
`tools/android_setup.sh` followed by `--export-debug "Android APK"` produced a 165 MB debug APK. `aapt2 dump badging`: targetSdk 36,
compileSdk 35, VIBRATE only, arm64-v8a and armeabi-v7a. `zipalign -c -P 16 4` passed and both native libraries use 16 KB segment
alignment. The AAB was not rebuilt after the target change. Nothing was run on a device.
