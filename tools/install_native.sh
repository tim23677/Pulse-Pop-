#!/usr/bin/env bash
# Copies the Java part of the Android plugin into the Gradle build template (android/build, not committed).
# Run after the template was installed and before exporting.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -f "$root/android/build/build.gradle" ] || { echo "android build template missing, run tools/android_setup.sh" >&2; exit 1; }
rm -rf "$root/android/build/src/com/pulsepop"
mkdir -p "$root/android/build/src/com"
cp -a "$root/native/android/src/com/pulsepop" "$root/android/build/src/com/"
echo "native Android sources installed"
