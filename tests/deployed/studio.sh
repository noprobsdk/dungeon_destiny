#!/usr/bin/env bash
# Deployed-environment tests for Content Studio: dd-dev-studio-web is behind
# Cloudflare Access, and dd-dev-studio-api has no public address. They do not
# sign in and change nothing. Run after every studio-web or studio-api deploy.
#
# Each FR that changes Content Studio's access updates these checks in the same
# commit. Origin: FR-00003.
#
# Usage: tests/deployed/studio.sh
# Exit status: 0 when every test passes, 1 when any test fails, 2 when no test
# fails but at least one is blocked.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$REPO_ROOT/tests/deployed/lib.sh"

STUDIO_WEB="https://dd-dev-studio-web.hj-d8e.workers.dev"
STUDIO_API="https://dd-dev-studio-api.hj-d8e.workers.dev"
ACCESS_HOST="dd-main-team.cloudflareaccess.com"

# Prints "<status> <redirect host>" for a request without following redirects.
probe() {
  curl --silent --output /dev/null --max-time 20 \
    --write-out '%{http_code} %{redirect_url}' "$1" | sed -E 's#^([0-9]+) https?://([^/]+).*#\1 \2#'
}

check_redirect() {
  local name="$1" url="$2" result
  result="$(probe "$url")"
  if [ -z "$result" ] || [ "${result%% *}" = "000" ]; then
    block "$name" "$url could not be reached."
  elif [ "$result" = "302 $ACCESS_HOST" ]; then
    pass "$name"
  else
    fail "$name" "Expected a 302 redirect to $ACCESS_HOST, got: $result"
  fi
}

echo "Deployed tests for Content Studio"
echo

check_redirect "studio: without signing in, studio-web pages redirect to Access" "$STUDIO_WEB/"
check_redirect "studio: without signing in, studio-web API calls redirect to Access" "$STUDIO_WEB/api/me"

name="studio: studio-api has no workers.dev address"
result="$(probe "$STUDIO_API/")"
if [ -z "$result" ] || [ "${result%% *}" = "000" ]; then
  block "$name" "$STUDIO_API could not be reached."
elif [ "${result%% *}" = "404" ]; then
  pass "$name"
else
  fail "$name" "Expected HTTP 404 from $STUDIO_API, got: $result"
fi

finish "studio"
