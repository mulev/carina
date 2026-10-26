#!/usr/bin/env bash
#
# Runs Carina Garden's integration suites on a real device or simulator.
#
#   ./scripts/run_integration_tests.sh [--device <id>] [--verbose]
#
# Everything under integration_test/ runs from all_tests.dart in one app boot.
# The `fixtures` flavor is always named, because the fixture assets are gated
# on it and a build without it cannot load them.
#
# A missing device is a FAILURE, never a skip: a suite that did not run has
# proved nothing, and a runner that exits 0 anyway turns a validator row into
# a lie. Boot a simulator or attach a device, or pass --skip-integration to
# scripts/run_all_tests.sh, which is a skip the caller asked for.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$PROJECT_ROOT/test_logs"

DEVICE=""
VERBOSE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --device)  DEVICE="$2"; shift 2 ;;
    --verbose) VERBOSE=true; shift ;;
    --help|-h) sed -n '3,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

cd "$PROJECT_ROOT" || exit 1
mkdir -p "$LOG_DIR"

if [ -z "$DEVICE" ]; then
  # The first device flutter reports that is not a desktop or web target: an
  # integration suite for a phone app proves nothing on a web renderer.
  DEVICE="$(flutter devices --machine 2>/dev/null \
    | sed -n 's/.*"id" *: *"\([^"]*\)".*/\1/p' \
    | grep -v -E '^(chrome|edge|web-server|macos|linux|windows)$' \
    | head -1)"
fi

if [ -z "$DEVICE" ]; then
  echo "NOT RUN — no device found." >&2
  echo "  Boot a simulator or attach a device, then re-run." >&2
  echo "  To leave this suite out on purpose:" >&2
  echo "    ./scripts/run_all_tests.sh --skip-integration" >&2
  exit 1
fi

echo "Integration tests on $DEVICE"
LOG="$LOG_DIR/integration_${DEVICE//[^A-Za-z0-9]/_}.log"

if [ "$VERBOSE" = true ]; then
  flutter test integration_test/all_tests.dart --flavor fixtures -d "$DEVICE" 2>&1 | tee "$LOG"
  exit "${PIPESTATUS[0]}"
fi

flutter test integration_test/all_tests.dart --flavor fixtures -d "$DEVICE" >"$LOG" 2>&1
STATUS=$?
[ "$STATUS" -eq 0 ] || { echo "Integration tests failed — see $LOG" >&2; tail -30 "$LOG" >&2; }
exit "$STATUS"
