# Shared helpers for the phone fidelity benchmark. Sourced by bench.sh.
# shellcheck shell=bash

# Where results of the current run are collected, one JSON object per line.
RESULTS="${RESULTS:-}"
# ask: prompt for manual checks; skip: record them as not run.
MANUAL="${MANUAL:-skip}"

log() { printf '%s\n' "$*" >&2; }
die() { printf 'bench: %s\n' "$*" >&2; exit 1; }

# record ID RESULT REASON [VALUE UNIT] [assumed]
# RESULT is pass, partial, fail, not-applicable, not-run or measured.
record() {
  local id="$1" result="$2" reason="$3" value="${4:-}" unit="${5:-}" assumed="${6:-}"
  jq -cn --arg id "$id" --arg result "$result" --arg reason "$reason" \
    --arg value "$value" --arg unit "$unit" --arg assumed "$assumed" '
    {id: $id, result: $result, reason: $reason}
    + (if $value == "" then {} else {value: ($value | tonumber? // $value), unit: $unit} end)
    + (if $assumed == "assumed" then {assumed: true} else {} end)' >> "$RESULTS"
  printf '  %-6s %-15s %s%s\n' "$id" "$result" "$reason" "${value:+ [$value $unit]}" >&2
}

# A shell command line on the phone; output without carriage returns.
on_phone() { c_adb shell "$*" 2>/dev/null | tr -d '\r'; }
prop() { on_phone getprop "$1"; }

now() { date +%s.%N; }
# Seconds since a time from now(), one decimal.
since() { printf '%.1f' "$(echo "$(now) - $1" | bc -l)"; }

# Waits until Android reports a finished boot. Fails after $1 seconds (default 180).
wait_boot() {
  local limit="${1:-180}" start; start=$(now)
  until [ "$(prop sys.boot_completed)" = 1 ]; do
    [ "$(echo "$(now) - $start > $limit" | bc)" = 1 ] && return 1
    sleep 1
  done
}

# Waits until shared storage accepts files; on Android 12 that is a few seconds
# after boot (assumption A-22).
wait_storage() {
  local tries=60
  until [ "$(on_phone 'echo x > /sdcard/.bench-probe && rm /sdcard/.bench-probe && echo ok')" = ok ]; do
    tries=$((tries - 1)); [ "$tries" -gt 0 ] || return 1
    sleep 1
  done
}

# Median of numbers given as arguments.
median() { printf '%s\n' "$@" | sort -g | awk '{a[NR]=$1} END {print (NR%2) ? a[(NR+1)/2] : (a[NR/2]+a[NR/2+1])/2}'; }

# manual ID QUESTION: asks the person running the benchmark, or records not-run.
manual() {
  local id="$1" question="$2" answer reason
  if [ "$MANUAL" != ask ] || [ ! -t 0 ]; then
    record "$id" not-run "manual check; run with --manual ask to answer it"
    return
  fi
  printf '\n[%s] %s\n  Answer p (pass), a (partial), f (fail), n (not applicable), s (skip): ' "$id" "$question" >&2
  read -r answer
  case "$answer" in
    p|a|f|n) printf '  Reason (one line): ' >&2; read -r reason ;;
  esac
  case "$answer" in
    p) record "$id" pass "manual: $reason" ;;
    a) record "$id" partial "manual: $reason" ;;
    f) record "$id" fail "manual: $reason" ;;
    n) record "$id" not-applicable "manual: $reason" ;;
    *) record "$id" not-run "manual check skipped" ;;
  esac
}

# consent WHAT: true if this contender may be changed in that way. Contenders that
# are someone's own phone set C_ASK_CONSENT=yes; the answer is asked once per run.
CONSENTED=""
consent() {
  [ "${C_ASK_CONSENT:-no}" = yes ] || return 0
  case " $CONSENTED " in *" yes "*) return 0 ;; *" no "*) return 1 ;; esac
  if [ ! -t 0 ]; then CONSENTED=no; return 1; fi
  printf '\nThis is a personal phone. Some checks change it briefly: post a test\n' >&2
  printf 'notification, rotate the screen, copy a 200 MiB file and delete it, open\n' >&2
  printf 'Settings. Nothing is reset, locked or restarted. Allow these? (yes/no): ' >&2
  local answer; read -r answer
  if [ "$answer" = yes ]; then CONSENTED=yes; else CONSENTED=no; return 1; fi
}

# ---- measurements of a container, for adapters built on Docker ----

# Memory a container uses now, in MiB.
docker_mem_mib() {
  docker stats --no-stream --format '{{.MemUsage}}' "$1" | awk '{
    v = $1; u = v; gsub(/[0-9.]/, "", u); gsub(/[A-Za-z]/, "", v)
    if (u == "GiB") v *= 1024; else if (u == "KiB" || u == "kB") v /= 1024; else if (u == "B") v /= 1048576
    printf "%.0f", v }'
}

# Average processor use of a container over $2 seconds, in % of one core.
docker_cpu_pct() {
  local name="$1" seconds="$2" i samples=()
  for ((i = 0; i < seconds; i += 5)); do
    samples+=("$(docker stats --no-stream --format '{{.CPUPerc}}' "$name" | tr -d '%')")
    sleep 3
  done
  printf '%s\n' "${samples[@]}" | awk '{s += $1} END {printf "%.1f", s / NR}'
}

# Disk used by a container's image plus its /data, in MiB.
docker_disk_mib() {
  local name="$1" image data
  image=$(docker image inspect -f '{{.Size}}' "$(docker inspect -f '{{.Image}}' "$name")")
  data=$(docker exec "$name" du -sk /data 2>/dev/null | awk '{print $1}')
  echo $(( image / 1048576 + ${data:-0} / 1024 ))
}

# Removes a folder whose files belong to root, using Verone's helper image.
HELPER_IMAGE="alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf"
remove_root_folder() {
  local dir="$1"
  [ -e "$dir" ] || return 0
  docker run --rm -v "$(dirname "$dir"):/parent" "$HELPER_IMAGE" rm -rf "/parent/$(basename "$dir")"
}
