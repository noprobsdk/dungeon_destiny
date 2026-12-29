#!/usr/bin/env bash
# Runs Dungeon Destiny's general test suite (DD-025), or an open Feature
# Request's own tests with --fr.
#
# Usage, from anywhere:
#   tests/run.sh               the general suite: Vitest, the type check, the
#                              shell tests in tests/<component>/, the end-to-end
#                              tests, and ShellCheck
#   tests/run.sh --fr <n>      the tests in tests/fr/FR-<n>/ (Vitest with
#                              DD_FR=<n>, and its shell tests) and the Godot
#                              client tests in apps/game-client/tests/fr/FR-<n>/,
#                              which may fail
#
# Each part is reported as PASS, FAIL, or BLOCKED. A part is blocked when its
# tool is missing, or when a shell test exits with 2 because it lacks a tool
# or credentials. tests/deployed/, tests/lib/, and tests/fr/ never run in the
# general suite. It never prints credentials.
#
# Exit status: 0 when everything passed, 1 when anything failed, 2 when
# nothing failed but something was blocked.

set -u

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$script_dir/.." && pwd)"
cd "$REPO_ROOT" || exit 1

fr=""
case "${1:-}" in
  "") ;;
  --fr)
    if ! [[ "${2:-}" =~ ^[0-9]{1,5}$ ]] || [ $# -ne 2 ]; then
      echo "Usage: tests/run.sh [--fr <number>]" >&2
      exit 64
    fi
    fr="$((10#$2))" ;;
  *) echo "Usage: tests/run.sh [--fr <number>]" >&2; exit 64 ;;
esac

passed=0; failed=0; blocked=0
report() { # $1: PASS, FAIL, or BLOCKED; $2: part; $3: reason
  case "$1" in PASS) passed=$((passed + 1)) ;; FAIL) failed=$((failed + 1)) ;; BLOCKED) blocked=$((blocked + 1)) ;; esac
  printf '%-8s%s%s\n' "$1" "$2" "${3:+  ($3)}"
}
has() { command -v "$1" >/dev/null 2>&1; }

# Runs one command as a part; its output is shown only when it fails.
part() { # $1: name; rest: command
  local name="$1" output status; shift
  output="$("$@" 2>&1)"; status=$?
  case "$status" in
    0) report PASS "$name" ;;
    2) report BLOCKED "$name" "it reported a missing tool or credentials" ;;
    *)
      report FAIL "$name" "exit $status"
      # The failed checks first, then the end of the output.
      { printf '%s\n' "$output" | grep -E '^ *FAIL' | head -n 20; printf '%s\n' "$output" | tail -n 20; } | sed 's/^/        /' ;;
  esac
}

shell_tests() { # $@: folders
  local file
  while IFS= read -r file; do
    part "shell ${file#"$REPO_ROOT"/}" bash "$file"
  done < <(find "$@" -type f -name '*_test.sh' 2>/dev/null | sort)
}

if [ -n "$fr" ]; then
  dir="tests/fr/FR-$(printf '%05d' "$fr")"
  [ -d "$dir" ] || { echo "No folder $dir."; exit 1; }
  echo "== Feature Request $fr: $dir"
  if has pnpm; then
    part "vitest $dir" env DD_FR="$fr" pnpm exec vitest run "$dir" --passWithNoTests
  else
    report BLOCKED "vitest" "pnpm is not installed"
  fi
  shell_tests "$dir"
  client_dir="apps/game-client/tests/fr/FR-$(printf '%05d' "$fr")"
  if [ -d "$client_dir" ]; then
    part "gut $client_dir" bash tests/client/client_test.sh "res://tests/fr/FR-$(printf '%05d' "$fr")/"
  fi
else
  echo "== General suite"
  if has pnpm; then
    part "vitest" pnpm test
    part "typecheck" pnpm run typecheck
    part "e2e" pnpm run test:e2e
  else
    report BLOCKED "vitest" "pnpm is not installed"
    report BLOCKED "typecheck" "pnpm is not installed"
    report BLOCKED "e2e" "pnpm is not installed"
  fi
  mapfile -t component_dirs < <(find tests -mindepth 1 -maxdepth 1 -type d ! -name deployed ! -name fr ! -name lib | sort)
  [ "${#component_dirs[@]}" -gt 0 ] && shell_tests "${component_dirs[@]}"
  if has shellcheck; then
    mapfile -t scripts < <(find devops tests -type f -name '*.sh' 2>/dev/null | sort)
    part "shellcheck" shellcheck "${scripts[@]}"
  else
    report BLOCKED "shellcheck" "shellcheck is not installed"
  fi
fi

echo
echo "Summary: $passed passed, $failed failed, $blocked blocked"
[ "$failed" -gt 0 ] && exit 1
[ "$blocked" -gt 0 ] && exit 2
exit 0
