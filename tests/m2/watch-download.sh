#!/usr/bin/env bash
# Shows the M2 source download live: repo's progress, download speed and disk use.
# Runs on the build machine; refreshes every 5 seconds; Ctrl+C stops watching only.
LOG="${1:-$HOME/m2-02.log}"
IF="${IF:-ens4}"
rx() { awk -v i="$IF:" '$1 == i {print $2}' /proc/net/dev; }
prev=$(rx); start=$(date +%s); first=$prev
while true; do
  sleep 5
  now=$(rx); t=$(( $(date +%s) - start ))
  speed=$(( (now - prev) / 5 / 1048576 ))
  avg=$(( t > 0 ? (now - first) / t / 1048576 : 0 ))
  progress=$(tail -c 3000 "$LOG" | tr '\r' '\n' | grep -E "Fetching|Checking out|Syncing|^\[" | tail -1 | cut -c1-90)
  used=$(df -h / | awk 'NR==2 {print $3 " used, " $4 " free"}')
  clear
  echo "Verone build machine: source download (Ctrl+C stops watching, not the download)"
  echo
  echo "  speed now:      ${speed} MB/s"
  echo "  average:        ${avg} MB/s over ${t} s"
  echo "  disk:           ${used}"
  echo "  progress:       ${progress:-starting}"
  echo
  grep -E "SYNC-DONE|SYNC-FAILED|patches:" "$LOG" | tail -2
  prev=$now
done
