#!/usr/bin/env bash
# Deployed-environment tests for dd-dev-gateway: the current behaviour of the
# live Worker. They call it over HTTPS with made-up values only, so they create
# no Account and change nothing. Run after every gateway deploy.
#
# Each FR that changes the gateway updates these checks in the same commit.
# Origins: /health and errors FR-00001; app version FR-00005; Player Identity
# FR-00006.
#
# Usage: tests/deployed/gateway.sh
# Exit status: 0 when every test passes, 1 when any test fails, 2 when no test
# fails but at least one is blocked.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$REPO_ROOT/tests/deployed/lib.sh"

URL="https://dd-dev-gateway.hj-d8e.workers.dev"
CRED_FILE="$HOME/.config/dungeon-destiny/cloudflare.env"
PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
PATH="$PNPM_HOME/bin:$PNPM_HOME:$PATH"

# Calls the gateway; sets STATUS, HEADERS, and BODY.
# Usage: fetch METHOD PATH [app|none] [JSON body] [Authorization header]
fetch() {
  local method="$1" path="$2" app="${3:-none}" body="${4:-}" authorization="${5:-}" tmp
  tmp="$(mktemp -d)"
  local args=(-sS --max-time 20 -X "$method" -D "$tmp/h" -o "$tmp/b" -w '%{http_code}')
  case "$app" in
    none) ;;
    *) args+=(-H "X-App-Platform: android" -H "X-App-Build: $app") ;;
  esac
  [ -n "$body" ] && args+=(-H "Content-Type: application/json" --data "$body")
  [ -n "$authorization" ] && args+=(-H "Authorization: $authorization")
  STATUS="$(curl "${args[@]}" "$URL$path" 2>/dev/null)"
  HEADERS="$(cat "$tmp/h" 2>/dev/null)"
  BODY="$(cat "$tmp/b" 2>/dev/null)"
  rm -rf "$tmp"
}

expect_error() {
  local name="$1" status="$2" code="$3"
  if [ "$STATUS" = "$status" ] && [ "$(field .status)" = "error" ] && [ "$(field .code)" = "$code" ] && [ "$(field .data)" = "null" ]; then
    pass "$name"
  else
    fail "$name" "HTTP $STATUS, code $(field .code)"
  fi
}

echo "Deployed tests for $URL"
echo
if ! command -v jq >/dev/null 2>&1; then
  block "gateway: deployed tests" "jq is not installed."
  finish "gateway"
fi
fetch GET /health
if [ -z "$STATUS" ] || [ "$STATUS" = "000" ]; then
  block "gateway: deployed tests" "$URL could not be reached."
  finish "gateway"
fi

# --- /health and the standard response -------------------------------------

name="gateway: GET /health without app headers returns the standard ok response"
fetch GET /health
if [ "$STATUS" = "200" ] && [ "$(field .status)" = "ok" ] && [ "$(field .code)" = "null" ] && [ "$(field .data)" = "null" ] \
  && [ "$(field .meta.service)" = "gateway" ] && [ "$(field .meta.environment)" = "dev" ]; then
  pass "$name"
else
  fail "$name" "HTTP $STATUS: $BODY"
fi

name="gateway: /health reports the version that is actually deployed, with a dev tag"
if [ ! -f "$CRED_FILE" ] || ! command -v pnpm >/dev/null 2>&1; then
  block "$name" "The credential file or pnpm is missing, so the deployed version cannot be read."
else
  reported="$(field .meta.version.id)"
  tag="$(field .meta.version.tag)"
  deployed="$(
    # shellcheck source=/dev/null
    source "$CRED_FILE"
    cd "$REPO_ROOT/apps/gateway" && pnpm exec wrangler deployments status --env dev --json 2>/dev/null |
      jq -r '.versions[0].version_id // empty'
  )"
  if [ -z "$deployed" ]; then
    fail "$name" "Wrangler reported no deployment for dd-dev-gateway."
  elif [ "$reported" != "$deployed" ]; then
    fail "$name" "/health reports version $reported, but Wrangler reports $deployed."
  elif ! [[ "$tag" =~ ^dev-[0-9]{8}-[0-9]{6}$ ]]; then
    fail "$name" "The version tag '$tag' is not in the form dev-YYYYMMDD-HHMMSS."
  else
    pass "$name"
  fi
fi

name="gateway: another method on /health returns 405 with Allow: GET"
fetch POST /health
if [ "$STATUS" = "405" ] && grep -qi '^allow: GET' <<<"$HEADERS" && [ "$(field '.status + " " + .code')" = "error METHOD_NOT_ALLOWED" ]; then
  pass "$name"
else
  fail "$name" "HTTP $STATUS: $BODY"
fi

name="gateway: an unknown path returns 404 NOT_FOUND"
fetch GET /does-not-exist
if [ "$STATUS" = "404" ] && [ "$(field '.status + " " + .code')" = "error NOT_FOUND" ]; then
  pass "$name"
else
  fail "$name" "HTTP $STATUS: $BODY"
fi

# --- App version check (DD-023). Dev thresholds are 1, so build 0 is too old.

name="gateway: /app/version answers build 1 as supported and up to date"
fetch GET /app/version 1
if [ "$STATUS" = "200" ] && [ "$(field .data.supported)" = "true" ] && [ "$(field .data.upToDate)" = "true" ] \
  && [ "$(field .data.minimumBuild)" = "1" ] && [ "$(field .data.recommendedBuild)" = "1" ]; then
  pass "$name"
else
  fail "$name" "HTTP $STATUS: $BODY"
fi

name="gateway: /app/version answers an https update link"
case "$(field .data.updateUrl)" in
  https://*) pass "$name" ;;
  *) fail "$name" "updateUrl: $(field .data.updateUrl)" ;;
esac

name="gateway: /app/version answers build 0 as not supported"
fetch GET /app/version 0
if [ "$STATUS" = "200" ] && [ "$(field .data.supported)" = "false" ]; then
  pass "$name"
else
  fail "$name" "HTTP $STATUS: $BODY"
fi

fetch GET /health 0
expect_error "gateway: /health refuses build 0 with HTTP 426 APP_UPDATE_REQUIRED" 426 APP_UPDATE_REQUIRED

fetch GET /app/version
expect_error "gateway: /app/version without the app headers answers HTTP 400 INVALID_APP_HEADERS" 400 INVALID_APP_HEADERS

# --- Player Identity (DD-024) ----------------------------------------------

fetch GET /me 1
expect_error "gateway: GET /me without a token answers HTTP 401 AUTH_REQUIRED" 401 AUTH_REQUIRED

fetch GET /me 1 "" "Bearer eyJhbGciOiJub25lIn0.eyJzdWIiOiJtYWRlLXVwIn0."
expect_error "gateway: GET /me with an unsigned token answers HTTP 401 AUTH_REQUIRED" 401 AUTH_REQUIRED

fetch POST /auth/sign-in 1 '{"provider":"google_play_games","serverAuthCode":"4/made-up-server-auth-code"}'
expect_error "gateway: sign-in with a made-up Play Games code answers HTTP 401 SIGN_IN_FAILED" 401 SIGN_IN_FAILED

fetch POST /auth/sign-in 1 '{"provider":"guest","serverAuthCode":"x"}'
expect_error "gateway: sign-in with an unknown provider answers HTTP 400 INVALID_REQUEST" 400 INVALID_REQUEST

made_up="$(head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n')"
fetch POST /auth/refresh 1 "{\"refreshToken\":\"$made_up\"}"
expect_error "gateway: refresh with a made-up token answers HTTP 401 INVALID_REFRESH_TOKEN" 401 INVALID_REFRESH_TOKEN

finish "gateway"
