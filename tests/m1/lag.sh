#!/usr/bin/env bash
# M1-05 and M1-06: measure smoothness between a test phone and its window.
#
#   tests/m1/lag.sh NAME LABEL [SCRCPY_OPTION...]
#
# NAME is a phone started with tests/m1/phone.sh. LABEL names the run in the results.
# Environment variables for scrcpy (for example LIBVA_DRIVER_NAME) pass through.
# For 30 seconds the phone scrolls Settings by itself while this records:
#   - the phone's own drawing: frames and slow ("janky") frames, from dumpsys gfxinfo;
#   - the window: frames per second (scrcpy --print-fps) and software or hardware decoding;
#     sound is left out (--no-audio): it is a separate question (A-10);
#   - processor use of the phone container and of scrcpy, in % of one core.
# One line per run is added to tests/m1/results/lag.tsv.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
M1_DIR="${M1_DIR:-$HOME/.local/share/verone-m1}"
SECONDS_TO_RUN="${SECONDS_TO_RUN:-30}"
[ $# -ge 2 ] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
name="$1" label="$2"; shift 2
c="${CONTAINER:-m1-$name}"   # CONTAINER measures another phone, for example verone-<id>
serial="$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$c"):5555"
mkdir -p "$HERE/results" "$M1_DIR/logs"
log="$M1_DIR/logs/lag-$name-$(date +%H%M%S).log"
on_phone() { docker exec "$c" sh -c "$1"; }
# Phones started by Verone are not kept connected to adb; scrcpy needs the connection.
adb connect "$serial" >/dev/null 2>&1 || true

# Processor time used so far, in microseconds: the container's cgroup, and a process.
container_usec() {
  local id; id=$(docker inspect -f '{{.Id}}' "$c")
  awk '/^usage_usec/ {print $2}' "/sys/fs/cgroup/system.slice/docker-$id.scope/cpu.stat"
}
process_usec() { awk -v t="$(getconf CLK_TCK)" '{printf "%d", ($14 + $15) * 1000000 / t}' "/proc/$1/stat"; }

size=$(on_phone 'wm size' | grep -oE '[0-9]+x[0-9]+' | tail -1)
w=${size%x*}; h=${size#*x}
x=$((w / 2)); top=$((h * 3 / 10)); bottom=$((h * 8 / 10))

on_phone 'am start -W -n com.android.settings/.Settings >/dev/null; sleep 2; dumpsys gfxinfo com.android.settings reset >/dev/null'

# --no-control: only this script touches the phone. Scripted swipes plus the window's own
# mouse input crashed Android 15's input dispatcher ("addPointers - overlap").
scrcpy -s "$serial" --no-audio --no-control --print-fps --window-title="M1 lag test: $label" "$@" > "$log" 2>&1 &
scrcpy_pid=$!
sleep 6
kill -0 "$scrcpy_pid" 2>/dev/null || { cat "$log"; echo "lag.sh: scrcpy stopped" >&2; exit 1; }

c0=$(container_usec); s0=$(process_usec "$scrcpy_pid"); t0=$(date +%s%N)
end=$(( $(date +%s) + SECONDS_TO_RUN ))
direction=0
while [ "$(date +%s)" -lt "$end" ]; do
  # A single failed swipe (seen once: "Broken pipe") must not end the measurement.
  if [ "$direction" = 0 ]; then on_phone "input swipe $x $bottom $x $top 300" || true; direction=1
  else on_phone "input swipe $x $top $x $bottom 300" || true; direction=0; fi
  sleep 0.3
done
c1=$(container_usec); s1=$(process_usec "$scrcpy_pid"); t1=$(date +%s%N)
kill "$scrcpy_pid" 2>/dev/null || true; wait "$scrcpy_pid" 2>/dev/null || true

elapsed_us=$(( (t1 - t0) / 1000 ))
phone_cpu=$(( (c1 - c0) * 100 / elapsed_us ))
window_cpu=$(( (s1 - s0) * 100 / elapsed_us ))
gfx=$(on_phone 'dumpsys gfxinfo com.android.settings')
frames=$(printf '%s\n' "$gfx" | awk -F': ' '/^Total frames rendered/ {print $2; exit}')
janky=$(printf '%s\n' "$gfx" | awk -F': ' '/^Janky frames:/ {print $2; exit}' | awk '{print $1}')
p50=$(printf '%s\n' "$gfx" | awk -F': ' '/^50th percentile/ {print $2; exit}')
p90=$(printf '%s\n' "$gfx" | awk -F': ' '/^90th percentile/ {print $2; exit}')
fps=$(grep -oE '[0-9]+ fps' "$log" | awk '{s += $1; n++} END {if (n) printf "%.0f", s / n; else print "?"}')
decoding=$(grep -oE 'Video decoding: [a-z]+' "$log" | tail -1 | cut -d' ' -f3)

allocator_crashes=$(on_phone 'logcat -d -b crash 2>/dev/null | grep -c "allocator@"' || echo "?")
printf 'graphics allocator crashes since boot\t%s\n' "$allocator_crashes"
printf 'label\t%s\nphone frames in %ss\t%s (slow: %s; median %s, 90th %s)\nwindow fps (average)\t%s\nvideo decoding\t%s\nphone container CPU\t%s%% of one core\nscrcpy CPU\t%s%% of one core\nscrcpy log\t%s\n' \
  "$label" "$SECONDS_TO_RUN" "$frames" "$janky" "$p50" "$p90" "$fps" "${decoding:-?}" "$phone_cpu" "$window_cpu" "$log"
[ -f "$HERE/results/lag.tsv" ] || printf 'date\tlabel\tphone_frames\tslow_frames\tmedian_frame\twindow_fps\tdecoding\tphone_cpu_pct\tscrcpy_cpu_pct\tscrcpy_options\n' > "$HERE/results/lag.tsv"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -Is)" "$label" "$frames" "$janky" "$p50" "$fps" "${decoding:-?}" "$phone_cpu" "$window_cpu" "$*" >> "$HERE/results/lag.tsv"
