#!/usr/bin/env bash
# Tests tools/security_check.sh against small throw-away repositories.
# Fake secrets are assembled at runtime so that this file never matches the scanner itself.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

scan() {  # relative path, content -> exit code of the scanner
  local repo="$work/repo"
  rm -rf "$repo"
  mkdir -p "$repo/tools" "$repo/.github/workflows" "$repo/$(dirname "$1")"
  cp "$root/tools/security_check.sh" "$repo/tools/"
  printf 'on: push\n' > "$repo/.github/workflows/test.yml"
  printf '%s\n' "$2" > "$repo/$1"
  git -C "$repo" init -q
  git -C "$repo" add -A
  bash "$repo/tools/security_check.sh" > "$work/out" 2>&1
}

expect() {  # expected exit code, label, path, content
  scan "$3" "$4"
  local got=$?
  if [ "$got" != "$1" ]; then echo "  FAIL: $2 (exit $got, expected $1)"; sed 's/^/    /' "$work/out"; fail=1; fi
}

role="service""_role"
jwt="eyJ""abcdefghijklmnopqrst.abcdefghijklmnopqrst.abcdefghijklmnop"
sbkey="sb_""secret_abcdefghijklmnopqrstuvwxyz012345"
ghkey="gh""p_abcdefghijklmnopqrstuvwxyz0123456789"

expect 0 "markdown may name the role" ".claude/skills/x/SKILL.md" "Never ship the $role key."
expect 0 "docs may name the role" "docs/SECURITY_REVIEW.md" "No $role key in the client."
expect 1 "role in client code is found" "scripts/a.gd" "var k := \"$role\""
expect 1 "role in config is found" "config.json" "{\"role\": \"$role\"}"
expect 1 "JWT in a doc is found" "docs/notes.md" "key $jwt"
expect 1 "JWT in a skill file is found" ".claude/skills/x/SKILL.md" "$jwt"
expect 1 "JWT in the online test is found" "tests/suite_online.gd" "var k := \"$jwt\""
expect 1 "Supabase secret key is found" "scripts/a.gd" "var k := \"$sbkey\""
expect 1 "GitHub token in a doc is found" "docs/notes.md" "$ghkey"
expect 0 "clean repo passes" "scripts/a.gd" "var k := 1"

[ "$fail" = 0 ] && echo "security check test: all cases passed"
exit "$fail"
