#!/usr/bin/env bash
# FR-00006 tests for the account column of devops/logs/tail.sh: calls made
# with a valid access token show their accountId, shortened to 8 characters
# as the app shows it, so the output can be shared.
#
# A stand-in curl answers with a fixed Workers Logs response, so these tests
# need no credentials and no network. They need jq.
#
# Usage: tests/FR-00006/logs_tail_account_test.sh
# Exit status: 0 when every test passes, 1 when any test fails, 2 without jq.

set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$REPO_ROOT/devops/logs/tail.sh"
command -v jq >/dev/null 2>&1 || { echo "BLOCKED FR-00006: jq is not installed."; exit 2; }

passed=0
failed=0
pass() { passed=$((passed + 1)); echo "PASS    $1"; }
fail() { failed=$((failed + 1)); echo "FAIL    $1"; [ -n "${2:-}" ] && echo "        $2"; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"
cat >"$WORK/bin/curl" <<STUB
#!/usr/bin/env bash
cat >/dev/null
cat "$WORK/answer.json"
STUB
chmod +x "$WORK/bin/curl"
cat >"$WORK/answer.json" <<'JSON'
{"success": true, "errors": [], "result": {"events": {"events": [
  {"timestamp": 1798380129000, "source": {"event": "request", "requestId": "rid-1", "method": "POST", "path": "/auth/sign-in", "status": 200, "accountId": "43ba6062-1111-4222-8333-444455556666"}},
  {"timestamp": 1798380130000, "source": {"event": "request", "requestId": "rid-2", "method": "GET", "path": "/health", "status": 200}}
]}}}
JSON

OUT="$(PATH="$WORK/bin:$PATH" CLOUDFLARE_ACCOUNT_ID=a CLOUDFLARE_EMAIL=e@example.invalid CLOUDFLARE_API_KEY=k "$SCRIPT" 2>&1)"
STATUS=$?

column() { # $1: requestId, $2: header name -> that line's value
  printf '%s\n' "$OUT" | awk -F'\t' -v rid="$1" -v col="$2" '
    NR == 1 { for (i = 1; i <= NF; i++) if ($i == col) c = i; next }
    $NF == rid { print $c }'
}

name="FR-00006: tail shows the accountId of authenticated calls, shortened to 8 characters"
if [ "$STATUS" -eq 0 ] && [ "$(column rid-1 account)" = "43ba6062" ]; then pass "$name"; else fail "$name" "output: $OUT"; fi

name="FR-00006: tail shows - as the account of calls without an access token"
if [ "$(column rid-2 account)" = "-" ]; then pass "$name"; else fail "$name" "output: $OUT"; fi

name="FR-00006: tail never prints a full accountId"
if ! printf '%s' "$OUT" | grep -q '1111-4222'; then pass "$name"; else fail "$name" "output: $OUT"; fi

name="FR-00006: requestId stays the last column"
if [ "$(printf '%s\n' "$OUT" | head -n 1 | awk -F'\t' '{print $NF}')" = "requestId" ]; then pass "$name"; else fail "$name" "output: $OUT"; fi

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
