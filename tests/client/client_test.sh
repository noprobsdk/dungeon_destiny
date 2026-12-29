#!/usr/bin/env bash
# Runs the Godot client's GUT tests headless.
#
# Uses the Godot 4.6 binary named by $GODOT, or `godot` on PATH. The project is
# imported first, so Godot knows every class_name before the tests load.
#
# Usage: tests/client/client_test.sh [res://tests/fr/FR-<number>/]
#   Without an argument it runs the general suite listed in .gutconfig.json;
#   with one, only the tests in that folder (tests/run.sh --fr).
# Exit status: 0 when every test passes, 1 when any test fails, 2 when Godot is
# not available.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROJECT="$REPO_ROOT/apps/game-client"
GODOT_BIN="${GODOT:-$(command -v godot || true)}"

if [ -z "$GODOT_BIN" ] || [ ! -x "$GODOT_BIN" ]; then
  echo "BLOCKED Godot client tests"
  echo "        Godot is not installed. Set GODOT or put godot on PATH (see devops/README.md)."
  exit 2
fi

case "$("$GODOT_BIN" --headless --version 2>/dev/null)" in
  4.6.*) ;;
  *)
    echo "BLOCKED Godot client tests"
    echo "        $GODOT_BIN is not Godot 4.6."
    exit 2
    ;;
esac

"$GODOT_BIN" --headless --path "$PROJECT" --import >/dev/null 2>&1

# FR-00006: GUT exits 0 when a test script cannot be loaded, so a script with a
# parse error would be skipped silently. Such a run counts as a failure.
output="$(mktemp)"
if [ -n "${1:-}" ]; then
  [[ "$1" =~ ^res://tests/fr/FR-[0-9]{5}/$ ]] || { echo "Usage: tests/client/client_test.sh [res://tests/fr/FR-<number>/]" >&2; exit 64; }
  gut_args=(-gdir="$1" -ginclude_subdirs -gprefix=test_ -gsuffix=.gd -gexit)
else
  gut_args=(-gconfig=res://.gutconfig.json)
fi
"$GODOT_BIN" --headless --path "$PROJECT" -s addons/gut/gut_cmdln.gd "${gut_args[@]}" 2>&1 | tee "$output"
status=${PIPESTATUS[0]}
if grep -q -e "Failed to load script" -e "Parse Error" "$output"; then
  echo
  echo "FAIL    A test or game script could not be loaded (see the errors above)."
  status=1
fi
rm -f "$output"
exit "$status"
