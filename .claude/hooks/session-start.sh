#!/bin/bash
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

GODOT_VERSION="4.5-stable"
GODOT_DIR="/opt/godot"
GODOT_BIN="$GODOT_DIR/Godot_v${GODOT_VERSION}_linux.x86_64"

# Godot 4 (nur wenn die gewuenschte Version fehlt)
if [ ! -x "$GODOT_BIN" ]; then
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  rm -rf "$GODOT_DIR"
  mkdir -p "$GODOT_DIR"
  unzip -oq "$tmp/godot.zip" -d "$GODOT_DIR"
  chmod +x "$GODOT_BIN"
  rm -rf "$tmp"
fi
ln -sf "$GODOT_BIN" /usr/local/bin/godot

# GDScript-Werkzeuge (gdparse, gdlint, gdformat) ins System-Python
pyhashes="$(python3 -I -c 'import sysconfig; print(sysconfig.get_path("purelib"))')/.session-start.sha256"
if ! sha256sum --check --status "$pyhashes" 2>/dev/null; then
  rm -f "$pyhashes"
  python3 -m pip install --quiet "gdtoolkit>=4,<5"
  sha256sum .claude/hooks/session-start.sh > "$pyhashes" || rm -f "$pyhashes"
fi
