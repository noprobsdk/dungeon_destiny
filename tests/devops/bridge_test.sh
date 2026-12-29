#!/usr/bin/env bash
# The stand-ins these tests write expand $* and their variables when they
# run, not here.
# shellcheck disable=SC2016
# Tests for devops/bridge.sh, run with --once in a copy of the repository
# layout, with stand-ins for adb, git, gh, pnpm, and the repository's scripts.
# They need no device, no network, and no credentials, and change nothing.
#
# Usage: tests/devops/bridge_test.sh
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SOURCE_SCRIPT="$REPO_ROOT/devops/bridge.sh"

passed=0
failed=0
pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }

stub() { # $1: path, $2: extra case lines
  mkdir -p "$(dirname "$1")"
  printf '#!/usr/bin/env bash\necho "%s $*" >>"$LOG"\n%s\n' "$(basename "$1")" "${2:-}" >"$1"
  chmod +x "$1"
}

setup() {
  WORK="$(mktemp -d)"
  R="$WORK/repo"
  LOG="$WORK/calls.log"; export LOG
  mkdir -p "$R/devops" "$R/apps/game-client/build"
  cp "$SOURCE_SCRIPT" "$R/devops/bridge.sh"
  stub "$R/devops/game-client/build-apk.sh"
  stub "$R/devops/logs/tail.sh"
  stub "$R/devops/db/player-query.sh"
  stub "$R/devops/player-identity/check-dev.sh"
  stub "$R/tests/deployed/dev.sh"
  stub "$R/tests/run.sh"
  printf 'export DD_ENV_LOADED=1\n' >"$R/devops/env.sh"
  echo apk >"$R/apps/game-client/build/dungeon-destiny-dev.apk"
  BIN="$WORK/bin"
  stub "$BIN/adb" 'case "$*" in "exec-out screencap -p") printf "\x89PNG-fake" ;; esac'
  stub "$BIN/git" 'case "$1" in rev-parse) [ "$2" = "--abbrev-ref" ] && { [ "$3" = HEAD ] && echo "${FAKE_BRANCH:-main}" || echo "${FAKE_UPSTREAM-origin/main}"; } ;; esac'
  stub "$BIN/gh"
  stub "$BIN/pnpm"
  export ADB="$BIN/adb" PATH="$BIN:$PATH"
  REQ="$R/build/bridge/requests"; RES="$R/build/bridge/responses"; BODIES="$R/build/bridge/bodies"
  mkdir -p "$REQ" "$BODIES"
  : >"$LOG"
}
teardown() { rm -rf "$WORK"; unset FAKE_BRANCH FAKE_UPSTREAM; }
request() { printf '%s\n' "$2" >"$REQ/$1.req"; }
process() { (cd "$WORK" && bash "$R/devops/bridge.sh" --once >/dev/null 2>&1); }
status_of() { sed -n 's/^exit //p' "$RES/$1.out" 2>/dev/null; }
called() { grep -qxF -- "$1" "$LOG"; }

setup
name="bridge: device requests still work (install, start, tap, screenshot, logcat)"
request d1 "install"; request d2 "start"; request d3 "tap 540 1200"; request d4 "screenshot"; request d5 "logcat"
process
if grep -q "^adb install -r $R/apps/game-client/build/dungeon-destiny-dev.apk" "$LOG" \
  && called "adb shell input tap 540 1200" && [ -s "$RES/d4.png" ] \
  && grep -q "^adb logcat -d -s godot:V DDPlayGames:V" "$LOG" \
  && [ "$(status_of d1)$(status_of d2)$(status_of d3)$(status_of d4)" = "0000" ]; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="bridge: push runs git push of the current branch to its upstream, never forced"
request p1 "push"
process
if called "git push origin main" && ! grep -q -- "--force\|-f " "$LOG" && [ "$(status_of p1)" = 0 ]; then pass "$name"
else fail "$name" "$(cat "$LOG"); $(cat "$RES/p1.out" 2>/dev/null)"; fi
teardown

setup
name="bridge: push is refused without an upstream or on a detached HEAD"
export FAKE_UPSTREAM=""
request p1 "push"
process
s1="$(status_of p1)"
export FAKE_UPSTREAM="origin/main" FAKE_BRANCH="HEAD"
request p2 "push"
process
if [ "$s1" != 0 ] && [ "$(status_of p2)" != 0 ] && ! grep -q "^git push" "$LOG"; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="bridge: push takes no arguments"
request p1 "push origin --force"
process
if [ "$(status_of p1)" = 2 ] && ! grep -q "^git push" "$LOG"; then pass "$name"; else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="bridge: issue-comment posts a prepared body file to an issue number"
echo "Recap." >"$BODIES/recap-7.md"
request c1 "issue-comment 7 recap-7"
process
if called "gh issue comment 7 --body-file $R/build/bridge/bodies/recap-7.md" && [ "$(status_of c1)" = 0 ]; then pass "$name"
else fail "$name" "$(cat "$LOG"); $(cat "$RES/c1.out" 2>/dev/null)"; fi
teardown

setup
name="bridge: issue-comment refuses a missing body, a bad issue number, or extra words"
request c1 "issue-comment 7 nothing-here"; request c2 "issue-comment seven recap"; request c3 "issue-comment 7 recap extra"
echo x >"$BODIES/recap.md"
process
if [ "$(status_of c1)" != 0 ] && [ "$(status_of c2)" = 2 ] && [ "$(status_of c3)" = 2 ] && ! grep -q "^gh issue comment" "$LOG"; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="bridge: read-only WSL requests run the repository's own commands"
request w1 "status"; request w2 "test"; request w3 "typecheck"; request w4 "deployed-tests"
request w5 "check-dev"; request w6 "logs 20"; request w7 "player-query accounts"; request w8 "issue-view 7"
request w9 "run-tests"; request w10 "run-tests --fr 7"
process
missing=""
for c in "git status -sb" "pnpm test" "pnpm run typecheck" "dev.sh " "check-dev.sh " "tail.sh -n 20" "player-query.sh accounts" "gh issue view 7" "run.sh " "run.sh --fr 7"; do
  grep -qF -- "$c" "$LOG" || missing="$missing [$c]"
done
if [ -z "$missing" ]; then pass "$name"; else fail "$name" "missing:$missing; log: $(cat "$LOG")"; fi
teardown

setup
name="bridge: player-query runs named queries only, never sql"
request q1 "player-query sql SELECT 1"; request q2 "player-query drop"
process
if [ "$(status_of q1)" = 2 ] && [ "$(status_of q2)" = 2 ] && ! grep -q "player-query.sh" "$LOG"; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

setup
name="bridge: requests that change live state, and unknown or unsafe requests, are refused"
for r in "deploy" "terraform apply" "secret" "migrations-apply" "pull" "uninstall" "tap 1;reboot 2" "status && rm -rf /"; do
  request "x$RANDOM" "$r"
done
process
if ! grep -qvE "^$" "$LOG" && [ "$(grep -l '^exit 2' "$RES"/*.out | wc -l)" -eq 8 ]; then pass "$name"
else fail "$name" "calls: $(cat "$LOG")"; fi
teardown

setup
name="bridge: issue-create opens an issue with a prepared title and body"
printf 'FR-00009: Something new\n' >"$BODIES/new-fr.title"; echo "Body." >"$BODIES/new-fr.md"
request i1 "issue-create new-fr"
process
if called "gh issue create --title FR-00009: Something new --body-file $R/build/bridge/bodies/new-fr.md" && [ "$(status_of i1)" = 0 ]; then pass "$name"
else fail "$name" "$(cat "$LOG"); $(cat "$RES/i1.out" 2>/dev/null)"; fi
teardown

setup
name="bridge: issue-create refuses a missing title or body, or extra words"
echo "Body." >"$BODIES/no-title.md"; printf 'T\n' >"$BODIES/no-body.title"
request i1 "issue-create no-title"; request i2 "issue-create no-body"; request i3 "issue-create a b"
process
if [ "$(status_of i1)" = 1 ] && [ "$(status_of i2)" = 1 ] && [ "$(status_of i3)" = 2 ] && ! grep -q "^gh issue create" "$LOG"; then pass "$name"
else fail "$name" "$(cat "$LOG")"; fi
teardown

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
