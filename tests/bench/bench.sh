#!/usr/bin/env bash
# Phone fidelity benchmark (docs/benchmark.md, decision D-016).
#
#   tests/bench/bench.sh adapter-test CONTENDER ANDROID   # BM-02: boot and stop 3 times
#   tests/bench/bench.sh run CONTENDER ANDROID [--manual ask] [--keep]
#
# CONTENDER is verone, redroid, emulator or phone. ANDROID is 12 or 14.
# Results go to tests/bench/results/<date>-<contender>-android<version>.json.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HERE="$ROOT/tests/bench"
BENCH_DIR="${BENCH_DIR:-$ROOT/target/bench}"
BENCH_VERSION="1.0"

# shellcheck source=tests/bench/lib.sh
. "$HERE/lib.sh"

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

[ $# -ge 3 ] || usage
COMMAND="$1" CONTENDER="$2" ANDROID="$3"; shift 3
KEEP=no
while [ $# -gt 0 ]; do
  case "$1" in
    --manual) MANUAL="$2"; shift 2 ;;
    --keep) KEEP=yes; shift ;;
    *) usage ;;
  esac
done
case "$ANDROID" in 12|14) ;; *) usage ;; esac
[ -f "$HERE/contenders/$CONTENDER.sh" ] || die "unknown contender '$CONTENDER'"
mkdir -p "$BENCH_DIR"

# shellcheck source=/dev/null
. "$HERE/contenders/$CONTENDER.sh"

adapter_test() {
  c_prepare
  if [ "$C_CAN_POWER" != yes ]; then
    c_start || die "the phone is not ready"
    log "$C_NAME: reachable and booted; it cannot be started or stopped by the benchmark"
    return
  fi
  local round started
  for round in 1 2 3; do
    started=$(now)
    c_start || die "round $round: no finished boot"
    log "round $round: booted in $(since "$started") s"
    c_stop
    sleep 2
    ! c_running || die "round $round: still running after stop"
    log "round $round: stopped"
  done
  [ "$KEEP" = yes ] || c_cleanup
  log "$C_NAME Android $ANDROID: 3 of 3 boots and stops worked"
}

case "$COMMAND" in
  adapter-test) adapter_test ;;
  run)
    # shellcheck source=tests/bench/checks.sh
    . "$HERE/checks.sh"
    run_all
    ;;
  *) usage ;;
esac
