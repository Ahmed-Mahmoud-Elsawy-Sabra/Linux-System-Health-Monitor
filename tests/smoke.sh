#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export LOG_DIR="$tmp"
export CPU_THRESHOLD=0 MEM_THRESHOLD=0 DISK_THRESHOLD=0
bash -n "$root/scripts/monitor.sh"
bash "$root/scripts/monitor.sh" --once
grep -Eq 'CPU=[0-9]+% MEM=[0-9]+% DISK=[0-9]+%' "$tmp/health.log"
test "$(grep -c 'ALERT:' "$tmp/alerts.log")" -eq 3
assert_invalid() {
  set +e
  "$@" >"$tmp/error.log" 2>&1
  rc=$?
  set -e
  test "$rc" -eq 2
}
assert_invalid env CPU_THRESHOLD=101 bash "$root/scripts/monitor.sh" --once
assert_invalid env MEM_THRESHOLD=08 bash "$root/scripts/monitor.sh" --once
assert_invalid env INTERVAL_SECONDS=0 bash "$root/scripts/monitor.sh" --once
assert_invalid bash "$root/scripts/monitor.sh" --bad
echo "Monitor smoke tests passed"
