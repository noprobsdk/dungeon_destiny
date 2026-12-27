#!/usr/bin/env bash
# FR-00006 tests for devops/db/player-query.sh, the read-only Player D1 query
# script.
#
# A stand-in wrangler records its arguments, so these tests need no
# credentials, no network, and no database, and change nothing.
#
# Usage: tests/FR-00006/player_query_test.sh
# Exit status: 0 when every test passes, 1 when any test fails.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$REPO_ROOT/devops/db/player-query.sh"

passed=0
failed=0

pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }

setup() {
  WORK="$(mktemp -d)"
  FAKEBIN="$WORK/fakebin"
  WRANGLER_LOG="$WORK/wrangler.log"
  mkdir -p "$FAKEBIN"
  : >"$WRANGLER_LOG"
  export WRANGLER_LOG
  cat >"$FAKEBIN/wrangler" <<'STUB'
#!/usr/bin/env bash
{ echo "cwd=$PWD"; printf 'arg=%s\n' "$@"; } >>"$WRANGLER_LOG"
exit 0
STUB
  chmod +x "$FAKEBIN/wrangler"
}

teardown() { rm -rf "$WORK"; }

run_script() {
  if [ "${NO_CREDENTIALS:-0}" = 1 ]; then
    OUTPUT="$(env -u CLOUDFLARE_API_KEY -u CLOUDFLARE_EMAIL -u CLOUDFLARE_ACCOUNT_ID \
      PATH="$FAKEBIN:$PATH" bash "$SCRIPT" "$@" 2>&1)"
  else
    OUTPUT="$(env CLOUDFLARE_API_KEY=test-key CLOUDFLARE_EMAIL=test@example.invalid \
      CLOUDFLARE_ACCOUNT_ID=test-account PATH="$FAKEBIN:$PATH" bash "$SCRIPT" "$@" 2>&1)"
  fi
  STATUS=$?
}

logged() { grep -qxF -- "$1" "$WRANGLER_LOG"; }
logged_sql() { grep -A1 -xF 'arg=--command' "$WRANGLER_LOG" | sed -n 's/^arg=//p' | tail -n 1; }

NAMED="tables accounts sign-ins refresh-tokens"

test_script_exists() {
  local name="FR-00006: devops/db/player-query.sh exists and is executable"
  if [ -x "$SCRIPT" ]; then pass "$name"; else fail "$name" "$SCRIPT is missing or not executable."; fi
}

test_named_queries_run() {
  local q
  for q in $NAMED; do
    local name="FR-00006: player-query.sh $q runs one SELECT on dd-dev-player in apps/player"
    setup
    run_script "$q"
    if [ "$STATUS" -ne 0 ]; then
      fail "$name" "Exit status $STATUS. Output was:"$'\n'"$OUTPUT"
    elif ! logged "arg=execute" || ! logged "arg=dd-dev-player" || ! logged "arg=dev"; then
      fail "$name" "wrangler was not called with d1 execute dd-dev-player --env dev."
    elif ! logged "cwd=$REPO_ROOT/apps/player"; then
      fail "$name" "wrangler did not run in apps/player."
    elif ! logged_sql | grep -qiE '^[[:space:]]*select[[:space:]]'; then
      fail "$name" "The query is not a SELECT: $(logged_sql)"
    else
      pass "$name"
    fi
    teardown
  done
}

test_named_queries_hide_identifiers() {
  # Evidence rules: no full account_id, no Play Games player ID, no token hash.
  local name="FR-00006: no named query shows a full account ID, a player ID, or a token hash"
  local q sql bad=""
  for q in $NAMED; do
    setup
    run_script "$q"
    sql="$(logged_sql)"
    # Drop every safe use, then look for what is left.
    rest="$(printf '%s' "$sql" | sed -E 's/substr\(([a-z_.]*)account_id, *1, *8\)//g; s/length\(([a-z_.]*)token_hash\)//g; s/(JOIN|ON|WHERE|AND|=|BY)[^,]*account_id//g')"
    if printf '%s' "$rest" | grep -qE 'provider_player_id|token_hash|account_id'; then bad="$bad $q"; fi
    teardown
  done
  if [ -n "$bad" ]; then fail "$name" "These queries may show identifiers:$bad"; else pass "$name"; fi
}

test_migrations_runs() {
  local name="FR-00006: player-query.sh migrations lists, never applies, on dd-dev-player"
  setup
  run_script migrations
  if [ "$STATUS" -ne 0 ]; then
    fail "$name" "Exit status $STATUS. Output was:"$'\n'"$OUTPUT"
  elif ! logged "arg=migrations" || ! logged "arg=list" || ! logged "arg=dd-dev-player"; then
    fail "$name" "wrangler was not called with d1 migrations list dd-dev-player."
  elif logged "arg=apply"; then
    fail "$name" "wrangler was asked to apply migrations."
  else
    pass "$name"
  fi
  teardown
}

test_sql_refuses() {
  local label="$1" statement="$2"
  local name="FR-00006: player-query.sh sql refuses $label"
  setup
  run_script sql "$statement"
  if [ "$STATUS" -eq 0 ] || [ -s "$WRANGLER_LOG" ]; then
    fail "$name" "The script succeeded or ran wrangler."
  elif ! printf '%s\n' "$OUTPUT" | grep -q 'one SELECT statement'; then
    fail "$name" "No explanation. Output was:"$'\n'"$OUTPUT"
  else
    pass "$name"
  fi
  teardown
}

test_sql_runs_one_select() {
  local name="FR-00006: player-query.sh sql runs one SELECT statement as given"
  setup
  run_script sql "SELECT COUNT(*) FROM accounts;"
  if [ "$STATUS" -eq 0 ] && [ "$(logged_sql)" = "SELECT COUNT(*) FROM accounts" ]; then pass "$name"
  else fail "$name" "Status $STATUS, wrangler got: $(logged_sql)"; fi
  teardown
}

test_local_and_credentials() {
  local name="FR-00006: player-query.sh --local needs no credentials; Cloudflare refuses without them"
  setup
  NO_CREDENTIALS=1 run_script --local accounts
  local local_ok=$STATUS
  local local_flag=0; logged "arg=--local" && ! logged "arg=--remote" && local_flag=1
  teardown
  setup
  NO_CREDENTIALS=1 run_script accounts
  local remote_status=$STATUS remote_ran=0
  [ -s "$WRANGLER_LOG" ] && remote_ran=1
  teardown
  if [ "$local_ok" -eq 0 ] && [ "$local_flag" = 1 ] && [ "$remote_status" -ne 0 ] && [ "$remote_ran" = 0 ]; then
    pass "$name"
  else
    fail "$name" "local status $local_ok (flag $local_flag), remote status $remote_status (ran $remote_ran)."
  fi
}

test_unknown_query_refused() {
  local name="FR-00006: player-query.sh refuses an unknown query name and shows its usage"
  setup
  run_script drop-everything
  if [ "$STATUS" -ne 0 ] && [ ! -s "$WRANGLER_LOG" ] && printf '%s\n' "$OUTPUT" | grep -qi usage; then pass "$name"
  else fail "$name" "Status $STATUS. Output was:"$'\n'"$OUTPUT"; fi
  teardown
}

test_script_exists
test_named_queries_run
test_named_queries_hide_identifiers
test_migrations_runs
test_sql_runs_one_select
test_sql_refuses "a statement that is not a SELECT" "DELETE FROM accounts"
test_sql_refuses "more than one statement" "SELECT 1; DROP TABLE accounts"
test_sql_refuses "a missing statement" ""
test_local_and_credentials
test_unknown_query_refused

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
