#!/usr/bin/env bash
# FR-00006: the read-only server checks of the FR-00006 test plan (§16), in
# one run, after the tablet checks:
#   1. the last gateway log lines (accountId, never tokens);
#   2. terraform plan reports no changes;
#   3. no Player D1 migration is waiting;
#   4. Player D1's accounts, sign-ins and refresh tokens (shortened IDs only).
# It changes nothing. Read the output before sharing it.
#
# Usage, from anywhere:
#   source devops/env.sh
#   devops/player-identity/check-dev.sh [-n log-lines]
#
# Exit status: 0 when every check ran and Terraform reports no changes,
# 1 otherwise, or 2 for a usage error or missing credentials.

set -u

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
LOGS_TAIL="${LOGS_TAIL:-$repo_root/devops/logs/tail.sh}"
PLAYER_QUERY="${PLAYER_QUERY:-$repo_root/devops/db/player-query.sh}"
TERRAFORM="${TERRAFORM:-terraform}"

lines=20
if [ $# -gt 0 ]; then
  if [ "$1" != "-n" ] || [ $# -ne 2 ]; then
    sed -n 's/^# \{0,1\}//; /^Usage,/,/^Exit status/p' "${BASH_SOURCE[0]}" | sed '$d' >&2
    exit 2
  fi
  lines="$2"
fi

if [ -z "${CLOUDFLARE_API_KEY:-}" ] || [ -z "${CLOUDFLARE_ACCOUNT_ID:-}" ] || [ -z "${TF_VAR_cloudflare_account_id:-}" ]; then
  echo "The dev environment is not loaded. Run first: source devops/env.sh" >&2
  exit 2
fi

failed=0
results=()
step() { echo; echo "== $1"; }
record() { if [ "$2" -eq 0 ]; then results+=("PASS    $1"); else results+=("FAIL    $1"); failed=1; fi; }

step "1. Gateway log, last $lines lines"
"$LOGS_TAIL" -n "$lines"
record "gateway log read" $?

step "2. terraform plan (dev)"
"$TERRAFORM" -chdir="$repo_root/infra/terraform/envs/dev" plan -detailed-exitcode -input=false -lock=false
case $? in
  0) record "terraform plan: no changes" 0 ;;
  2) record "terraform plan: no changes (it found changes)" 1 ;;
  *) record "terraform plan ran" 1 ;;
esac

step "3. Player D1 migrations"
"$PLAYER_QUERY" migrations
record "Player D1 migrations listed" $?

for q in accounts sign-ins refresh-tokens; do
  step "4. Player D1 $q"
  "$PLAYER_QUERY" "$q"
  record "Player D1 $q read" $?
done

echo
echo "== Summary"
printf '%s\n' "${results[@]}"
exit "$failed"
