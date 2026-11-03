#!/usr/bin/env bash
#
# The orchestrator's own contract check: no device, no toolchain, no app.
#
# It builds a throwaway copy of scripts/ with every delegate stubbed, puts a
# stub `flutter` on PATH, and asserts the promises run_all_tests.sh makes to
# whoever writes a validators.conf row:
#   1. --no-rerun and --parallel are accepted and reach the delegate in the
#      shape it expects
#   2. --skip-native skips exactly one row; --native-only runs exactly one
#   3. an unknown flag still exits 1
#   4. a delegate script that is missing FAILS the run instead of skipping it
#   5. the command lines in this repo's own validators.conf run clean, and a
#      config naming none of them fails this check instead of passing it
#
# A runner that quietly skips its suite is the failure mode the validators
# doctrine exists to stop, and it is invisible until something checks for it.
#
#   ./scripts/selftest_all_tests_runner.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

RUNNER="$WORK/scripts/run_all_tests.sh"
CALLS="$WORK/calls.txt"
DELEGATES=({{#native_tests}}run_native_unit_tests.sh {{/native_tests}}{{#integration_tests}}run_integration_tests.sh{{/integration_tests}})

FAILURES=0

check() { # description, expected-status, actual-status
  if [ "$2" = "$3" ]; then
    echo "  ✓ $1"
  else
    echo "  ✗ $1 — expected exit $2, got $3"
    FAILURES=$((FAILURES + 1))
  fi
}

contains() { # description, needle, file
  if grep -qF -- "$2" "$3"; then
    echo "  ✓ $1"
  else
    echo "  ✗ $1 — '$2' not in $(cat "$3")"
    FAILURES=$((FAILURES + 1))
  fi
}

absent() { # description, needle, file
  if grep -qF -- "$2" "$3"; then
    echo "  ✗ $1 — '$2' is in $(cat "$3")"
    FAILURES=$((FAILURES + 1))
  else
    echo "  ✓ $1"
  fi
}

# A throwaway scripts/ holding the runner under test and only the delegates
# named here — the missing-delegate case leaves one out on purpose. chmod is
# ours because a brick renders files without their executable bit.
stub_tree() { # delegate file names
  rm -rf "$WORK/scripts" "$WORK/bin" "$WORK/test_logs"
  mkdir -p "$WORK/scripts" "$WORK/bin"
  cp "$SCRIPT_DIR/run_all_tests.sh" "$WORK/scripts/"
  chmod +x "$RUNNER"
  : >"$CALLS"
  local name
  for name in "$@"; do
    cat >"$WORK/scripts/$name" <<STUB
#!/usr/bin/env bash
printf '%s %s\n' "$name" "\$*" >>"$CALLS"
exit 0
STUB
    chmod +x "$WORK/scripts/$name"
  done
  cat >"$WORK/bin/flutter" <<STUB
#!/usr/bin/env bash
printf 'flutter %s\n' "\$*" >>"$CALLS"
exit 0
STUB
  chmod +x "$WORK/bin/flutter"
}

run_runner() { # flags
  PATH="$WORK/bin:$PATH" "$RUNNER" "$@" >"$WORK/out.txt" 2>&1
}

echo "selftest: the default run drives every suite this app ships"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner
check "exits zero" 0 $?
contains "runs the unit suite" "flutter test" "$CALLS"
{{#native_tests}}contains "the native delegate gets the clean-rebuild default" "run_native_unit_tests.sh --rerun" "$CALLS"
{{/native_tests}}
echo "selftest: --no-rerun is accepted and clears the rebuild"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner --no-rerun
check "exits zero" 0 $?
{{#native_tests}}contains "the native delegate still ran" "run_native_unit_tests.sh" "$CALLS"
absent "and got no --rerun" "--rerun" "$CALLS"
{{/native_tests}}
echo "selftest: --parallel is accepted"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner --parallel
check "exits zero" 0 $?
{{#native_tests}}contains "forks an Android branch" "run_native_unit_tests.sh --rerun --skip-ios" "$CALLS"
contains "forks an iOS branch" "run_native_unit_tests.sh --rerun --skip-android" "$CALLS"
{{/native_tests}}{{#native_tests}}
echo "selftest: --skip-native skips only the native row"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner --skip-native
check "exits zero" 0 $?
absent "the native delegate did not run" "run_native_unit_tests.sh" "$CALLS"
contains "the unit suite still ran" "flutter test" "$CALLS"

echo "selftest: --native-only runs only the native row"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner --native-only
check "exits zero" 0 $?
contains "the native delegate ran" "run_native_unit_tests.sh" "$CALLS"
absent "the unit suite did not" "flutter test" "$CALLS"

echo "selftest: a missing delegate fails the run, it does not skip it"
stub_tree {{#integration_tests}}run_integration_tests.sh{{/integration_tests}}
run_runner
check "exits non-zero" 1 $?
contains "names the missing script" "run_native_unit_tests.sh" "$WORK/out.txt"
{{/native_tests}}
echo "selftest: an unknown flag is still an error"
stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
run_runner --no-such-flag
check "exits non-zero" 1 $?
contains "names the option" "Unknown option: --no-such-flag" "$WORK/out.txt"

echo "selftest: every validators.conf row that calls this runner runs clean"
ROWS_CHECKED=0
while IFS= read -r row; do
  [ -n "$row" ] || continue
  ROWS_CHECKED=$((ROWS_CHECKED + 1))
  stub_tree ${DELEGATES[@]+"${DELEGATES[@]}"}
  # The row verbatim, with only the runner's path redirected into the stub
  # tree: the flags are the repo's own, byte for byte.
  PATH="$WORK/bin:$PATH" sh -c "${row/.\/scripts\/run_all_tests.sh/$RUNNER}" \
    >"$WORK/out.txt" 2>&1
  check "$row" 0 $?
  absent "no flag was rejected" "Unknown option" "$WORK/out.txt"
done <<ROWS
$(grep -v '^#' "$PROJECT_ROOT/validators.conf" \
  | grep -F './scripts/run_all_tests.sh' \
  | cut -d'|' -f3- | sed 's/^ *//;s/ *$//')
ROWS

# Zero rows checked is a failed check, not a pass: a validators.conf that names
# this runner nowhere means every promise above went unverified against the
# flags the repo actually passes.
if [ "$ROWS_CHECKED" -eq 0 ]; then
  echo "  ✗ no validators.conf row calls ./scripts/run_all_tests.sh"
  FAILURES=$((FAILURES + 1))
fi

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES selftest check(s) failed" >&2; exit 1; }
echo "selftest: all checks passed"
