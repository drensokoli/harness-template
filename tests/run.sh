#!/usr/bin/env bash
# Runs every test file; exit 1 if any failed.
cd "$(dirname "$0")" || exit 1
status=0
for t in test-*.sh; do
  echo "== $t"
  bash "$t" || status=1
done
[ "$status" -eq 0 ] && echo "ALL TESTS PASSED" || echo "SOME TESTS FAILED"
exit $status
