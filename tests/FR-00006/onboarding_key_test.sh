#!/usr/bin/env bash
# FR-00006 tests for the onboarding script's checks of the dev upload key and
# of Godot's Android build template, which the Gradle build needs.
#
# They reuse the temporary fake repository, HOME, and stand-ins of
# tests/FR-00005/onboarding_client_test.sh; keytool is a stand-in that prints
# the SHA-1 the test sets. They need no network, no key, and install nothing.
#
# Usage: tests/FR-00006/onboarding_key_test.sh
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Load setup(), install_fake_toolchain(), run_check(), run_guided_no(), and
# line() from the FR-00005 tests without running their tests.
setup_code="$(sed '/^# --- Tests ---/q' "$REPO_ROOT/tests/FR-00005/onboarding_client_test.sh")"
eval "$setup_code"

passed=0
failed=0

setup
install_fake_toolchain
run_check
name="FR-00006: onboarding passes the registered dev upload key"
if line "dev upload key" | grep -q '^PASS' && grep -q "^keytool -list -v -keystore .*debug.keystore -alias androiddebugkey -storepass:env " "$CALLS"; then
  pass "$name"
else
  fail "$name" "$(line 'dev upload key'); calls: $(cat "$CALLS")"
fi
teardown

setup
install_fake_toolchain
rm -f "$HOME/.local/share/godot/keystores/debug.keystore"
run_check
name="FR-00006: onboarding fails a missing dev upload key and says to restore it from the backup"
if line "dev upload key" | grep -q '^FAIL' && printf '%s\n' "$OUTPUT" | grep -q "Fix: .*backup"; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -A1 'upload key')"
fi
teardown

setup
install_fake_toolchain
export FAKE_KEY_SHA1="00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:00:11:22:33"
run_check
unset FAKE_KEY_SHA1
name="FR-00006: onboarding fails a key whose SHA-1 is not the registered one"
if line "registered dev upload key" | grep -q '^FAIL'; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -A1 'upload key')"
fi
teardown

setup
install_fake_toolchain
rm -f "$HOME/.local/share/godot/keystores/debug.keystore"
run_guided_no
name="FR-00006: guided onboarding never makes a new dev upload key"
if [ ! -e "$HOME/.local/share/godot/keystores/debug.keystore" ] && ! grep -q "keytool -genkeypair" "$CALLS"; then
  pass "$name"
else
  fail "$name" "calls: $(cat "$CALLS")"
fi
teardown

setup
install_fake_toolchain
rm -f "$HOME/.local/share/godot/export_templates/4.6.3.stable/android_source.zip"
run_check
name="FR-00006: onboarding fails when Godot's Android build template is missing"
if line "export templates" | grep -q '^FAIL'; then
  pass "$name"
else
  fail "$name" "$(line 'templates')"
fi
teardown

echo
echo "FR-00006 onboarding tests: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
