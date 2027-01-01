#!/usr/bin/env bash
set -u

LOG_DIR="${LOG_DIR:-/app/logs}"
CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-80}"
DISK_THRESHOLD="${DISK_THRESHOLD:-85}"
INTERVAL_SECONDS="${INTERVAL_SECONDS:-300}"

for metric in CPU_THRESHOLD MEM_THRESHOLD DISK_THRESHOLD; do
  value="${!metric}"
  if ! [[ "$value" =~ ^(0|[1-9][0-9]?|100)$ ]]; then
    echo "$metric must be an integer from 0 to 100" >&2; exit 2
  fi
done
if ! [[ "$INTERVAL_SECONDS" =~ ^[1-9][0-9]*$ ]]; then
  echo "INTERVAL_SECONDS must be a positive integer" >&2; exit 2
fi
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--once" ) ]]; then
  echo "Usage: $0 [--once]" >&2; exit 2
fi
mkdir -p "$LOG_DIR" || exit 1
LOG_FILE="$LOG_DIR/health.log"
ALERT_LOG="$LOG_DIR/alerts.log"

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }
record_alert() { printf '[%s] ALERT: %s\n' "$(timestamp)" "$1" | tee -a "$ALERT_LOG"; }

cpu_usage() {
  awk '/^cpu / { idle=$5+$6; total=0; for (i=2;i<=9 && i<=NF;i++) total+=$i; print idle, total; exit }' /proc/stat
}
get_cpu() {
  local idle1 total1 idle2 total2 delta_total delta_idle
  read -r idle1 total1 < <(cpu_usage)
  sleep 1
  read -r idle2 total2 < <(cpu_usage)
  delta_total=$((total2-total1))
  delta_idle=$((idle2-idle1))
  if ((delta_total <= 0)); then echo 0; else echo $((100*(delta_total-delta_idle)/delta_total)); fi
}
get_mem() { free | awk '/^Mem:/ { if ($2>0) printf "%.0f\n", 100*$3/$2; else print 0 }'; }
get_disk() { df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}'; }
check_metrics() {
  local cpu mem disk
  cpu="$(get_cpu)" || return 1
  mem="$(get_mem)" || return 1
  disk="$(get_disk)" || return 1
  if ! [[ "$cpu" =~ ^[0-9]+$ && "$mem" =~ ^[0-9]+$ && "$disk" =~ ^[0-9]+$ ]]; then
    echo "Failed to collect numeric metrics" >&2; return 1
  fi
  printf '[%s] CPU=%s%% MEM=%s%% DISK=%s%%\n' "$(timestamp)" "$cpu" "$mem" "$disk" | tee -a "$LOG_FILE" || return 1
  ((cpu >= CPU_THRESHOLD)) && record_alert "CPU at ${cpu}% (threshold ${CPU_THRESHOLD}%)"
  ((mem >= MEM_THRESHOLD)) && record_alert "Memory at ${mem}% (threshold ${MEM_THRESHOLD}%)"
  ((disk >= DISK_THRESHOLD)) && record_alert "Disk at ${disk}% (threshold ${DISK_THRESHOLD}%)"
  return 0
}
if [[ "${1:-}" == "--once" ]]; then
  check_metrics
else
  while true; do check_metrics || exit 1; sleep "$INTERVAL_SECONDS"; done
fi
