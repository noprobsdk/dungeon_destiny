# shellcheck shell=bash
# FR-00005: a fake game-client toolchain for the onboarding tests, so that the
# checks FR-00005 and FR-00006 added to devops/onboarding.sh pass in every
# test harness.
# Source it, then call fake_client_toolchain after HOME and FAKEBIN are set.
# It installs nothing real: Godot and javac are stand-ins that print a version.

fake_client_toolchain() {
  unset GODOT JAVA_HOME ANDROID_HOME
  mkdir -p "$HOME/.local/bin" "$FAKEBIN"
  printf '#!/usr/bin/env bash\necho "4.6.3.stable.official.7d41c59c4"\n' >"$HOME/.local/bin/godot"
  chmod +x "$HOME/.local/bin/godot"
  mkdir -p "$HOME/.local/share/godot/export_templates/4.6.3.stable"
  touch "$HOME/.local/share/godot/export_templates/4.6.3.stable/android_debug.apk"
  printf '#!/usr/bin/env bash\necho "javac 17.0.12" >&2\n' >"$FAKEBIN/javac"
  chmod +x "$FAKEBIN/javac"
  mkdir -p "$HOME/Android/Sdk/platform-tools" "$HOME/Android/Sdk/build-tools/36.0.0" "$HOME/Android/Sdk/platforms/android-36"
  touch "$HOME/Android/Sdk/platform-tools/adb" "$HOME/Android/Sdk/build-tools/36.0.0/apksigner"
  # FR-00006: the Android build template, and the registered dev upload key
  # with a keytool stand-in that prints its SHA-1.
  touch "$HOME/.local/share/godot/export_templates/4.6.3.stable/android_source.zip"
  mkdir -p "$HOME/.local/share/godot/keystores" "${FAKE_REPO:-$WORK/repo}/apps/game-client"
  echo "keystore" >"$HOME/.local/share/godot/keystores/debug.keystore"
  echo "A5:43:BB:99:C8:D4:B0:DC:52:EF:E0:BB:5A:A5:3C:F7:31:67:7D:FB" >"${FAKE_REPO:-$WORK/repo}/apps/game-client/dev-upload-key.sha1"
  # The stand-in expands $* and FAKE_KEY_SHA1 when it runs, not here.
  # shellcheck disable=SC2016
  printf '#!/usr/bin/env bash\necho "keytool $*" >>"${CALLS:-/dev/null}"\necho "	 SHA1: ${FAKE_KEY_SHA1:-A5:43:BB:99:C8:D4:B0:DC:52:EF:E0:BB:5A:A5:3C:F7:31:67:7D:FB}"\n' >"$FAKEBIN/keytool"
  chmod +x "$FAKEBIN/keytool"
}
