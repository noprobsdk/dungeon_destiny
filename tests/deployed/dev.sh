#!/usr/bin/env bash
# Runs every deployed-environment test against dev: the gateway and Content
# Studio. Exit status: 0 when all pass, 1 when any fails, 2 when none fails but
# at least one is blocked.

set -u
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
worst=0
for suite in gateway studio; do
  "$dir/$suite.sh"
  status=$?
  [ "$status" -eq 1 ] && worst=1
  [ "$status" -eq 2 ] && [ "$worst" -eq 0 ] && worst=2
  echo
done
exit "$worst"
