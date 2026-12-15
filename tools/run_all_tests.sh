#!/usr/bin/env bash
# Runs every check and writes docs/TEST_REPORT.md with timestamp and commit id.
# Exit code is non-zero if any step fails. Nothing is suppressed.
set -uo pipefail
cd "$(dirname "$0")/.."
GAMES="${PULSE_SIM_GAMES:-2000}"
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
DIRTY=""; git diff --quiet 2>/dev/null || DIRTY=" (uncommitted changes present)"
STAMP="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
LOG="$(mktemp -d)" || exit 1
trap 'rm -rf -- "$LOG"' EXIT
declare -A STATUS RESULT
run() {  # name, command...
  local name="$1"; shift
  if "$@" >"$LOG/$name.log" 2>&1; then STATUS[$name]="PASS"; else STATUS[$name]="FAIL"; fi
}
run import godot --headless --path . --import
if grep -E "SCRIPT ERROR|Parse Error" "$LOG/import.log" >/dev/null; then STATUS[import]="FAIL"; fi
PULSE_SIM_GAMES="$GAMES" PULSE_SIM2_GAMES="${PULSE_SIM2_GAMES:-1200}" run unit_sim godot --headless --path . -s tests/run_tests.gd
run ui_smoke godot --headless --path . res://tests/ui_smoke.tscn
run online_http godot --headless --path . -s tests/online_http_test.gd
run lint gdlint scripts tests
RESULT[unit_sim]="$(grep -E '^Result:' "$LOG/unit_sim.log" | tail -1)"
RESULT[ui_smoke]="$(grep -E 'UI smoke:' "$LOG/ui_smoke.log" | tail -1)"
# Godot keeps running after a runtime script error and exits 0, so a crash inside a test would pass silently.
for n in unit_sim ui_smoke online_http; do
  if grep -E "SCRIPT ERROR|Parse Error" "$LOG/$n.log" >/dev/null; then STATUS[$n]="FAIL"; fi
done
# A silent early exit is not a successful test run, even with a zero exit status.
grep -Eq '^Result: [1-9][0-9]* passed, 0 failed ' "$LOG/unit_sim.log" || STATUS[unit_sim]="FAIL"
grep -Eq '^UI smoke: [1-9][0-9]* checks, 0 failed$' "$LOG/ui_smoke.log" || STATUS[ui_smoke]="FAIL"
grep -Eq '^Online HTTP: [1-9][0-9]* passed, 0 failed$' "$LOG/online_http.log" || STATUS[online_http]="FAIL"
for n in unit_sim ui_smoke online_http; do
  if grep -q '  FAIL:' "$LOG/$n.log"; then STATUS[$n]="FAIL"; fi
done
{
  echo "# Test report"
  echo
  echo "Generated: $STAMP"
  echo "Commit: $COMMIT$DIRTY"
  echo "Godot: $(godot --version 2>/dev/null)"
  echo "Simulated games: $GAMES"
  echo
  for n in import unit_sim ui_smoke online_http lint; do
    echo "- $n: ${STATUS[$n]} ${RESULT[$n]:-}"
  done
  echo
  echo "Only the steps listed here were run. Real-device, audio-output and performance tests are not part of this script."
} > docs/TEST_REPORT.md || exit 1
cat docs/TEST_REPORT.md
failed=0
for n in import unit_sim ui_smoke online_http lint; do
  if [ "${STATUS[$n]}" != "PASS" ]; then
    echo "---- $n log tail ----"
    tail -30 "$LOG/$n.log"
    failed=1
  fi
done
exit "$failed"
