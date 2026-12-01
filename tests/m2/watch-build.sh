#!/usr/bin/env bash
# Shows the Verone Phone build live on the build machine. Ctrl+C stops watching only.
LOG="${1:-$HOME/m2-03.log}"
while true; do
  line=$(tail -c 4000 "$LOG" | tr '\r' '\n' | grep -E '^\[ *[0-9]+% [0-9]+/[0-9]+' | tail -1 | cut -c1-110)
  clear
  echo "Verone Phone build (Ctrl+C stops watching, not the build)"
  echo
  echo "  progress:  ${line:-preparing}"
  echo "  steps:     $(grep -E '^\[[0-9]{2}:' "$LOG" | tail -1)"
  echo "  load:      $(cut -d' ' -f1-3 /proc/loadavg) (8 cores)"
  echo "  disk:      $(df -h / | awk 'NR==2 {print $3 " used, " $4 " free"}')"
  echo
  grep -E 'BUILD-DONE|BUILD-FAILED|^FAILED:' "$LOG" | tail -3
  sleep 5
done
