#!/usr/bin/env bash
# Tests for devops/env.sh and devops/player-identity/check-dev.sh.
# Stand-ins replace Terraform, the log script and the query script, so these
# tests need no credentials and no network, and change nothing.
#
# Usage: tests/devops/dev_tools_test.sh
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_SH="$REPO_ROOT/devops/env.sh"
CHECK="$REPO_ROOT/devops/player-identity/check-dev.sh"

passed=0
failed=0
pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
printf 'CLOUDFLARE_ACCOUNT_ID=acct-secret-value\nCLOUDFLARE_API_KEY=key-secret-value\nCLOUDFLARE_EMAIL=a@example.invalid\nSTUDIO_SUPERADMIN_EMAIL=b@example.invalid\n' >"$WORK/cloudflare.env"

test_env_loads_without_printing() {
  local name="source devops/env.sh loads the credentials and Terraform variables, prints no values, and moves to the repository root"
  local out
  out="$(cd /tmp && env -i HOME="$WORK" PATH=/usr/bin:/bin DD_CREDENTIALS_FILE="$WORK/cloudflare.env" bash -c \
    "source '$ENV_SH' && echo \"pwd=\$PWD\" && echo \"tf=\${TF_VAR_cloudflare_account_id}\" && echo \"s3=\${AWS_ENDPOINT_URL_S3}\" && echo \"path=\$PATH\"" 2>&1)"
  if ! grep -qx "pwd=$REPO_ROOT" <<<"$out"; then fail "$name" "Not in the repository root: $out"
  elif ! grep -qx "tf=acct-secret-value" <<<"$out"; then fail "$name" "TF_VAR_cloudflare_account_id not set."
  elif ! grep -qx "s3=https://acct-secret-value.r2.cloudflarestorage.com" <<<"$out"; then fail "$name" "R2 address not set."
  elif ! grep -q "path=$WORK/.local/share/pnpm" <<<"$out"; then fail "$name" "pnpm not on PATH."
  elif grep -v '^\(tf\|s3\|path\|pwd\)=' <<<"$out" | grep -q 'secret-value\|example.invalid'; then fail "$name" "A value was printed: $out"
  else pass "$name"; fi
}

test_env_refuses_to_run() {
  local name="devops/env.sh refuses to be run instead of sourced"
  local out status
  out="$(bash "$ENV_SH" 2>&1)"; status=$?
  if [ "$status" -ne 0 ] && grep -q 'source devops/env.sh' <<<"$out"; then pass "$name"; else fail "$name" "Status $status: $out"; fi
}

test_env_missing_file() {
  local name="devops/env.sh explains a missing credential file"
  local out
  out="$(env -i HOME="$WORK" PATH=/usr/bin:/bin DD_CREDENTIALS_FILE="$WORK/none.env" bash -c "source '$ENV_SH' || echo returned=\$?" 2>&1)"
  if grep -q 'onboarding.sh' <<<"$out" && grep -q 'returned=1' <<<"$out"; then pass "$name"; else fail "$name" "$out"; fi
}

make_stubs() {
  # $1: Terraform's exit status.
  STUBS="$WORK/stubs"; rm -rf "$STUBS"; mkdir -p "$STUBS"; : >"$WORK/calls"
  printf '#!/usr/bin/env bash\necho "tail $*" >>"%s"\n' "$WORK/calls" >"$STUBS/tail.sh"
  printf '#!/usr/bin/env bash\necho "query $*" >>"%s"\n' "$WORK/calls" >"$STUBS/query.sh"
  printf '#!/usr/bin/env bash\necho "terraform $*" >>"%s"\nexit %s\n' "$WORK/calls" "$1" >"$STUBS/terraform"
  chmod +x "$STUBS"/*
}

# shellcheck disable=SC2120  # the tests pass arguments only to some calls
run_check() {
  OUTPUT="$(env CLOUDFLARE_API_KEY=k CLOUDFLARE_ACCOUNT_ID=a TF_VAR_cloudflare_account_id=a \
    LOGS_TAIL="$STUBS/tail.sh" PLAYER_QUERY="$STUBS/query.sh" TERRAFORM="$STUBS/terraform" \
    bash "$CHECK" "$@" 2>&1)"
  STATUS=$?
}

test_check_runs_every_read_only_check() {
  local name="check-dev.sh reads the log, plans Terraform, and runs the Player D1 queries, read-only"
  make_stubs 0
  run_check
  if [ "$STATUS" -ne 0 ]; then fail "$name" "Status $STATUS: $OUTPUT"
  elif ! grep -qx 'tail -n 20' "$WORK/calls"; then fail "$name" "Log not read with -n 20."
  elif ! grep -q 'terraform .*plan -detailed-exitcode' "$WORK/calls"; then fail "$name" "terraform plan not run."
  elif grep -q 'apply' "$WORK/calls"; then fail "$name" "Something was applied."
  else
    local q
    for q in migrations accounts sign-ins refresh-tokens; do
      grep -qx "query $q" "$WORK/calls" || { fail "$name" "query $q not run."; return; }
    done
    pass "$name"
  fi
}

test_check_fails_on_terraform_changes() {
  local name="check-dev.sh fails when terraform plan finds changes"
  make_stubs 2
  run_check
  if [ "$STATUS" -eq 1 ] && grep -q 'FAIL.*terraform plan' <<<"$OUTPUT"; then pass "$name"; else fail "$name" "Status $STATUS: $OUTPUT"; fi
}

test_check_needs_environment() {
  local name="check-dev.sh refuses to run before devops/env.sh is loaded"
  local out status
  out="$(env -u CLOUDFLARE_API_KEY -u CLOUDFLARE_ACCOUNT_ID -u TF_VAR_cloudflare_account_id bash "$CHECK" 2>&1)"; status=$?
  if [ "$status" -eq 2 ] && grep -q 'source devops/env.sh' <<<"$out"; then pass "$name"; else fail "$name" "Status $status: $out"; fi
}

test_env_loads_without_printing
test_env_refuses_to_run
test_env_missing_file
test_check_runs_every_read_only_check
test_check_fails_on_terraform_changes
test_check_needs_environment

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
