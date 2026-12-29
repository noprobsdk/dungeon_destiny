#!/usr/bin/env bash
# Checks that tests live only where DD-025 allows them: the component folders,
# tests/deployed/, tests/lib/, and the fr/ folders. A test file in a
# tests/FR-* folder or under apps/game-client/tests/FR-* fails.
#
# Usage: bash <this file> [repository root]
# Exit status: 0 when the structure is right, 1 otherwise.

set -u

ROOT="${1:-$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)}"
cd "$ROOT" || exit 1

misplaced="$(find tests apps/game-client/tests -type f \
  \( -name '*_test.sh' -o -name '*.test.ts' -o -name '*.test.tsx' -o -name '*.e2e.ts' -o -name 'test_*.gd' \) 2>/dev/null \
  | grep -E '^(tests|apps/game-client/tests)/FR-[0-9]+/' || true)"
if [ -z "$misplaced" ]; then
  echo "PASS    every test is in a component, deployed, lib, or fr folder"
  echo; echo "1 passed, 0 failed"; exit 0
fi
echo "FAIL    tests are still in Feature Request folders:"
printf '%s\n' "$misplaced" | sed 's/^/        /'
echo; echo "0 passed, 1 failed"; exit 1
