#!/usr/bin/env bash
#
# Runs every {{{display_name}}} suite in one shot and prints one summary.
#
#   1. Unit / widget tests — flutter test (fast, headless)
{{#native_tests}}#   2. Native unit tests   — scripts/run_native_unit_tests.sh (Android + iOS)
{{/native_tests}}{{#integration_tests}}#   3. Integration tests   — scripts/run_integration_tests.sh (needs a device)
{{/integration_tests}}#
# Suites run fastest-first and, by default, every suite runs even if an
# earlier one fails; the table at the end shows each suite's status, duration
# and log file. The exit code is non-zero if any suite that ran failed.
#
# A suite that could not run is a FAILURE, not a skip — "no device found" and
# "delegate script missing" both mean the check the stage promised did not
# execute. Only a skip the caller asked for exits 0.
#
# Usage:
#   ./scripts/run_all_tests.sh [options]
#
# Suite selection:
#   --skip-unit           Skip the flutter unit/widget tests
{{#native_tests}}#   --skip-native         Skip the native (Android + iOS) unit tests
#   --native-only         Run only the native unit tests
{{/native_tests}}{{#integration_tests}}#   --skip-integration    Skip the integration tests
#   --integration-only    Run only the integration tests
{{/integration_tests}}#   --unit-only           Run only the unit/widget tests
#
# Platform selection:
#   --skip-android        Skip the Android native suite
#   --skip-ios            Skip the iOS native suite
#   --android-device <id> Device the integration suite runs on
#   --ios-device <id>     Simulator udid: the native suite, and the integration
#                         suite when no --android-device was given
#   --ios-class <Class>   Run only one XCTest class (native iOS)
#
# Behaviour:
#   --fail-fast           Stop after the first failing suite
#   --no-rerun            Reuse Android's Gradle build cache (default: clean
#                         rebuild + fresh re-run)
#   --clean               Delete test_logs/ before running
#   --parallel            Run the Android and iOS native suites concurrently
#   --verbose             Stream full tool output
#   --help, -h            Show this help and exit
#
# Every flag parses in every generated app, so a validators.conf row keeps
# working when a platform is added later; a flag for a suite this app does not
# ship is a no-op.

set -uo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$PROJECT_ROOT/test_logs"
{{#native_tests}}
NATIVE_RUNNER="$SCRIPT_DIR/run_native_unit_tests.sh"
{{/native_tests}}
{{#integration_tests}}
INTEGRATION_RUNNER="$SCRIPT_DIR/run_integration_tests.sh"
{{/integration_tests}}

SKIP_UNIT=false
SKIP_NATIVE=false
SKIP_INTEGRATION=false
SKIP_ANDROID=false
SKIP_IOS=false
ANDROID_DEVICE=""
IOS_DEVICE=""
IOS_CLASS=""
FAIL_FAST=false
RERUN=true
CLEAN=false
VERBOSE=false
PARALLEL=false

# The doc block above, minus its leading '# '. Reading to the first blank line
# instead of a fixed range keeps this right whatever the template rendered.
usage() { sed -n '3,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

while [[ $# -gt 0 ]]; do
  case $1 in
    --skip-unit)        SKIP_UNIT=true;        shift ;;
    --skip-native)      SKIP_NATIVE=true;      shift ;;
    --skip-integration) SKIP_INTEGRATION=true; shift ;;
    --unit-only)        SKIP_NATIVE=true; SKIP_INTEGRATION=true; shift ;;
    --native-only)      SKIP_UNIT=true; SKIP_INTEGRATION=true;   shift ;;
    --integration-only) SKIP_UNIT=true; SKIP_NATIVE=true;        shift ;;
    --skip-android)     SKIP_ANDROID=true;     shift ;;
    --skip-ios)         SKIP_IOS=true;         shift ;;
    --android-device)   ANDROID_DEVICE="${2:?--android-device needs a device id}"; shift 2 ;;
    --ios-device)       IOS_DEVICE="${2:?--ios-device needs a simulator udid}";    shift 2 ;;
    --ios-class)        IOS_CLASS="${2:?--ios-class needs a class name}";          shift 2 ;;
    --fail-fast)        FAIL_FAST=true;        shift ;;
    --no-rerun)         RERUN=false;           shift ;;
    --clean)            CLEAN=true;            shift ;;
    --verbose)          VERBOSE=true;          shift ;;
    --parallel)         PARALLEL=true;         shift ;;
    --help|-h)          usage ;;
    *) printf "${RED}Unknown option: %s${NC}\n" "$1" >&2; exit 1 ;;
  esac
done

# Each flag goes to the delegate that implements it. The rendered integration
# runner takes one --device, so --android-device wins it when both device flags
# are given; --ios-device still names the simulator the native suite uses.
NATIVE_ARGS=()
INTEGRATION_ARGS=()

[ "$SKIP_ANDROID" = true ] && NATIVE_ARGS+=(--skip-android)
[ "$SKIP_IOS" = true ] && NATIVE_ARGS+=(--skip-ios)
[ -n "$IOS_CLASS" ] && NATIVE_ARGS+=(--ios-class "$IOS_CLASS")
[ -n "$IOS_DEVICE" ] && NATIVE_ARGS+=(--ios-device "$IOS_DEVICE")
# Inverted default: a clean rebuild is the default and --no-rerun reuses the
# cache, so the delegate only ever sees the positive form.
[ "$RERUN" = true ] && NATIVE_ARGS+=(--rerun)
if [ -n "$ANDROID_DEVICE" ]; then
  INTEGRATION_ARGS+=(--device "$ANDROID_DEVICE")
elif [ -n "$IOS_DEVICE" ]; then
  INTEGRATION_ARGS+=(--device "$IOS_DEVICE")
fi
if [ "$VERBOSE" = true ]; then
  NATIVE_ARGS+=(--verbose)
  INTEGRATION_ARGS+=(--verbose)
fi

[ "$CLEAN" = true ] && rm -rf "$LOG_DIR"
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

# A delegate that is not there did not run its suite, so it is a FAIL row and
# not a silent skip — the summary has to say which script is missing.
record_missing() { # name, path
  NAMES+=("$1"); STATUSES+=("FAIL"); DURATIONS+=("0s"); LOGS+=("$2 (missing)")
  OVERALL=1
  printf "${RED}  ✗ %s — %s is missing or not executable${NC}\n" "$1" "$2" >&2
  [ "$FAIL_FAST" = true ] && summary_and_exit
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
{{#native_tests}}
# --parallel forks the native suite's two platforms and nothing else. The
# integration runner drives a single device, so a second concurrent integration
# run would fight it for that device: one device, one integration run is this
# runner's ceiling, not an oversight. Each branch writes its own log and the
# logs replay in a fixed Android→iOS order, so the transcript is the same
# whichever branch finished first.
#
# `cmd & wait $pid` propagates each branch's exit status, so a failing Android
# branch neither masks nor short-circuits iOS — no status files, no `wait -n`.
run_native_parallel() {
  local android_log="$LOG_DIR/native_android.log"
  local ios_log="$LOG_DIR/native_ios.log"
  : >"$android_log"; : >"$ios_log"
  # ${a[@]+"${a[@]}"}: an empty array under `set -u` is an unbound variable in
  # bash 3.2, which is what macOS ships — and --no-rerun alone empties this one.
  "$NATIVE_RUNNER" ${NATIVE_ARGS[@]+"${NATIVE_ARGS[@]}"} --skip-ios >"$android_log" 2>&1 &
  local android_pid=$!
  "$NATIVE_RUNNER" ${NATIVE_ARGS[@]+"${NATIVE_ARGS[@]}"} --skip-android >"$ios_log" 2>&1 &
  local ios_pid=$!
  local rc=0
  wait "$android_pid" || rc=1
  wait "$ios_pid" || rc=1
  cat "$android_log" "$ios_log"
  return $rc
}

# True when a parallel native dispatch is both asked for and possible.
native_in_parallel() {
  [ "$PARALLEL" = true ] && [ "$SKIP_ANDROID" = false ] && [ "$SKIP_IOS" = false ]
}
{{/native_tests}}
[ "$SKIP_UNIT" = true ] || run_suite "unit / widget" unit.log flutter test
{{#native_tests}}
if [ "$SKIP_NATIVE" != true ]; then
  if [ ! -x "$NATIVE_RUNNER" ]; then
    record_missing "native unit" "$NATIVE_RUNNER"
  elif native_in_parallel; then
    run_suite "native unit" native.log run_native_parallel
  else
    run_suite "native unit" native.log \
      "$NATIVE_RUNNER" ${NATIVE_ARGS[@]+"${NATIVE_ARGS[@]}"}
  fi
fi
{{/native_tests}}
{{#integration_tests}}
if [ "$SKIP_INTEGRATION" != true ]; then
  if [ ! -x "$INTEGRATION_RUNNER" ]; then
    record_missing "integration" "$INTEGRATION_RUNNER"
  else
    run_suite "integration" integration.log \
      "$INTEGRATION_RUNNER" ${INTEGRATION_ARGS[@]+"${INTEGRATION_ARGS[@]}"}
  fi
fi
{{/integration_tests}}
if [ ${#NAMES[@]} -eq 0 ]; then
  echo "Nothing ran — every suite was skipped by a flag." >&2
  exit 1
fi

summary_and_exit
