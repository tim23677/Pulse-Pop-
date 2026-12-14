#!/usr/bin/env bash
# Sets up everything needed to export an Android package with Godot 4.5 on Linux.
# Idempotent and non-interactive: re-running skips what already exists.
#
#   tools/android_setup.sh            # install SDK, export templates, debug keystore, Godot editor settings
#
# Installs (outside the repository, nothing here is committed):
#   ~/android-sdk                                     Android command-line tools, platform-tools, build-tools, platform, NDK, CMake
#   ~/.local/share/godot/export_templates/4.5.stable  official Godot 4.5-stable export templates (SHA-512 verified)
#   ~/.android/debug.keystore                         DEBUG keystore for test builds only (never for the store)
#   ~/.config/godot/editor_settings-4.5.tres          Android SDK / JDK / debug keystore paths
#
# Required versions come from https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_android.html:
#   OpenJDK 17+, platform-tools 35.0.0+, build-tools 35.0.0 and 36.0.0, platforms android-35 (compile) and android-36 (target), cmdline-tools latest,
#   CMake 3.10.2.4988404, NDK r28b (28.1.13356709).
# Only official hosts are used: dl.google.com and github.com/godotengine. TLS verification is never disabled.
set -euo pipefail

GODOT_VERSION="${GODOT_VERSION:-4.5-stable}"
GODOT_TEMPLATE_DIR_NAME="${GODOT_VERSION/-/.}"            # 4.5-stable -> 4.5.stable
SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/android-sdk}"
CMDLINE_BUILD="17093898"                                   # commandlinetools-linux-<build>_latest.zip
CMDLINE_SHA1="004febf4fc1c08a429c3a8bb9811ce5b48c69652"    # from https://dl.google.com/android/repository/repository2-3.xml
BUILD_TOOLS="36.0.0"            # target SDK of the export presets
PLATFORM="android-36"
COMPILE_BUILD_TOOLS="35.0.0"    # what the Godot 4.5 Gradle template compiles with
COMPILE_PLATFORM="android-35"
CMAKE="3.10.2.4988404"
NDK="28.1.13356709"
TEMPLATES_DIR="$HOME/.local/share/godot/export_templates/$GODOT_TEMPLATE_DIR_NAME"
KEYSTORE="$HOME/.android/debug.keystore"
SETTINGS="$HOME/.config/godot/editor_settings-4.5.tres"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/pulsepop-android-setup"
mkdir -p "$CACHE"

log() { printf '== %s\n' "$*"; }
need() { command -v "$1" >/dev/null 2>&1 || { echo "missing required tool: $1" >&2; exit 1; }; }
for t in curl unzip keytool sha1sum sha512sum java; do need "$t"; done

JAVA_HOME_DIR="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"
java -version 2>&1 | grep -v '^Picked up' | head -1

# ---- 1. Android command-line tools ------------------------------------------------------------------------
SDKMANAGER="$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SDKMANAGER" ]; then
  log "downloading Android command-line tools $CMDLINE_BUILD"
  zip="$CACHE/commandlinetools-linux-${CMDLINE_BUILD}_latest.zip"
  [ -f "$zip" ] || curl -fL --retry 3 -o "$zip" "https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_BUILD}_latest.zip"
  echo "$CMDLINE_SHA1  $zip" | sha1sum -c -
  tmp="$(mktemp -d)"
  unzip -q "$zip" -d "$tmp"
  mkdir -p "$SDK_ROOT/cmdline-tools"
  rm -rf "$SDK_ROOT/cmdline-tools/latest"
  mv "$tmp/cmdline-tools" "$SDK_ROOT/cmdline-tools/latest"
  rm -rf "$tmp"
else
  log "command-line tools already installed"
fi

# ---- 2. Licences and SDK packages -------------------------------------------------------------------------
log "accepting Android SDK licences"
yes | "$SDKMANAGER" --sdk_root="$SDK_ROOT" --licenses >/dev/null 2>&1 || true   # 'yes' ends with SIGPIPE; success is checked below
log "installing SDK packages"
"$SDKMANAGER" --sdk_root="$SDK_ROOT" "platform-tools" "build-tools;$BUILD_TOOLS" "platforms;$PLATFORM" \
  "build-tools;$COMPILE_BUILD_TOOLS" "platforms;$COMPILE_PLATFORM" \
  "cmdline-tools;latest" "cmake;$CMAKE" "ndk;$NDK"
for p in "platform-tools/adb" "build-tools/$BUILD_TOOLS/apksigner" "platforms/$PLATFORM/android.jar" "platforms/$COMPILE_PLATFORM/android.jar" "build-tools/$COMPILE_BUILD_TOOLS/apksigner" "ndk/$NDK/source.properties"; do
  [ -e "$SDK_ROOT/$p" ] || { echo "SDK package incomplete, missing $SDK_ROOT/$p" >&2; exit 1; }
done

# ---- 3. Godot export templates ----------------------------------------------------------------------------
if [ -f "$TEMPLATES_DIR/android_release.apk" ] && [ -f "$TEMPLATES_DIR/version.txt" ]; then
  log "export templates already installed in $TEMPLATES_DIR"
else
  log "downloading Godot $GODOT_VERSION export templates"
  base="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION"
  tpz="$CACHE/Godot_v${GODOT_VERSION}_export_templates.tpz"
  sums="$CACHE/SHA512-SUMS-$GODOT_VERSION.txt"
  curl -fL --retry 3 -o "$sums" "$base/SHA512-SUMS.txt"
  [ -f "$tpz" ] || curl -fL --retry 3 -o "$tpz" "$base/Godot_v${GODOT_VERSION}_export_templates.tpz"
  expected="$(awk -v f="Godot_v${GODOT_VERSION}_export_templates.tpz" '$2==f {print $1}' "$sums")"
  [ -n "$expected" ] || { echo "no checksum for templates in SHA512-SUMS.txt" >&2; exit 1; }
  echo "$expected  $tpz" | sha512sum -c -
  tmp="$(mktemp -d)"
  unzip -q "$tpz" -d "$tmp"
  mkdir -p "$TEMPLATES_DIR"
  cp -a "$tmp/templates/." "$TEMPLATES_DIR/"
  rm -rf "$tmp"
fi

# ---- 4. Debug keystore (test builds only) -----------------------------------------------------------------
if [ -f "$KEYSTORE" ]; then
  log "debug keystore already exists: $KEYSTORE"
else
  log "creating debug keystore (well-known debug password, NOT for release)"
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -v -keystore "$KEYSTORE" -storepass android -alias androiddebugkey -keypass android \
    -keyalg RSA -keysize 2048 -validity 9999 -dname "CN=Android Debug,O=Android,C=US" 2>&1 | grep -v '^Picked up' | tail -2
fi

# ---- 5. Godot editor settings -----------------------------------------------------------------------------
log "writing Android paths to $SETTINGS"
mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$SETTINGS"
set_setting() {  # key value(quoted for tres)
  local key="$1" val="$2" tmp
  tmp="$(mktemp)"
  grep -v -E "^${key//\//\\/} = " "$SETTINGS" > "$tmp" || true
  printf '%s = %s\n' "$key" "$val" >> "$tmp"
  mv "$tmp" "$SETTINGS"
}
set_setting "export/android/android_sdk_path" "\"$SDK_ROOT\""
set_setting "export/android/java_sdk_path" "\"$JAVA_HOME_DIR\""
set_setting "export/android/debug_keystore" "\"$KEYSTORE\""
set_setting "export/android/debug_keystore_user" "\"androiddebugkey\""
set_setting "export/android/debug_keystore_pass" "\"android\""
set_setting "export/android/force_system_user" "false"
set_setting "export/android/shutdown_adb_on_exit" "true"

# ---- 6. Gradle build template inside the project (needed for AAB / gradle exports) --------------------------
# Equivalent of Project > Install Android Build Template. android/ is git-ignored.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$REPO_ROOT/project.godot" ]; then
  if [ "$(cat "$REPO_ROOT/android/.build_version" 2>/dev/null)" = "$GODOT_TEMPLATE_DIR_NAME" ] && [ -f "$REPO_ROOT/android/build/build.gradle" ]; then
    log "android build template already installed in $REPO_ROOT/android"
  else
    log "installing android build template into $REPO_ROOT/android/build"
    rm -rf "$REPO_ROOT/android/build"
    mkdir -p "$REPO_ROOT/android/build"
    unzip -q "$TEMPLATES_DIR/android_source.zip" -d "$REPO_ROOT/android/build"
    printf '%s' "$GODOT_TEMPLATE_DIR_NAME" > "$REPO_ROOT/android/.build_version"
    : > "$REPO_ROOT/android/build/.gdignore"
  fi
fi

if [ -f "$REPO_ROOT/android/build/build.gradle" ]; then
  "$REPO_ROOT/tools/install_native.sh"
fi

log "done"
cat <<EOF
SDK:        $SDK_ROOT
JDK:        $JAVA_HOME_DIR
Templates:  $TEMPLATES_DIR
Keystore:   $KEYSTORE (debug)
Next:       godot --headless --path . --import
            godot --headless --path . --export-debug "Android" /tmp/pulsepop-debug.apk
EOF
