#!/usr/bin/env bash
# The stand-ins these tests write expand $* and their variables when they
# run, not here.
# shellcheck disable=SC2016
# Tests for tests/run.sh, run in a copy of the repository layout with
# stand-ins for pnpm, shellcheck, and the shell tests. They need no
# network, no credentials, and no real toolchain.
#
# Usage: bash <this file>
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"
SOURCE_SCRIPT="$REPO_ROOT/tests/run.sh"

passed=0
failed=0
pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }

# A stand-in shell test that records that it ran and exits with $2.
shell_test() {
  mkdir -p "$(dirname "$1")"
  printf '#!/usr/bin/env bash\necho "ran %s" >>"$LOG"\nexit %s\n' "${1#"$R"/}" "$2" >"$1"
  chmod +x "$1"
}

setup() {
  WORK="$(mktemp -d)"; R="$WORK/repo"; LOG="$WORK/calls.log"; export LOG
  mkdir -p "$R/tests"
  cp "$SOURCE_SCRIPT" "$R/tests/run.sh"
  shell_test "$R/tests/gateway/ok_test.sh" 0
  shell_test "$R/tests/devops/also_ok_test.sh" 0
  shell_test "$R/tests/deployed/dev.sh" 0
  shell_test "$R/tests/deployed/gateway_test.sh" 0
  shell_test "$R/tests/fr/FR-00009/new_test.sh" 1
  shell_test "$R/tests/lib/helper_test.sh" 0
  mkdir -p "$R/tests/client"
  printf '#!/usr/bin/env bash\necho "client_test $*" >>"$LOG"\nexit 0\n' >"$R/tests/client/client_test.sh"
  chmod +x "$R/tests/client/client_test.sh"
  BIN="$WORK/bin"; SYSBIN="$WORK/sysbin"; mkdir -p "$BIN" "$SYSBIN"
  # Only basic system tools besides the stand-ins, so this machine's real
  # pnpm and ShellCheck are never found.
  local tool
  for tool in bash env find sort sed tail grep cat dirname mkdir rm; do
    ln -s "$(command -v "$tool")" "$SYSBIN/$tool"
  done
  printf '#!/usr/bin/env bash\necho "pnpm $* DD_FR=${DD_FR:-}" >>"$LOG"\nexit ${PNPM_EXIT:-0}\n' >"$BIN/pnpm"
  printf '#!/usr/bin/env bash\necho "shellcheck $*" >>"$LOG"\nexit 0\n' >"$BIN/shellcheck"
  chmod +x "$BIN"/*
  : >"$LOG"
}
teardown() { rm -rf "$WORK"; unset PNPM_EXIT; }
run() { OUT="$(cd "$WORK" && env PATH="$BIN:$SYSBIN" CLOUDFLARE_API_KEY=secret-key-value bash "$R/tests/run.sh" "$@" 2>&1)"; STATUS=$?; }
ran() { grep -qF -- "$1" "$LOG"; }

setup
name="run.sh runs every part of the general suite and exits 0 when nothing failed"
run
if [ "$STATUS" = 0 ] && ran "pnpm test" && ran "pnpm run typecheck" && ran "pnpm run test:e2e" && ran "shellcheck" \
  && ran "ran tests/gateway/ok_test.sh" && ran "ran tests/devops/also_ok_test.sh"; then pass "$name"
else fail "$name" "status $STATUS; $(cat "$LOG"); $OUT"; fi
teardown

setup
name="run.sh never runs tests/fr/, tests/deployed/, or tests/lib/"
run
if ! ran "ran tests/fr/" && ! ran "ran tests/deployed/" && ! ran "ran tests/lib/" && ! ran "DD_FR=0"; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="a failing part makes the run fail, and the other parts still run"
shell_test "$R/tests/gateway/broken_test.sh" 1
run
if [ "$STATUS" = 1 ] && ran "ran tests/devops/also_ok_test.sh" && ran "shellcheck" && printf '%s' "$OUT" | grep -q "^FAIL.*broken_test.sh"; then pass "$name"
else fail "$name" "status $STATUS; $OUT"; fi
teardown

setup
name="a shell test that reports blocked (exit 2) is blocked, not failed"
shell_test "$R/tests/infra/needs_creds_test.sh" 2
run
if [ "$STATUS" = 2 ] && printf '%s' "$OUT" | grep -q "^BLOCKED.*needs_creds_test.sh"; then pass "$name"
else fail "$name" "status $STATUS; $OUT"; fi
teardown

setup
name="a missing tool makes its part blocked, not failed"
rm "$BIN/pnpm" "$BIN/shellcheck"
run
if [ "$STATUS" = 2 ] && printf '%s' "$OUT" | grep -q "^BLOCKED.*vitest" && printf '%s' "$OUT" | grep -q "^BLOCKED.*shellcheck" \
  && ran "ran tests/gateway/ok_test.sh"; then pass "$name"
else fail "$name" "status $STATUS; $OUT"; fi
teardown

setup
name="--fr runs only that Feature Request's tests, and Vitest with DD_FR set"
run --fr 9
if [ "$STATUS" = 1 ] && ran "ran tests/fr/FR-00009/new_test.sh" && ! ran "ran tests/gateway/" \
  && ran "DD_FR=9" && ! ran "pnpm run typecheck"; then pass "$name"
else fail "$name" "status $STATUS; $(cat "$LOG")"; fi
teardown

setup
name="--fr runs that Feature Request's Godot client tests when it has any"
mkdir -p "$R/apps/game-client/tests/fr/FR-00009"
run --fr 9
if ran "client_test res://tests/fr/FR-00009/"; then pass "$name"; else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="--fr refuses a value that is not a number"
run --fr "9; rm -rf /"
if [ "$STATUS" -ne 0 ] && [ ! -s "$LOG" ]; then pass "$name"; else fail "$name" "status $STATUS; $(cat "$LOG")"; fi
teardown

setup
name="the summary counts passed, failed, and blocked parts, and no credential is printed"
shell_test "$R/tests/infra/needs_creds_test.sh" 2
run
if printf '%s' "$OUT" | grep -qE "^Summary: [0-9]+ passed, 0 failed, 1 blocked" && ! printf '%s' "$OUT" | grep -q "secret-key-value"; then pass "$name"
else fail "$name" "$OUT"; fi
teardown

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
