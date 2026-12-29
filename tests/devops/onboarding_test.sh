#!/usr/bin/env bash
# Tests for the onboarding script, devops/onboarding.sh: the tools, Node.js and
# pnpm, the GitHub CLI, the credentials and Cloudflare, Content Studio's
# checks, the game-client toolchain, and the dev upload key.
#
# Every test runs a copy of the script in a temporary fake repository with a
# temporary HOME. One shared setup replaces every external program with a
# stand-in; each area's setup adds only what is specific to it. Guided-mode
# tests feed their answers through standard input with --guided. The tests
# need no network, install nothing, and use no real credentials.
#
# Usage: tests/devops/onboarding_test.sh
# Exit status: 0 when every test passes, 1 when any test fails, 2 when no test
# fails but at least one is blocked.

set -u

# The tests use only their own fake credential file and stand-ins, so values
# loaded in this shell from the owner's credential file or devops/env.sh, and
# settings that point to the owner's real tools, are removed first.
unset CLOUDFLARE_EMAIL CLOUDFLARE_API_KEY CLOUDFLARE_ACCOUNT_ID AWS_ACCESS_KEY_ID \
  AWS_SECRET_ACCESS_KEY STUDIO_SUPERADMIN_EMAIL AWS_ENDPOINT_URL_S3 JAVA_HOME ANDROID_HOME GODOT \
  PLAYWRIGHT_BROWSERS_PATH PNPM_HOME TF_VAR_cloudflare_account_id TF_VAR_studio_superadmin_email

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SOURCE_SCRIPT="$REPO_ROOT/devops/onboarding.sh"
SCRIPT="$SOURCE_SCRIPT"
PNPM_PIN="12.10.1"

# Fake credential values. A test fails if any of them appears in output.
FAKE_EMAIL="owner@example.invalid"
FAKE_API_KEY="fake-global-api-key-0123456789"
FAKE_ACCOUNT_ID="fakeaccountid0123456789abcdef"
FAKE_ACCESS_KEY_ID="fake-r2-access-key-id-0123"
FAKE_SECRET="fake-r2-secret-access-key-0123456789"
FAKE_SUPERADMIN="superadmin@example.invalid"
FAKE_TOKEN="gho_FAKETOKEN0123456789abcdef"

passed=0
failed=0
blocked=0

pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }
block() { blocked=$((blocked + 1)); echo "BLOCKED $1"; echo "        $2"; }

# shellcheck source-path=SCRIPTDIR source=../lib/fake_client_toolchain.sh
. "$REPO_ROOT/tests/lib/fake_client_toolchain.sh"

# --- Shared setup ---------------------------------------------------------------

# An isolated machine where every tool is installed: a temporary HOME, a fake
# repository without a pnpm workspace, stand-ins for every external program,
# and a directory holding only the basic system tools the script needs.
# Programs that a guided install can add are also kept in $AVAILABLE.
setup_base() {
  WORK="$(mktemp -d)"
  if [ -z "$WORK" ] || [ ! -d "$WORK" ]; then
    echo "Could not create a temporary directory." >&2
    exit 1
  fi
  export HOME="$WORK/home"
  FAKEBIN="$WORK/fakebin"
  SYSBIN="$WORK/sysbin"
  AVAILABLE="$WORK/available"
  FAKE_REPO="$WORK/repo"
  RUN_SCRIPT="$FAKE_REPO/devops/onboarding.sh"
  CURL_ARGS_LOG="$WORK/curl-args.log"
  SUDO_LOG="$WORK/sudo.log"
  PNPM_LOG="$WORK/pnpm.log"
  GH_LOG="$WORK/gh.log"
  CALLS="$WORK/calls.log"
  mkdir -p "$HOME" "$FAKEBIN" "$SYSBIN" "$AVAILABLE" "$FAKE_REPO/devops"
  : >"$CALLS"
  cp "$SOURCE_SCRIPT" "$RUN_SCRIPT"
  export FAKEBIN AVAILABLE FAKE_REPO CURL_ARGS_LOG SUDO_LOG PNPM_LOG GH_LOG CALLS FAKE_TOKEN
  export FAKE_TF_VERSION="1.16.5" FAKE_CURL_VERSION="7.81.0"
  export FAKE_CF_HTTP="200" FAKE_R2_HTTP="200" FAKE_ZT_STATUS="200"
  export FAKE_NODE_VERSION="v24.21.0" FAKE_PNPM_VERSION="$PNPM_PIN" FAKE_GH_AUTH="ok"

  local tool
  for tool in bash env cat stat grep sed sort head tail cut tr awk cp mkdir chmod mktemp mv rm ls ln dirname readlink basename; do
    if command -v "$tool" >/dev/null 2>&1 && [ -x "$(command -v "$tool")" ]; then
      ln -s "$(command -v "$tool")" "$SYSBIN/$tool"
    fi
  done

  cat >"$FAKEBIN/terraform" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = "version" ] && [ "${2:-}" = "-json" ]; then
  printf '{"terraform_version":"%s","platform":"linux_amd64"}\n' "$FAKE_TF_VERSION"
  exit 0
fi
exit 1
STUB
  cat >"$FAKEBIN/jq" <<'STUB'
#!/usr/bin/env bash
# Stand-in for the jq queries the script uses.
case "$*" in
  *packageManager*) sed -n 's/.*"packageManager": *"\([^"]*\)".*/\1/p' "${!#}" ;;
  *) sed -n 's/.*"terraform_version":"\([^"]*\)".*/\1/p' ;;
esac
STUB
  # Stand-in curl: the Node.js and pnpm installers by address; Cloudflare's
  # API, Zero Trust, and R2 by the configuration on standard input.
  cat >"$FAKEBIN/curl" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$CURL_ARGS_LOG"
if [ "${1:-}" = "--version" ]; then
  echo "curl $FAKE_CURL_VERSION (x86_64-pc-linux-gnu) libcurl/$FAKE_CURL_VERSION"
  exit 0
fi
case "$*" in
  *deb.nodesource.com*)
    prev=""
    for arg in "$@"; do [ "$prev" = "-o" ] && echo "# nodesource setup" >"$arg"; prev="$arg"; done
    exit 0 ;;
  *get.pnpm.io*) echo "# pnpm installer"; exit 0 ;;
esac
config="$(cat)"
case "$config" in
  */access/organizations*) printf '%s' "$FAKE_ZT_STATUS" ;;
  *api.cloudflare.com*) printf '%s' "$FAKE_CF_HTTP" ;;
  *r2.cloudflarestorage.com*)
    # Like real R2, reject a signed request without x-amz-content-sha256.
    case "$config" in
      *x-amz-content-sha256*) printf '%s' "$FAKE_R2_HTTP" ;;
      *) printf '400' ;;
    esac
    ;;
  *) printf '000' ;;
esac
STUB
  printf '#!/usr/bin/env bash\necho "ShellCheck - shell script analysis tool"\n' >"$FAKEBIN/shellcheck"
  printf '#!/usr/bin/env bash\necho "git version 2.34.1"\n' >"$FAKEBIN/git"
  printf '#!/usr/bin/env bash\necho amd64\n' >"$FAKEBIN/dpkg"
  # Stand-in wget: writes a fake keyring to the -O file.
  cat >"$FAKEBIN/wget" <<'STUB'
#!/usr/bin/env bash
for arg in "$@"; do
  case "$arg" in -O*) [ -n "${arg#-O}" ] && echo "fake keyring" >"${arg#-O}" ;; esac
done
exit 0
STUB
  # Stand-in sudo: logs every command. "apt-get install" installs a package
  # by copying its stand-in from $AVAILABLE (nodejs installs node); gpg and
  # tee consume their input; "bash <file>" runs nothing.
  cat >"$FAKEBIN/sudo" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$SUDO_LOG"
[ "${1:-}" = "-E" ] && shift
case "${1:-}" in
  apt-get)
    if [ "${2:-}" = "install" ]; then
      shift 2
      for package in "$@"; do
        case "$package" in
          -*) ;;
          nodejs) cp "$AVAILABLE/node" "$FAKEBIN/node" ;;
          *) if [ -f "$AVAILABLE/$package" ]; then cp "$AVAILABLE/$package" "$FAKEBIN/$package"; fi ;;
        esac
      done
    fi
    ;;
  gpg | tee) cat >/dev/null ;;
esac
exit 0
STUB
  # Stand-in sh for the pnpm installer: installs the stand-in pnpm where
  # pnpm 12's installer puts it, in the bin folder under PNPM_HOME.
  cat >"$FAKEBIN/sh" <<'STUB'
#!/usr/bin/env bash
cat >/dev/null
printf 'pnpm-installer PNPM_VERSION=%s\n' "${PNPM_VERSION:-}" >>"$SUDO_LOG.user"
mkdir -p "$HOME/.local/share/pnpm/bin"
cp "$AVAILABLE/pnpm" "$HOME/.local/share/pnpm/bin/pnpm"
STUB
  cat >"$AVAILABLE/node" <<'STUB'
#!/usr/bin/env bash
echo "$FAKE_NODE_VERSION"
STUB
  # Stand-in pnpm: logs every call; "install" creates node_modules, and
  # "exec playwright install" creates a fake Chromium.
  cat >"$AVAILABLE/pnpm" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$PNPM_LOG"
case "$*" in
  --version) echo "$FAKE_PNPM_VERSION" ;;
  install*) mkdir -p node_modules && echo "fake" >node_modules/.modules.yaml ;;
  "exec playwright install"*) mkdir -p "$HOME/.cache/ms-playwright/chromium-0000" ;;
esac
exit 0
STUB
  # Stand-in gh: logs every call. "auth status" succeeds only when
  # FAKE_GH_AUTH is "ok", and prints a fake token like the real gh's status.
  cat >"$AVAILABLE/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GH_LOG"
case "$*" in
  --version) echo "gh version 2.102.0 (2026-09-30)" ;;
  "auth status")
    if [ "$FAKE_GH_AUTH" = "ok" ]; then
      echo "github.com"
      echo "  Logged in to github.com account owner"
      echo "  - Token: $FAKE_TOKEN"
      exit 0
    fi
    echo "You are not logged into any GitHub hosts. To log in, run: gh auth login" >&2
    exit 1 ;;
esac
exit 0
STUB
  chmod +x "$FAKEBIN"/* "$AVAILABLE"/*
  cp "$AVAILABLE/node" "$AVAILABLE/pnpm" "$AVAILABLE/gh" "$FAKEBIN/"
  cp "$FAKEBIN/terraform" "$FAKEBIN/jq" "$FAKEBIN/shellcheck" "$FAKEBIN/git" "$AVAILABLE/"
}

teardown() {
  rm -rf "$WORK"
}

write_credentials() {
  mkdir -p "$HOME/.config/dungeon-destiny"
  chmod 700 "$HOME/.config/dungeon-destiny"
  CRED_FILE="$HOME/.config/dungeon-destiny/cloudflare.env"
  cat >"$CRED_FILE" <<EOF
export CLOUDFLARE_EMAIL="$FAKE_EMAIL"
export CLOUDFLARE_API_KEY="$FAKE_API_KEY"
export CLOUDFLARE_ACCOUNT_ID="$FAKE_ACCOUNT_ID"
export AWS_ACCESS_KEY_ID="$FAKE_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$FAKE_SECRET"
export STUDIO_SUPERADMIN_EMAIL="$FAKE_SUPERADMIN"
EOF
  chmod 600 "$CRED_FILE"
}

# Runs the onboarding script without a terminal, so it only checks.
run_script() {
  OUTPUT="$(cd "$FAKE_REPO" && PATH="$FAKEBIN:$SYSBIN" "$SYSBIN/bash" devops/onboarding.sh "$@" </dev/null 2>&1)"
  STATUS=$?
}
run_check() { run_script --check; }

# Runs the onboarding script in guided mode, feeding one answer per line.
run_guided() {
  OUTPUT="$(cd "$FAKE_REPO" && printf '%b' "$1" | PATH="$FAKEBIN:$SYSBIN" "$SYSBIN/bash" devops/onboarding.sh --guided 2>&1)"
  STATUS=$?
}

# Runs guided mode answering No to everything.
run_guided_no() {
  OUTPUT="$(cd "$FAKE_REPO" && yes '' 2>/dev/null | head -n 200 | PATH="$FAKEBIN:$SYSBIN" "$SYSBIN/bash" devops/onboarding.sh --guided 2>&1)"
  STATUS=$?
}

# The first PASS, FAIL, or SKIP line of the output matching a pattern.
line() { printf '%s\n' "$OUTPUT" | grep -E "^(PASS|FAIL|SKIP)  .*$1" | head -n 1; }

expect_fail_line() {
  local name="$1" pattern="$2"
  if [ "$STATUS" -eq 0 ]; then
    fail "$name" "Expected a non-zero exit status. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q "^FAIL.*$pattern"; then
    fail "$name" "Expected a FAIL line matching '$pattern'. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
}

# --- Area setups ------------------------------------------------------------------

# Tools, credentials, and Cloudflare: every tool installed, no credential file.
setup() {
  setup_base
  fake_client_toolchain
}

# Node.js, pnpm, and the GitHub CLI: also a credential file.
setup_node() {
  setup
  write_credentials
}
setup_gh() { setup_node; }

# Content Studio: also a credential file with the SuperAdmin.
setup_access() { setup_node; }

# Game-client toolchain: nothing of it installed, and every program that
# downloads or installs records its call and fails.
setup_client() {
  setup_base
  for tool in curl sudo sdkmanager unzip sha512sum; do
    # The stand-in expands $* and $CALLS when it runs, not here.
    # shellcheck disable=SC2016
    printf '#!/usr/bin/env bash\necho "%s $*" >>"$CALLS"\nexit 1\n' "$tool" >"$FAKEBIN/$tool"
    chmod +x "$FAKEBIN/$tool"
  done
}

# Installs a working fake game-client toolchain; $1 and $2 set the Godot and
# javac versions.
install_fake_toolchain() {
  fake_client_toolchain
  [ -n "${1:-}" ] && printf '#!/usr/bin/env bash\necho "%s"\n' "$1" >"$HOME/.local/bin/godot"
  [ -n "${2:-}" ] && printf '#!/usr/bin/env bash\necho "javac %s" >&2\n' "$2" >"$FAKEBIN/javac"
  return 0
}

sudo_was_called() {
  [ -s "$SUDO_LOG" ]
}

asked_a_question() {
  printf '%s\n' "$OUTPUT" | grep -q '\[y/N\]'
}

script_ready() {
  [ -f "$SCRIPT" ]
}

contains_secret() {
  local text="$1" value
  for value in "$FAKE_EMAIL" "$FAKE_API_KEY" "$FAKE_ACCOUNT_ID" "$FAKE_ACCESS_KEY_ID" "$FAKE_SECRET"; do
    case "$text" in *"$value"*) return 0 ;; esac
  done
  return 1
}

# Assert that the script failed with a FAIL line matching a pattern.
expect_failure() {
  local name="$1" pattern="$2"
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
    return
  fi
  run_script
  if [ "$STATUS" -eq 0 ]; then
    fail "$name" "Expected a non-zero exit status, got 0."
  elif ! printf '%s\n' "$OUTPUT" | grep -q "^FAIL.*$pattern"; then
    fail "$name" "Expected a FAIL line matching '$pattern'. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
}

# Give the fake repository a pnpm workspace.
add_workspace() {
  printf '{\n  "name": "dungeon-destiny",\n  "packageManager": "pnpm@%s"\n}\n' "$PNPM_PIN" >"$FAKE_REPO/package.json"
}

# A workspace whose dependencies include Playwright.
add_workspace_with_playwright() {
  printf '{"packageManager":"pnpm@12.10.1"}\n' >"$FAKE_REPO/package.json"
  mkdir -p "$FAKE_REPO/node_modules/.bin"
  : >"$FAKE_REPO/node_modules/.modules.yaml"
  printf '#!/usr/bin/env bash\nexit 0\n' >"$FAKE_REPO/node_modules/.bin/playwright"
  chmod +x "$FAKE_REPO/node_modules/.bin/playwright"
}

remove_superadmin() {
  sed -i '/STUDIO_SUPERADMIN_EMAIL/d' "$HOME/.config/dungeon-destiny/cloudflare.env"
}

# --- Tools, credentials, and Cloudflare --------------------------------------

test_script_exists_and_is_executable() {
  local name="the onboarding script exists in devops/ and is executable"
  if [ -f "$SCRIPT" ] && [ -x "$SCRIPT" ]; then
    pass "$name"
  else
    fail "$name" "devops/onboarding.sh is missing or not executable."
  fi
}

test_script_passes_shellcheck() {
  local name="the onboarding script passes ShellCheck"
  if ! command -v shellcheck >/dev/null 2>&1; then
    block "$name" "ShellCheck is not installed on this machine."
  elif ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
  elif shellcheck "$SCRIPT"; then
    pass "$name"
  else
    fail "$name" "ShellCheck reported problems."
  fi
}

test_passes_when_everything_is_ready() {
  local name="the onboarding script passes when every prerequisite is met"
  setup
  write_credentials
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
  else
    run_script
    if [ "$STATUS" -ne 0 ]; then
      fail "$name" "Expected exit status 0, got $STATUS. Output was:"$'\n'"$OUTPUT"
    elif printf '%s\n' "$OUTPUT" | grep -q '^FAIL'; then
      fail "$name" "Unexpected FAIL line. Output was:"$'\n'"$OUTPUT"
    else
      pass "$name"
    fi
  fi
  teardown
}

test_fails_when_terraform_is_missing() {
  setup
  write_credentials
  rm "$FAKEBIN/terraform"
  expect_failure "the onboarding script fails when Terraform is missing" "Terraform"
  teardown
}

test_fails_when_terraform_is_too_old() {
  setup
  write_credentials
  export FAKE_TF_VERSION="1.10.5"
  expect_failure "the onboarding script fails when Terraform is older than 1.11" "Terraform"
  teardown
}

test_fails_when_jq_is_missing() {
  setup
  write_credentials
  rm "$FAKEBIN/jq"
  expect_failure "the onboarding script fails when jq is missing" "jq"
  teardown
}

test_fails_when_curl_is_too_old() {
  setup
  write_credentials
  export FAKE_CURL_VERSION="7.74.0"
  expect_failure "the onboarding script fails when curl is older than 7.75" "curl"
  teardown
}

test_fails_when_shellcheck_is_missing() {
  setup
  write_credentials
  rm "$FAKEBIN/shellcheck"
  expect_failure "the onboarding script fails when ShellCheck is missing" "ShellCheck"
  teardown
}

test_fails_when_git_is_missing() {
  setup
  write_credentials
  rm "$FAKEBIN/git"
  expect_failure "the onboarding script fails when git is missing" "git"
  teardown
}

test_fails_when_credential_file_is_missing() {
  setup
  expect_failure "the onboarding script fails when the credential file is missing" "credential file"
  teardown
}

test_fails_when_credential_file_is_readable_by_others() {
  setup
  write_credentials
  chmod 644 "$CRED_FILE"
  expect_failure "the onboarding script fails when the credential file is readable by others" "credential file"
  teardown
}

test_fails_when_a_required_value_is_missing() {
  local variable
  for variable in CLOUDFLARE_EMAIL CLOUDFLARE_API_KEY CLOUDFLARE_ACCOUNT_ID AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
    setup
    write_credentials
    sed -i "/^export $variable=/d" "$CRED_FILE"
    expect_failure "the onboarding script fails when $variable is missing" "$variable"
    teardown
  done
}

test_fails_when_cloudflare_rejects_credentials() {
  setup
  write_credentials
  export FAKE_CF_HTTP="403"
  expect_failure "the onboarding script fails when Cloudflare rejects the Global API Key" "Cloudflare"
  teardown
}

test_fails_when_r2_rejects_credentials() {
  setup
  write_credentials
  export FAKE_R2_HTTP="403"
  expect_failure "the onboarding script fails when R2 rejects the access key pair" "R2"
  teardown
}

test_output_never_contains_credentials() {
  local name="the onboarding script output never contains credential values"
  local scenario leaked=""
  for scenario in ready cf_rejected r2_rejected; do
    setup
    write_credentials
    case "$scenario" in
      cf_rejected) export FAKE_CF_HTTP="403" ;;
      r2_rejected) export FAKE_R2_HTTP="403" ;;
    esac
    if script_ready; then
      run_script
      contains_secret "$OUTPUT" && leaked="$leaked $scenario"
    else
      leaked="missing"
    fi
    teardown
  done
  if [ "$leaked" = "missing" ]; then
    fail "$name" "devops/onboarding.sh does not exist."
  elif [ -n "$leaked" ]; then
    fail "$name" "A credential value appeared in the output in:$leaked"
  else
    pass "$name"
  fi
}

test_credentials_never_in_command_arguments() {
  local name="the onboarding script never passes credentials as command-line arguments"
  setup
  write_credentials
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
  else
    run_script
    if [ ! -s "$CURL_ARGS_LOG" ]; then
      fail "$name" "curl was never called, so the access checks did not run."
    elif contains_secret "$(cat "$CURL_ARGS_LOG")"; then
      fail "$name" "A credential value was passed to curl as an argument."
    else
      pass "$name"
    fi
  fi
  teardown
}

test_check_mode_never_prompts_or_changes() {
  local name="with --check, or without a terminal, the onboarding script never prompts and changes nothing"
  local problem="" args
  setup
  rm "$FAKEBIN/shellcheck"
  if ! script_ready; then
    problem="devops/onboarding.sh does not exist."
  else
    for args in "--check" ""; do
      if [ -n "$args" ]; then run_script "$args"; else run_script; fi
      if asked_a_question; then
        problem="It prompted (arguments: '$args')."
      elif sudo_was_called; then
        problem="It ran sudo (arguments: '$args')."
      elif [ -e "$HOME/.config/dungeon-destiny" ]; then
        problem="It created the credential folder (arguments: '$args')."
      fi
    done
  fi
  if [ -n "$problem" ]; then fail "$name" "$problem"; else pass "$name"; fi
  teardown
}

test_guided_no_answer_changes_nothing() {
  local name="in guided mode, an empty answer or No runs no command and changes no file"
  local problem="" answers
  setup
  rm "$FAKEBIN/shellcheck"
  if ! script_ready; then
    problem="devops/onboarding.sh does not exist."
  else
    for answers in '\n\n\n\n\n\n\n\n\n\n' 'n\nn\nn\nn\nn\nn\nn\nn\nn\nn\n'; do
      run_guided "$answers"
      if ! asked_a_question; then
        problem="It never asked a question. Output was:"$'\n'"$OUTPUT"
      elif sudo_was_called; then
        problem="It ran sudo after an empty answer or No."
      elif [ -e "$HOME/.config/dungeon-destiny" ]; then
        problem="It created the credential folder after an empty answer or No."
      fi
    done
  fi
  if [ -n "$problem" ]; then fail "$name" "$problem"; else pass "$name"; fi
  teardown
}

test_guided_installs_only_after_yes() {
  local name="in guided mode, an install command runs only after Yes"
  setup
  write_credentials
  rm "$FAKEBIN/shellcheck"
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
  else
    run_guided 'y\n'
    if ! grep -q '^apt-get install .*shellcheck' "$SUDO_LOG" 2>/dev/null; then
      fail "$name" "Expected 'sudo apt-get install ... shellcheck' after Yes. Output was:"$'\n'"$OUTPUT"
    elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*ShellCheck'; then
      fail "$name" "Expected ShellCheck to pass when checked again. Output was:"$'\n'"$OUTPUT"
    else
      pass "$name"
    fi
  fi
  teardown
}

test_guided_stores_entered_values_safely() {
  local name="in guided mode, entered values are stored, not shown, and the file stays at mode 600"
  local cred stored
  setup
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
    teardown
    return
  fi
  run_guided "$ENTER_ALL_VALUES"
  cred="$HOME/.config/dungeon-destiny/cloudflare.env"
  stored=""
  if [ -f "$cred" ]; then
    stored="$(bash -c 'source "$1"; printf "%s|%s|%s|%s|%s" "$CLOUDFLARE_EMAIL" "$CLOUDFLARE_API_KEY" "$CLOUDFLARE_ACCOUNT_ID" "$AWS_ACCESS_KEY_ID" "$AWS_SECRET_ACCESS_KEY"' _ "$cred")"
  fi
  if [ ! -f "$cred" ]; then
    fail "$name" "The credential file was not created. Output was:"$'\n'"$OUTPUT"
  elif [ "$stored" != "$FAKE_EMAIL|$FAKE_API_KEY|$FAKE_ACCOUNT_ID|$FAKE_ACCESS_KEY_ID|$FAKE_SECRET" ]; then
    fail "$name" "The stored values do not match what was entered."
  elif [ "$(stat -c '%a' "$cred")" != "600" ]; then
    fail "$name" "The credential file mode is $(stat -c '%a' "$cred"), not 600."
  elif [ "$(stat -c '%a' "$(dirname "$cred")")" != "700" ]; then
    fail "$name" "The credential folder mode is not 700."
  elif contains_secret "$OUTPUT"; then
    fail "$name" "An entered value was shown in the output."
  elif [ "$STATUS" -ne 0 ]; then
    fail "$name" "Expected every check to pass afterwards. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_explains_where_to_find_values() {
  local name="in guided mode, the script explains where to find each value before asking for it"
  local missing="" hint
  setup
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
    teardown
    return
  fi
  run_guided "$ENTER_ALL_VALUES"
  for hint in "sign in to Cloudflare" "Global API Key" "Copy account ID" "Access Key ID" "Secret Access Key" \
    "Create bucket" "Create Account API token" "Object Read & Write"; do
    printf '%s\n' "$OUTPUT" | grep -q "$hint" || missing="$missing '$hint'"
  done
  if [ -n "$missing" ]; then
    fail "$name" "Missing explanations:$missing. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_rechecks_after_dashboard_step() {
  local name="in guided mode, after Yes to a dashboard step, the script checks that item again"
  local config_calls
  setup
  write_credentials
  export FAKE_CF_HTTP="403"
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
  else
    # Yes, the dashboard step is done; No, do not re-enter the values.
    run_guided 'y\nn\n'
    config_calls="$(grep -c -- '--config' "$CURL_ARGS_LOG" 2>/dev/null || true)"
    if [ "$STATUS" -eq 0 ]; then
      fail "$name" "The script accepted Yes as proof and exited 0."
    elif ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*Cloudflare'; then
      fail "$name" "Expected Cloudflare to still fail. Output was:"$'\n'"$OUTPUT"
    elif [ "${config_calls:-0}" -lt 3 ]; then
      fail "$name" "Expected Cloudflare to be checked again after Yes (access checks run: ${config_calls:-0})."
    else
      pass "$name"
    fi
  fi
  teardown
}

test_guided_value_prompt_takes_the_value_directly() {
  local name="in guided mode, a value is typed straight at its prompt, and Enter skips it"
  local cred
  setup
  if ! script_ready; then
    fail "$name" "devops/onboarding.sh does not exist."
    teardown
    return
  fi
  # Yes to creating the file, the email typed directly, then Enter for the rest.
  run_guided "y\n$FAKE_EMAIL\n\n\n\n\n"
  cred="$HOME/.config/dungeon-destiny/cloudflare.env"
  if [ ! -f "$cred" ]; then
    fail "$name" "The credential file was not created. Output was:"$'\n'"$OUTPUT"
  elif ! grep -q '^export CLOUDFLARE_EMAIL=' "$cred"; then
    fail "$name" "The email typed at its prompt was not stored. Output was:"$'\n'"$OUTPUT"
  elif [ "$(grep -c '^export ' "$cred")" -ne 1 ]; then
    fail "$name" "Pressing Enter stored a value."
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*AWS_SECRET_ACCESS_KEY'; then
    fail "$name" "A skipped value should still fail. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

# Answers for guided mode with no credential file: Yes to creating the file,
# then each of the five values typed at its prompt, in the script's order.
ENTER_ALL_VALUES="y\n$FAKE_EMAIL\n$FAKE_API_KEY\n$FAKE_ACCOUNT_ID\n$FAKE_ACCESS_KEY_ID\n$FAKE_SECRET\n$FAKE_SUPERADMIN\n"

echo "onboarding script tests"
echo

test_script_exists_and_is_executable
test_script_passes_shellcheck
test_passes_when_everything_is_ready
test_fails_when_terraform_is_missing
test_fails_when_terraform_is_too_old
test_fails_when_jq_is_missing
test_fails_when_curl_is_too_old
test_fails_when_shellcheck_is_missing
test_fails_when_git_is_missing
test_fails_when_credential_file_is_missing
test_fails_when_credential_file_is_readable_by_others
test_fails_when_a_required_value_is_missing
test_fails_when_cloudflare_rejects_credentials
test_fails_when_r2_rejects_credentials
test_output_never_contains_credentials
test_credentials_never_in_command_arguments
test_check_mode_never_prompts_or_changes
test_guided_no_answer_changes_nothing
test_guided_installs_only_after_yes
test_guided_stores_entered_values_safely
test_guided_explains_where_to_find_values
test_guided_value_prompt_takes_the_value_directly
test_guided_rechecks_after_dashboard_step

# --- Node.js, pnpm, and dependencies -------------------------------------------

test_fails_when_node_is_missing() {
  setup_node
  rm "$FAKEBIN/node"
  run_check
  expect_fail_line "the onboarding script fails when Node.js is missing" "Node.js"
  teardown
}

test_fails_when_node_is_not_24() {
  setup_node
  export FAKE_NODE_VERSION="v22.20.0"
  run_check
  expect_fail_line "the onboarding script fails when Node.js is not version 24" "Node.js"
  teardown
}

test_fails_when_pnpm_is_missing() {
  setup_node
  rm "$FAKEBIN/pnpm"
  run_check
  expect_fail_line "the onboarding script fails when pnpm is missing" "pnpm"
  teardown
}

test_fails_when_pnpm_is_not_the_pinned_version() {
  setup_node
  add_workspace
  export FAKE_PNPM_VERSION="11.0.0"
  run_check
  expect_fail_line "the onboarding script fails when pnpm is not the pinned version" "pnpm"
  teardown
}

test_fails_when_dependencies_are_missing() {
  setup_node
  add_workspace
  run_check
  expect_fail_line "the onboarding script fails when the project dependencies are not installed" "dependencies"
  teardown
}

test_passes_when_node_pnpm_and_dependencies_are_ready() {
  local name="the onboarding script passes when Node.js 24, pnpm, and the dependencies are ready"
  setup_node
  add_workspace
  mkdir -p "$FAKE_REPO/node_modules" && echo fake >"$FAKE_REPO/node_modules/.modules.yaml"
  run_check
  if [ "$STATUS" -ne 0 ]; then
    fail "$name" "Expected exit status 0. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*Node.js 24' ||
    ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*pnpm' ||
    ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*dependencies'; then
    fail "$name" "Expected PASS lines for Node.js, pnpm, and dependencies. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_installs_node_only_after_yes() {
  local name="in guided mode, Node.js is installed only after Yes"
  setup_node
  rm "$FAKEBIN/node"
  run_guided '\n'
  if [ -s "$SUDO_LOG" ]; then
    fail "$name" "sudo ran after an empty answer."
    teardown
    return
  fi
  teardown
  setup_node
  rm "$FAKEBIN/node"
  run_guided 'y\n'
  if ! grep -q 'bash .*nodesource' "$SUDO_LOG" 2>/dev/null; then
    fail "$name" "Expected the NodeSource setup_24.x script to run after Yes. Output was:"$'\n'"$OUTPUT"
  elif ! grep -q 'apt-get install -y nodejs' "$SUDO_LOG"; then
    fail "$name" "Expected 'sudo apt-get install -y nodejs' after Yes."
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*Node.js 24'; then
    fail "$name" "Expected Node.js to pass when checked again. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_installs_pnpm_only_after_yes() {
  local name="in guided mode, pnpm is installed with its standalone installer only after Yes"
  setup_node
  add_workspace
  mkdir -p "$FAKE_REPO/node_modules" && echo fake >"$FAKE_REPO/node_modules/.modules.yaml"
  rm "$FAKEBIN/pnpm"
  run_guided 'y\n'
  if ! grep -q "pnpm-installer PNPM_VERSION=$PNPM_PIN" "$SUDO_LOG.user" 2>/dev/null; then
    fail "$name" "Expected the pnpm installer to run with PNPM_VERSION=$PNPM_PIN. Output was:"$'\n'"$OUTPUT"
  elif [ -s "$SUDO_LOG" ]; then
    fail "$name" "The pnpm installation used sudo."
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*pnpm'; then
    fail "$name" "Expected pnpm to pass when checked again. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q 'source ~/.bashrc'; then
    fail "$name" "Expected a hint to open a new terminal or run 'source ~/.bashrc'."
  else
    pass "$name"
  fi
  teardown
}

test_guided_installs_dependencies_only_after_yes() {
  local name="in guided mode, the project dependencies are installed only after Yes"
  setup_node
  add_workspace
  run_guided '\n'
  if grep -q '^install' "$PNPM_LOG" 2>/dev/null; then
    fail "$name" "pnpm install ran after an empty answer."
    teardown
    return
  fi
  teardown
  setup_node
  add_workspace
  run_guided 'y\n'
  if ! grep -q '^install --frozen-lockfile' "$PNPM_LOG" 2>/dev/null; then
    fail "$name" "Expected 'pnpm install --frozen-lockfile' after Yes. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*dependencies'; then
    fail "$name" "Expected the dependencies to pass when checked again. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_skips_dependencies_without_workspace() {
  local name="the onboarding script skips the dependency check when there is no workspace"
  setup_node
  run_check
  if printf '%s\n' "$OUTPUT" | grep -q '^SKIP.*dependencies'; then
    pass "$name"
  else
    fail "$name" "Expected a SKIP line for dependencies. Output was:"$'\n'"$OUTPUT"
  fi
  teardown
}

echo "onboarding tests: Node.js, pnpm, and dependencies"
echo

test_fails_when_node_is_missing
test_fails_when_node_is_not_24
test_fails_when_pnpm_is_missing
test_fails_when_pnpm_is_not_the_pinned_version
test_fails_when_dependencies_are_missing
test_passes_when_node_pnpm_and_dependencies_are_ready
test_guided_installs_node_only_after_yes
test_guided_installs_pnpm_only_after_yes
test_guided_installs_dependencies_only_after_yes
test_skips_dependencies_without_workspace

# --- GitHub CLI ---------------------------------------------------------------------

test_fails_when_gh_is_missing() {
  local name="the onboarding script fails when gh is missing"
  setup_gh
  rm "$FAKEBIN/gh"
  run_check
  if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*GitHub CLI.*not installed'; then
    fail "$name" "Expected a FAIL line for the missing GitHub CLI. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_fails_when_gh_is_signed_out() {
  local name="the onboarding script fails when gh is not signed in, and tells the owner to run gh auth login"
  setup_gh
  export FAKE_GH_AUTH="none"
  run_check
  if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*GitHub CLI.*not signed in'; then
    fail "$name" "Expected a FAIL line for the signed-out GitHub CLI. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q 'gh auth login'; then
    fail "$name" "Expected a hint to run 'gh auth login'. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_passes_when_gh_is_ready() {
  local name="the onboarding script passes when gh is installed and signed in"
  setup_gh
  run_check
  if [ "$STATUS" -ne 0 ]; then
    fail "$name" "Expected exit status 0. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*GitHub CLI.*installed' ||
    ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*GitHub CLI.*signed in'; then
    fail "$name" "Expected PASS lines for gh installed and signed in. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_installs_gh_only_after_yes_and_never_signs_in() {
  local name="in guided mode, gh is installed only after Yes, and the script never runs gh auth login"
  setup_gh
  rm "$FAKEBIN/gh"
  run_guided '\n\n'
  if [ -s "$SUDO_LOG" ]; then
    fail "$name" "sudo ran after an empty answer."
    teardown
    return
  fi
  teardown
  setup_gh
  rm "$FAKEBIN/gh"
  export FAKE_GH_AUTH="none"
  run_guided 'y\nn\n'
  if ! grep -q 'githubcli-archive-keyring.gpg' "$SUDO_LOG" 2>/dev/null; then
    fail "$name" "Expected GitHub's keyring to be installed after Yes. Output was:"$'\n'"$OUTPUT"
  elif ! grep -q 'apt-get install -y gh' "$SUDO_LOG"; then
    fail "$name" "Expected 'sudo apt-get install -y gh' after Yes."
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*GitHub CLI.*installed'; then
    fail "$name" "Expected gh to pass when checked again. Output was:"$'\n'"$OUTPUT"
  elif grep -q 'auth login' "$GH_LOG" 2>/dev/null; then
    fail "$name" "The script ran gh auth login."
  else
    pass "$name"
  fi
  teardown
}

test_guided_rechecks_after_sign_in() {
  local name="in guided mode, after Yes to signing in, the script checks gh again"
  local status_calls
  setup_gh
  export FAKE_GH_AUTH="none"
  run_guided 'y\n'
  status_calls="$(grep -c '^auth status$' "$GH_LOG" 2>/dev/null || true)"
  if [ "${status_calls:-0}" -lt 2 ]; then
    fail "$name" "Expected gh auth status to be checked again after Yes (calls: ${status_calls:-0})."
  elif [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*GitHub CLI.*not signed in'; then
    fail "$name" "The script accepted Yes as proof. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_output_never_contains_token() {
  local name="the onboarding script output never contains a GitHub token"
  setup_gh
  run_check
  if printf '%s\n' "$OUTPUT" | grep -qF "$FAKE_TOKEN"; then
    fail "$name" "The fake GitHub token appeared in the output."
  else
    pass "$name"
  fi
  teardown
}


test_fails_when_gh_is_missing
test_fails_when_gh_is_signed_out
test_passes_when_gh_is_ready
test_guided_installs_gh_only_after_yes_and_never_signs_in
test_guided_rechecks_after_sign_in
test_output_never_contains_token

# --- Content Studio: SuperAdmin, Zero Trust, and Chromium --------------------

test_fails_when_superadmin_missing() {
  local name="the onboarding script fails when STUDIO_SUPERADMIN_EMAIL is not set"
  setup_access
  remove_superadmin
  run_check
  if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*STUDIO_SUPERADMIN_EMAIL'; then
    fail "$name" "Expected a FAIL line for STUDIO_SUPERADMIN_EMAIL. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_passes_when_superadmin_set_and_never_prints_it() {
  local name="the onboarding script passes STUDIO_SUPERADMIN_EMAIL when set, and never prints its value"
  setup_access
  run_check
  if ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*STUDIO_SUPERADMIN_EMAIL is set'; then
    fail "$name" "Expected a PASS line for STUDIO_SUPERADMIN_EMAIL. Output was:"$'\n'"$OUTPUT"
  elif printf '%s\n' "$OUTPUT" | grep -qF "$FAKE_SUPERADMIN"; then
    fail "$name" "The SuperAdmin email address appeared in the output."
  else
    pass "$name"
  fi
  teardown
}

test_fails_when_superadmin_not_plain_email() {
  local name="the onboarding script fails when STUDIO_SUPERADMIN_EMAIL is not a plain email address, without printing it"
  local bad
  for bad in $'super\xc2@example.invalid' 'superadmin@example.invalid ' 'not-an-email-address'; do
    setup_access
    remove_superadmin
    printf 'export STUDIO_SUPERADMIN_EMAIL=%q\n' "$bad" >>"$HOME/.config/dungeon-destiny/cloudflare.env"
    run_check
    if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*STUDIO_SUPERADMIN_EMAIL.*plain email address'; then
      fail "$name" "Expected a FAIL line for a malformed value. Output was:"$'\n'"$OUTPUT"
      teardown
      return
    fi
    if printf '%s\n' "$OUTPUT" | grep -qF "${bad%% *}"; then
      fail "$name" "The malformed value appeared in the output."
      teardown
      return
    fi
    teardown
  done
  pass "$name"
}

test_fails_when_zero_trust_not_enabled() {
  local name="the onboarding script fails when Cloudflare Zero Trust is not turned on, and points to the setup guide"
  setup_access
  export FAKE_ZT_STATUS="403"
  run_check
  if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*Zero Trust'; then
    fail "$name" "Expected a FAIL line for Zero Trust. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q 'howto-cloudflare-setup.md'; then
    fail "$name" "Expected a hint pointing to the setup guide. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_passes_when_zero_trust_enabled() {
  local name="the onboarding script passes when Cloudflare Zero Trust is turned on"
  setup_access
  run_check
  if [ "$STATUS" -ne 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*Zero Trust'; then
    fail "$name" "Expected a PASS line for Zero Trust and exit status 0. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_zero_trust_rechecks_and_changes_nothing() {
  local name="in guided mode, Zero Trust is a manual step: the script asks, checks again, and changes nothing"
  setup_access
  export FAKE_ZT_STATUS="403"
  run_guided 'y\n'
  if ! printf '%s\n' "$OUTPUT" | grep -q 'Is that step done?'; then
    fail "$name" "Expected the script to ask whether the manual step is done. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*Zero Trust'; then
    fail "$name" "The script accepted Yes as proof instead of checking again. Output was:"$'\n'"$OUTPUT"
  elif [ -s "$PNPM_LOG" ] && grep -q 'playwright' "$PNPM_LOG"; then
    fail "$name" "The script ran an install it was not asked for."
  else
    pass "$name"
  fi
  teardown
}

test_fails_when_chromium_missing() {
  local name="the onboarding script fails when Playwright's Chromium is not installed"
  setup_access
  add_workspace_with_playwright
  run_check
  if [ "$STATUS" -eq 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^FAIL.*Chromium'; then
    fail "$name" "Expected a FAIL line for Chromium. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_passes_when_chromium_installed() {
  local name="the onboarding script passes when Playwright's Chromium is installed"
  setup_access
  add_workspace_with_playwright
  mkdir -p "$HOME/.cache/ms-playwright/chromium-0000"
  run_check
  if [ "$STATUS" -ne 0 ] || ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*Chromium'; then
    fail "$name" "Expected a PASS line for Chromium and exit status 0. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_guided_installs_chromium_only_after_yes() {
  local name="in guided mode, Chromium is installed only after Yes"
  setup_access
  add_workspace_with_playwright
  run_guided '\n'
  if grep -q 'playwright install' "$PNPM_LOG" 2>/dev/null; then
    fail "$name" "Chromium was installed after an empty answer."
    teardown
    return
  fi
  teardown
  setup_access
  add_workspace_with_playwright
  run_guided 'y\n'
  if ! grep -q '^exec playwright install --with-deps chromium$' "$PNPM_LOG" 2>/dev/null; then
    fail "$name" "Expected 'pnpm exec playwright install --with-deps chromium' after Yes. Output was:"$'\n'"$OUTPUT"
  elif ! printf '%s\n' "$OUTPUT" | grep -q '^PASS.*Chromium'; then
    fail "$name" "Expected Chromium to pass when checked again. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

echo "onboarding tests: SuperAdmin, Zero Trust, and Chromium"
echo

test_fails_when_superadmin_missing
test_passes_when_superadmin_set_and_never_prints_it
test_fails_when_superadmin_not_plain_email
test_fails_when_zero_trust_not_enabled
test_passes_when_zero_trust_enabled
test_guided_zero_trust_rechecks_and_changes_nothing
test_fails_when_chromium_missing
test_passes_when_chromium_installed
test_guided_installs_chromium_only_after_yes

# --- Game-client toolchain ---------------------------------------------------------


setup_client
install_fake_toolchain
run_check
name="onboarding passes a complete game-client toolchain"
if line "Godot 4.6.3 is installed" | grep -q '^PASS' \
  && line "Android export templates" | grep -q '^PASS' \
  && line "JDK 17" | grep -q '^PASS' \
  && line "Android SDK" | grep -q '^PASS'; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -Ei 'godot|template|jdk|android')"
fi
teardown

setup_client
run_check
name="onboarding fails each missing game-client tool with a hint"
if line "Godot" | grep -q '^FAIL' && line "export templates" | grep -q '^FAIL' \
  && line "JDK" | grep -q '^FAIL' && line "Android SDK" | grep -q '^FAIL' \
  && printf '%s\n' "$OUTPUT" | grep -q "Fix: .*devops/onboarding.sh\|Fix: .*sdkmanager\|Fix: .*openjdk-17"; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -Ei -A1 'godot|template|jdk|android')"
fi
teardown

setup_client
install_fake_toolchain "4.7.2.stable.official.abc"
run_check
name="onboarding fails a Godot version other than 4.6.3"
if line "Godot" | grep -q '^FAIL' && line "Godot" | grep -q "4.7.2"; then
  pass "$name"
else
  fail "$name" "$(line Godot)"
fi
teardown

setup_client
install_fake_toolchain "" "21.0.4"
run_check
name="onboarding fails a JDK other than 17"
if line "JDK" | grep -q '^FAIL'; then pass "$name"; else fail "$name" "$(line JDK)"; fi
teardown

setup_client
install_fake_toolchain
rm -rf "$HOME/Android/Sdk/build-tools"
run_check
name="onboarding fails an Android SDK without build tools 36.0.0"
if line "Android SDK" | grep -q '^FAIL' && line "Android SDK" | grep -q "36.0.0"; then
  pass "$name"
else
  fail "$name" "$(line 'Android SDK')"
fi
teardown

setup_client
run_guided_no
name="guided onboarding downloads and installs nothing for the game client when every answer is No"
if ! grep -Eq "^curl .*(godot|Godot)|^sudo .*openjdk|^sdkmanager|^unzip" "$CALLS" \
  && printf '%s\n' "$OUTPUT" | grep -q "1.26 GB\|1.2 GB"; then
  pass "$name"
else
  fail "$name" "calls: $(cat "$CALLS")"
fi
teardown

# --- Dev upload key and Android build template --------------------------------

setup_client
install_fake_toolchain
run_check
name="onboarding passes the registered dev upload key"
if line "dev upload key" | grep -q '^PASS' && grep -q "^keytool -list -v -keystore .*debug.keystore -alias androiddebugkey -storepass:env " "$CALLS"; then
  pass "$name"
else
  fail "$name" "$(line 'dev upload key'); calls: $(cat "$CALLS")"
fi
teardown

setup_client
install_fake_toolchain
rm -f "$HOME/.local/share/godot/keystores/debug.keystore"
run_check
name="onboarding fails a missing dev upload key and says to restore it from the backup"
if line "dev upload key" | grep -q '^FAIL' && printf '%s\n' "$OUTPUT" | grep -q "Fix: .*backup"; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -A1 'upload key')"
fi
teardown

setup_client
install_fake_toolchain
export FAKE_KEY_SHA1="00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:00:11:22:33"
run_check
unset FAKE_KEY_SHA1
name="onboarding fails a key whose SHA-1 is not the registered one"
if line "registered dev upload key" | grep -q '^FAIL'; then
  pass "$name"
else
  fail "$name" "$(printf '%s\n' "$OUTPUT" | grep -A1 'upload key')"
fi
teardown

setup_client
install_fake_toolchain
rm -f "$HOME/.local/share/godot/keystores/debug.keystore"
run_guided_no
name="guided onboarding never makes a new dev upload key"
if [ ! -e "$HOME/.local/share/godot/keystores/debug.keystore" ] && ! grep -q "keytool -genkeypair" "$CALLS"; then
  pass "$name"
else
  fail "$name" "calls: $(cat "$CALLS")"
fi
teardown

setup_client
install_fake_toolchain
rm -f "$HOME/.local/share/godot/export_templates/4.6.3.stable/android_source.zip"
run_check
name="onboarding fails when Godot's Android build template is missing"
if line "export templates" | grep -q '^FAIL'; then
  pass "$name"
else
  fail "$name" "$(line 'templates')"
fi
teardown

echo
echo "onboarding tests: $passed passed, $failed failed, $blocked blocked"

if [ "$failed" -gt 0 ]; then
  exit 1
elif [ "$blocked" -gt 0 ]; then
  exit 2
fi
exit 0
