#!/usr/bin/env bash
# FR-00006 tests for devops/game-client/build-apk.sh: the dev upload key check,
# the Play Games plugin build, and the Gradle export.
#
# They reuse the stand-ins of tests/FR-00005/build_apk_test.sh (Godot,
# keytool, javac, adb, and a gradlew that records its arguments) in a
# temporary fake repository and HOME, so they need no network, no Android
# SDK, no key, and no phone.
#
# Usage: tests/FR-00006/build_apk_test.sh
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Load setup(), teardown(), build(), and the paths from the FR-00005 tests
# without running their tests: everything before the first test.
setup_code="$(sed '/^# --- Tests ---/q' "$REPO_ROOT/tests/FR-00005/build_apk_test.sh")"
eval "$setup_code"

passed=0
failed=0

PLUGIN_AAR_REL="apps/game-client/addons/play_games/bin/play_games.aar"

setup
name="FR-00006: build-apk stops and explains how to restore the dev upload key when it is missing"
rm -f "$HOME/$KEYSTORE_REL"
build
if [ "$STATUS" -eq 1 ] && [ ! -e "$HOME/$KEYSTORE_REL" ] && ! grep -q "keytool -genkeypair" "$LOG" \
  && printf '%s' "$OUTPUT" | grep -q "backup" && ! grep -q -- "--export-debug" "$LOG" && ! grep -q "^gradlew" "$LOG"; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT; calls: $(cat "$LOG")"
fi
teardown

setup
name="FR-00006: build-apk stops when the key's SHA-1 is not the registered one"
export FAKE_KEY_SHA1="00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:00:11:22:33"
build
if [ "$STATUS" -eq 1 ] && printf '%s' "$OUTPUT" | grep -q "not the registered dev upload key" \
  && printf '%s' "$OUTPUT" | grep -q "backup" && ! grep -q -- "--export-debug" "$LOG"; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT"
fi
teardown

setup
name="FR-00006: build-apk stops when the registered SHA-1 file is missing"
rm -f "$FAKE_REPO/apps/game-client/dev-upload-key.sha1"
build
if [ "$STATUS" -eq 1 ] && printf '%s' "$OUTPUT" | grep -q "dev-upload-key.sha1" && ! grep -q -- "--export-debug" "$LOG"; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT"
fi
teardown

setup
name="FR-00006: build-apk lists the key without putting the keystore password on the command line"
build
if grep -q "^keytool -list -v -keystore $HOME/$KEYSTORE_REL -alias androiddebugkey -storepass:env " "$LOG" \
  && ! grep -q -- "-storepass android" "$LOG"; then
  pass "$name"
else
  fail "$name" "calls: $(grep keytool "$LOG")"
fi
teardown

setup
name="FR-00006: build-apk builds the Play Games plugin with the template's gradlew and godot-lib, then exports with the Gradle build"
build
template="$FAKE_REPO/apps/game-client/build/android-template"
if [ "$STATUS" -eq 0 ] && [ -s "$FAKE_REPO/$PLUGIN_AAR_REL" ] \
  && grep -q "^gradlew --no-daemon --quiet -p $FAKE_REPO/apps/game-client/android/plugins/play_games -PgodotLib=$template/libs/release/godot-lib.template_release.aar assembleRelease" "$LOG" \
  && grep -q -- "--install-android-build-template --export-debug Android (dev) $FAKE_REPO/$APK_REL" "$LOG" \
  && [ "$(grep -n "^gradlew" "$LOG" | cut -d: -f1)" -lt "$(grep -n -- "--export-debug" "$LOG" | cut -d: -f1)" ]; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT; calls: $(cat "$LOG")"
fi
teardown

setup
name="FR-00006: build-apk builds no APK when the plugin does not build"
export FAKE_GRADLE=fail
build
if [ "$STATUS" -eq 1 ] && ! grep -q -- "--export-debug" "$LOG" && [ ! -e "$FAKE_REPO/$APK_REL" ] \
  && printf '%s' "$OUTPUT" | grep -q "Play Games plugin"; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT"
fi
teardown

setup
name="FR-00006: build-apk is blocked when Godot's Android build template is missing"
rm -f "$HOME/.local/share/godot/export_templates/4.6.3.stable/android_source.zip"
build
if [ "$STATUS" -eq 2 ] && printf '%s' "$OUTPUT" | grep -q "android_source.zip" && ! grep -q "^gradlew" "$LOG"; then
  pass "$name"
else
  fail "$name" "status $STATUS; output: $OUTPUT"
fi
teardown

echo
echo "FR-00006 build-apk tests: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
