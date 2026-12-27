#!/usr/bin/env bash
# FR-00006: read-only queries against Player D1 (dd-dev-player).
#
# Runs a named query, or one SELECT statement, with Wrangler. It never writes:
# accounts are made by Player Identity, and structure changes through numbered
# migrations. The named queries are safe to share: they show account IDs
# shortened to 8 characters, as the app does, and never Play Games player IDs
# or token hashes.
#
# Usage, from anywhere in the repository:
#   source devops/env.sh
#   devops/db/player-query.sh [--local] <query>
#
# Queries:
#   tables          the tables in the database
#   accounts        accounts with their number of sign-ins and active refresh tokens
#   sign-ins        sign-ins by provider, with the account and the latest sign-in
#   refresh-tokens  refresh tokens per account: active, replaced, revoked, hash length
#   migrations      the migrations not yet applied
#   sql "<SELECT ...>"  one SELECT statement; check its output before sharing it
#
# By default the script reads dd-dev-player in Cloudflare and needs the
# credential file loaded; --local reads the local database used by wrangler dev.
#
# Exit status: Wrangler's, 1 when the query is refused, or 2 for a usage error.

set -u

DATABASE="dd-dev-player"

usage() {
  sed -n 's/^# \{0,1\}//; /^Usage,/,/^Exit status/p' "${BASH_SOURCE[0]}" | sed '$d' >&2
}

refuse() {
  echo "$1" >&2
  exit 1
}

target="--remote"
if [ "${1:-}" = "--local" ]; then
  target="--local"
  shift
fi

query="${1:-}"
sql=""
case "$query" in
  tables)
    sql="SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name" ;;
  accounts)
    sql="SELECT substr(a.account_id, 1, 8) AS account, a.created_at, (SELECT COUNT(*) FROM account_sign_ins s WHERE s.account_id = a.account_id) AS sign_ins, (SELECT COUNT(*) FROM refresh_tokens t WHERE t.account_id = a.account_id AND t.replaced_at IS NULL AND t.revoked_at IS NULL) AS active_tokens FROM accounts a ORDER BY a.created_at" ;;
  sign-ins)
    sql="SELECT s.provider, substr(s.account_id, 1, 8) AS account, s.created_at, s.last_sign_in_at FROM account_sign_ins s ORDER BY s.last_sign_in_at DESC" ;;
  refresh-tokens)
    sql="SELECT substr(t.account_id, 1, 8) AS account, COUNT(*) AS tokens, SUM(t.replaced_at IS NULL AND t.revoked_at IS NULL) AS active, SUM(t.replaced_at IS NOT NULL) AS replaced, SUM(t.revoked_at IS NOT NULL) AS revoked, MIN(length(t.token_hash)) AS hash_length, MAX(t.created_at) AS latest FROM refresh_tokens t GROUP BY t.account_id ORDER BY latest DESC" ;;
  migrations)
    ;;
  sql)
    statement="${2:-}"
    statement="${statement#"${statement%%[![:space:]]*}"}"
    statement="${statement%"${statement##*[![:space:]]}"}"
    statement="${statement%;}"
    statement="${statement%"${statement##*[![:space:]]}"}"
    only_one="Only one SELECT statement is allowed; this script never changes the database."
    [ -n "$statement" ] || refuse "No statement given. $only_one"
    case "$statement" in
      *";"*) refuse "More than one statement given. $only_one" ;;
    esac
    first_word="${statement%%[[:space:]]*}"
    [ "${first_word^^}" = "SELECT" ] || refuse "The statement is not a SELECT. $only_one"
    sql="$statement" ;;
  *)
    usage
    exit 2 ;;
esac

if [ "$target" = "--remote" ]; then
  if [ -z "${CLOUDFLARE_API_KEY:-}" ] || [ -z "${CLOUDFLARE_EMAIL:-}" ] || [ -z "${CLOUDFLARE_ACCOUNT_ID:-}" ]; then
    refuse "The Cloudflare credentials are not loaded. Load them first, or use --local:
  source devops/env.sh"
  fi
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
cd "$repo_root/apps/player" || exit 1

if command -v wrangler >/dev/null 2>&1; then
  wrangler=(wrangler)
elif [ -x "$repo_root/apps/player/node_modules/.bin/wrangler" ]; then
  wrangler=("$repo_root/apps/player/node_modules/.bin/wrangler")
elif [ -x "$repo_root/node_modules/.bin/wrangler" ]; then
  wrangler=("$repo_root/node_modules/.bin/wrangler")
elif command -v pnpm >/dev/null 2>&1; then
  wrangler=(pnpm exec wrangler)
else
  refuse "Wrangler was not found. Install the dependencies first:
  pnpm install --frozen-lockfile"
fi

if [ "$query" = "migrations" ]; then
  exec "${wrangler[@]}" d1 migrations list "$DATABASE" "$target" --env dev
fi
exec "${wrangler[@]}" d1 execute "$DATABASE" "$target" --env dev --command "$sql"
