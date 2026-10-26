#!/usr/bin/env bash
#
# The integration runner's own contract check: no device, no network, no app.
#
# It stubs `flutter` on PATH and asserts the two promises the runner makes:
#   1. with no device it FAILS and says how to make it pass
#   2. with a device it runs all_tests.dart under the fixtures flavor
#
# A runner that quietly skips its suite is the failure mode the validators
# doctrine exists to stop, and it is invisible until something checks for it.
# That is what this script is.
#
#   ./scripts/selftest_integration_runner.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNNER="$SCRIPT_DIR/run_integration_tests.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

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

make_stub() { # devices-json
  mkdir -p "$WORK/bin"
  cat >"$WORK/bin/flutter" <<STUB
#!/usr/bin/env bash
if [ "\$1" = "devices" ]; then
  echo '$1'
  exit 0
fi
printf '%s\n' "\$*" >>"$WORK/invocations.txt"
exit 0
STUB
  chmod +x "$WORK/bin/flutter"
  : >"$WORK/invocations.txt"
}

echo "selftest: no device available"
make_stub '[]'
PATH="$WORK/bin:$PATH" "$RUNNER" >"$WORK/out.txt" 2>&1
check "exits non-zero" 1 $?
contains "names the way out" "--skip-integration" "$WORK/out.txt"

echo "selftest: one device available"
make_stub '[{"id":"emulator-5554","name":"Pixel"}]'
PATH="$WORK/bin:$PATH" "$RUNNER" >"$WORK/out.txt" 2>&1
check "exits zero" 0 $?
contains "runs every suite" "integration_test/all_tests.dart" "$WORK/invocations.txt"
contains "names the fixtures flavor" "--flavor fixtures" "$WORK/invocations.txt"
contains "targets the device" "-d emulator-5554" "$WORK/invocations.txt"

echo "selftest: desktop and web targets are not integration devices"
make_stub '[{"id":"macos"},{"id":"chrome"}]'
PATH="$WORK/bin:$PATH" "$RUNNER" >"$WORK/out.txt" 2>&1
check "exits non-zero" 1 $?

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES selftest check(s) failed" >&2; exit 1; }
echo "selftest: all checks passed"
