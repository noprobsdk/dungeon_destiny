# shellcheck shell=bash
# Shared helpers for the deployed-environment tests in tests/deployed/.
# Source it; it defines pass, fail, block, field, and the result summary.

passed=0
failed=0
blocked=0

pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }
block() { blocked=$((blocked + 1)); echo "BLOCKED $1"; echo "        $2"; }

# Reads one jq expression from BODY.
field() { printf '%s' "$BODY" | jq -r "$1" 2>/dev/null; }

# Prints the totals and exits: 0 all passed, 1 any failed, 2 any blocked.
finish() {
  echo
  echo "$1: $passed passed, $failed failed, $blocked blocked"
  [ "$failed" -gt 0 ] && exit 1
  [ "$blocked" -gt 0 ] && exit 2
  exit 0
}
