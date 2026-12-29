#!/usr/bin/env bash
# A local bridge that lets Claude work with the project owner's WSL and
# Android device. Claude's shell runs in a separate machine that sees only the
# repository folder: no USB devices, no WSL, and none of the owner's
# credentials, Git keys, or GitHub sign-in. The owner starts this in WSL and
# leaves it running; it watches a folder in the repository and runs a fixed set
# of requests there, with the owner's own tools and sign-ins.
#
# Requests:  build/bridge/requests/<id>.req   (one line)
# Responses: build/bridge/responses/<id>.out  (output and "exit N"), plus
#            <id>.png for a screenshot.
# Bodies:    build/bridge/bodies/<name>.md    (text for issue-comment and
#            issue-create) and <name>.title (one line, for issue-create)
# The folder is under build/, so it is never committed.
#
# Allowed requests, and nothing else.
# Android device (adb):
#   devices          list the connected devices
#   build            build the APK (devops/game-client/build-apk.sh --skip-tests)
#   install          install apps/game-client/build/dungeon-destiny-dev.apk
#   start | stop     start or stop the app (com.dungeondestiny.game.dev)
#   screenshot       save the screen as <id>.png
#   tap X Y          tap the screen at whole-number pixel coordinates
#   back             press the Back button
#   logcat           the app's log (godot and DDPlayGames); logcat-clear clears it
#   size             the screen size
# WSL, reading only:
#   status           git status and the last commits
#   run-tests [--fr N]  tests/run.sh: the general suite, or Feature Request N's tests
#   test | typecheck pnpm test, pnpm run typecheck
#   deployed-tests   tests/deployed/dev.sh
#   check-dev        devops/player-identity/check-dev.sh
#   logs N           devops/logs/tail.sh -n N (1 to 100)
#   player-query Q   devops/db/player-query.sh with a named query (no sql)
#   issue-view N     gh issue view N
# WSL, outward-facing; Claude sends these only after the owner says yes in the
# chat, every time:
#   push             git push of the current branch to its upstream, never forced
#   issue-comment N NAME  gh issue comment N with build/bridge/bodies/NAME.md
#   issue-create NAME     gh issue create with the title in
#                         build/bridge/bodies/NAME.title and the body in NAME.md
#
# It never runs a request through a shell. It never pulls, deploys, applies
# Terraform or migrations, sets secrets, uninstalls, deletes, or changes
# device settings; the owner does those.
#
# Usage: devops/bridge.sh [--once]
#   --once  process the waiting requests and exit (used by the tests)
# Stop it with Ctrl+C. ADB chooses the adb to use; in WSL, Windows' adb.exe
# is found automatically, because WSL cannot see USB devices.

set -u

readonly PACKAGE="com.dungeondestiny.game.dev"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$script_dir/.." && pwd)"
APK="$REPO_ROOT/apps/game-client/build/dungeon-destiny-dev.apk"
BASE="$REPO_ROOT/build/bridge"
REQUESTS="$BASE/requests"
RESPONSES="$BASE/responses"
BODIES="$BASE/bodies"

once=false
case "${1:-}" in
  --once) once=true ;;
  "") ;;
  *) echo "Usage: devops/bridge.sh [--once]" >&2; exit 2 ;;
esac

# The adb to use: $ADB; in WSL, Windows' adb.exe on PATH or in its usual
# folders; otherwise the Android SDK's adb.
find_adb() {
  if [ -n "${ADB:-}" ]; then echo "$ADB"; return; fi
  if [ -n "${WSL_DISTRO_NAME:-}" ]; then
    local path candidate
    if command -v cmd.exe >/dev/null 2>&1; then
      path="$(cmd.exe /c "where adb" 2>/dev/null | tr -d '\r' | head -n 1)"
      [ -n "$path" ] && { wslpath "$path"; return; }
    fi
    for candidate in /mnt/c/Users/*/AppData/Local/Android/platform-tools/adb.exe \
      /mnt/c/Users/*/AppData/Local/Android/Sdk/platform-tools/adb.exe /mnt/c/Users/*/Tools/platform-tools/adb.exe /mnt/c/platform-tools/adb.exe; do
      [ -x "$candidate" ] && { echo "$candidate"; return; }
    done
  fi
  echo "${ANDROID_HOME:-$HOME/Android/Sdk}/platform-tools/adb"
}
ADB_BIN="$(find_adb)"

# A path adb can read: Windows' adb.exe needs a Windows path.
adb_path() {
  case "$ADB_BIN" in *.exe) wslpath -w "$1" ;; *) echo "$1" ;; esac
}

is_int() { [[ "$1" =~ ^[0-9]{1,5}$ ]]; }
none() { [ -z "${1:-}" ]; }

push_branch() {
  local branch upstream
  branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)"
  upstream="$(git rev-parse --abbrev-ref '@{u}' 2>/dev/null)"
  if [ -z "$branch" ] || [ "$branch" = HEAD ]; then echo "Not on a branch; nothing pushed."; return 1; fi
  if [ -z "$upstream" ] || [[ "$upstream" != */* ]]; then echo "Branch $branch has no upstream; nothing pushed."; return 1; fi
  git push "${upstream%%/*}" "$branch"
}

# Runs one request. Prints its output; returns 2 for a refused request.
handle() {
  local id="$1" line="$2" verb a b extra
  read -r verb a b extra <<<"$line"
  case "$verb" in
    devices) none "${a:-}" || return 2; "$ADB_BIN" devices ;;
    build) none "${a:-}" || return 2; "$REPO_ROOT/devops/game-client/build-apk.sh" --skip-tests ;;
    install)
      none "${a:-}" || return 2
      [ -s "$APK" ] || { echo "No APK at $APK; request build first."; return 1; }
      "$ADB_BIN" install -r "$(adb_path "$APK")" ;;
    start) none "${a:-}" || return 2; "$ADB_BIN" shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1 ;;
    stop) none "${a:-}" || return 2; "$ADB_BIN" shell am force-stop "$PACKAGE" ;;
    screenshot)
      none "${a:-}" || return 2
      "$ADB_BIN" exec-out screencap -p >"$RESPONSES/$id.png" && echo "saved $id.png" ;;
    tap)
      is_int "${a:-}" && is_int "${b:-}" && none "${extra:-}" || return 2
      "$ADB_BIN" shell input tap "$a" "$b" ;;
    back) none "${a:-}" || return 2; "$ADB_BIN" shell input keyevent 4 ;;
    logcat) none "${a:-}" || return 2; "$ADB_BIN" logcat -d -s godot:V DDPlayGames:V | tail -n 300 ;;
    logcat-clear) none "${a:-}" || return 2; "$ADB_BIN" logcat -c ;;
    size) none "${a:-}" || return 2; "$ADB_BIN" shell wm size ;;

    status) none "${a:-}" || return 2; git status -sb; git log --oneline -5 ;;
    test) none "${a:-}" || return 2; (cd "$REPO_ROOT" && pnpm test 2>&1 | tail -n 60) ;;
    typecheck) none "${a:-}" || return 2; (cd "$REPO_ROOT" && pnpm run typecheck) ;;
    run-tests)
      if none "${a:-}"; then
        "$REPO_ROOT/tests/run.sh"
      elif [ "$a" = "--fr" ] && is_int "${b:-}" && none "${extra:-}"; then
        "$REPO_ROOT/tests/run.sh" --fr "$b"
      else
        return 2
      fi ;;
    deployed-tests) none "${a:-}" || return 2; "$REPO_ROOT/tests/deployed/dev.sh" ;;
    check-dev) none "${a:-}" || return 2; "$REPO_ROOT/devops/player-identity/check-dev.sh" ;;
    logs)
      [[ "${a:-}" =~ ^[0-9]{1,3}$ ]] && [ "$a" -ge 1 ] && [ "$a" -le 100 ] && none "${b:-}" || return 2
      "$REPO_ROOT/devops/logs/tail.sh" -n "$a" ;;
    player-query)
      case "${a:-}" in tables|accounts|sign-ins|refresh-tokens|migrations) ;; *) return 2 ;; esac
      none "${b:-}" || return 2
      "$REPO_ROOT/devops/db/player-query.sh" "$a" ;;
    issue-view)
      is_int "${a:-}" && none "${b:-}" || return 2
      gh issue view "$a" ;;
    push) none "${a:-}" || return 2; push_branch ;;
    issue-comment)
      is_int "${a:-}" && [[ "${b:-}" =~ ^[A-Za-z0-9_-]{1,64}$ ]] && none "${extra:-}" || return 2
      [ -s "$BODIES/$b.md" ] || { echo "No text at build/bridge/bodies/$b.md; nothing posted."; return 1; }
      gh issue comment "$a" --body-file "$BODIES/$b.md" ;;
    issue-create)
      [[ "${a:-}" =~ ^[A-Za-z0-9_-]{1,64}$ ]] && none "${b:-}" || return 2
      local title
      IFS= read -r title <"$BODIES/$a.title" 2>/dev/null || title=""
      [ -n "$title" ] || { echo "No title at build/bridge/bodies/$a.title; nothing created."; return 1; }
      [ -s "$BODIES/$a.md" ] || { echo "No text at build/bridge/bodies/$a.md; nothing created."; return 1; }
      gh issue create --title "$title" --body-file "$BODIES/$a.md" ;;
    *) return 2 ;;
  esac
}

process_requests() {
  local file id line output status
  for file in "$REQUESTS"/*.req; do
    [ -e "$file" ] || continue
    id="$(basename "$file" .req)"
    [[ "$id" =~ ^[A-Za-z0-9_-]{1,64}$ ]] || continue
    IFS= read -r line <"$file" || line=""
    rm -f "$file"
    # Only plain words, digits, hyphens, and spaces: no shell characters at all.
    if [[ ! "$line" =~ ^[A-Za-z0-9\ -]*$ ]]; then
      status=2; output="refused: unsafe characters"
    else
      output="$(handle "$id" "$line" 2>&1)"; status=$?
      [ "$status" -eq 2 ] && output="refused: '$line' is not an allowed request"
    fi
    printf '%s\nexit %d\n' "$output" "$status" >"$RESPONSES/$id.tmp" && mv "$RESPONSES/$id.tmp" "$RESPONSES/$id.out"
    echo "$(date +%H:%M:%S) $id: $line -> exit $status"
  done
}

cd "$REPO_ROOT" || exit 1
mkdir -p "$REQUESTS" "$RESPONSES" "$BODIES"
# The owner's environment: credentials, pnpm, and Terraform variables.
if [ -r "$REPO_ROOT/devops/env.sh" ]; then
  # shellcheck source-path=SCRIPTDIR source=env.sh
  source "$REPO_ROOT/devops/env.sh" >/dev/null 2>&1 || echo "devops/env.sh did not load; Cloudflare requests will fail." >&2
fi
cd "$REPO_ROOT" || exit 1
if [ "$once" = true ]; then
  process_requests
  exit 0
fi
echo "Bridge running with $ADB_BIN. Waiting for requests in $REQUESTS"
echo "Stop it with Ctrl+C."
"$ADB_BIN" devices
while true; do
  process_requests
  sleep 0.5
done
