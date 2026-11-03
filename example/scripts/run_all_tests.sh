#!/usr/bin/env bash
#
# Runs every Carina Garden suite in one shot and prints one summary.
#
#   1. Unit / widget tests — flutter test (fast, headless)
#   2. Integration tests   — scripts/run_integration_tests.sh (needs a device)
#
# Suites run fastest-first and, by default, every suite runs even if an
# earlier one fails; the table at the end shows each suite's status, duration
# and log file. The exit code is non-zero if any suite that ran failed.
#
# A suite that could not run is a FAILURE, not a skip — "no device found" means
# the check the stage promised did not execute. Only a skip the caller asked
# for exits 0.
#
# Usage:
#   ./scripts/run_all_tests.sh [options]
#
#   --skip-unit           Skip the flutter unit/widget tests
#   --skip-integration    Skip the integration tests
#   --integration-only    Run only the integration tests
#   --unit-only           Run only the unit/widget tests
#   --fail-fast           Stop after the first failing suite
#   --verbose             Stream full tool output
#   --help, -h            Show this help and exit

set -uo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$PROJECT_ROOT/test_logs"

SKIP_UNIT=false
SKIP_INTEGRATION=false
FAIL_FAST=false
VERBOSE=false

usage() { sed -n '3,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

while [[ $# -gt 0 ]]; do
  case $1 in
    --skip-unit)        SKIP_UNIT=true;        shift ;;
    --skip-integration) SKIP_INTEGRATION=true; shift ;;
    --unit-only)        SKIP_INTEGRATION=true; shift ;;
    --integration-only) SKIP_UNIT=true;        shift ;;
    --fail-fast)        FAIL_FAST=true;        shift ;;
    --verbose)          VERBOSE=true;          shift ;;
    --help|-h)          usage ;;
    *) printf "${RED}Unknown option: %s${NC}\n" "$1" >&2; exit 1 ;;
  esac
done

mkdir -p "$LOG_DIR"
cd "$PROJECT_ROOT" || exit 1

NAMES=(); STATUSES=(); DURATIONS=(); LOGS=()
OVERALL=0

run_suite() { # name, log file, command...
  local name="$1" log="$LOG_DIR/$2"; shift 2
  local started ended status
  printf "${YELLOW}▶ %s${NC}\n" "$name"
  started=$(date +%s)
  if [ "$VERBOSE" = true ]; then
    "$@" 2>&1 | tee "$log"; status=${PIPESTATUS[0]}
  else
    "$@" >"$log" 2>&1; status=$?
  fi
  ended=$(date +%s)
  NAMES+=("$name"); DURATIONS+=("$((ended - started))s"); LOGS+=("$log")
  if [ "$status" -eq 0 ]; then
    STATUSES+=("PASS"); printf "${GREEN}  ✓ %s${NC}\n" "$name"
  else
    STATUSES+=("FAIL"); OVERALL=1
    printf "${RED}  ✗ %s — see %s${NC}\n" "$name" "$log"
    tail -20 "$log" >&2
    [ "$FAIL_FAST" = true ] && summary_and_exit
  fi
}

summary_and_exit() {
  echo ""
  printf "%-22s %-6s %-8s %s\n" "SUITE" "RESULT" "TIME" "LOG"
  for i in "${!NAMES[@]}"; do
    printf "%-22s %-6s %-8s %s\n" \
      "${NAMES[$i]}" "${STATUSES[$i]}" "${DURATIONS[$i]}" "${LOGS[$i]}"
  done
  echo ""
  exit "$OVERALL"
}

# Deliberately flavorless: flutter_tester selects no Gradle variant and no Xcode
# configuration, and these suites need none of the assets `fixtures` gates.
[ "$SKIP_UNIT" = true ] || run_suite "unit / widget" unit.log flutter test

if [ "$SKIP_INTEGRATION" != true ]; then
  run_suite "integration" integration.log "$SCRIPT_DIR/run_integration_tests.sh"
fi

if [ ${#NAMES[@]} -eq 0 ]; then
  echo "Nothing ran — every suite was skipped by a flag." >&2
  exit 1
fi

summary_and_exit
