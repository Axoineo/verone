# Contender: Verone, driven only through its own command line.
# shellcheck shell=bash
C_NAME=verone
C_CAN_RESET=yes C_CAN_KILL=yes C_CAN_POWER=yes
VERONE="${VERONE:-$ROOT/target/release/verone}"
# A data home of its own, so the benchmark never touches the user's phones.
export VERONE_HOME="$BENCH_DIR/verone-home"
C_ID="bench$ANDROID"
C_CONTAINER="verone-$C_ID"

v() { "$VERONE" "$@"; }
c_version() { v --version 2>/dev/null | grep -o 'verone [0-9][0-9.]*' | head -1; }
c_prepare() {
  [ -x "$VERONE" ] || die "no verone at $VERONE (run: cargo build --release)"
  v info "$C_ID" >/dev/null 2>&1 || v create "$C_ID" --android "$ANDROID" >/dev/null
}
c_start() { v start "$C_ID" >/dev/null && wait_boot; }
c_stop() { v stop "$C_ID" >/dev/null; }
c_kill() { docker kill "$C_CONTAINER" >/dev/null; }
c_running() { [ "$(docker inspect -f '{{.State.Running}}' "$C_CONTAINER" 2>/dev/null)" = true ]; }
c_reset() { v stop "$C_ID" >/dev/null 2>&1; v reset "$C_ID" --yes >/dev/null; }
c_adb() { v adb "$C_ID" -- "$@"; }
c_mem_mib() { docker_mem_mib "$C_CONTAINER"; }
c_cpu_pct() { docker_cpu_pct "$C_CONTAINER" "$1"; }
c_disk_mib() { docker_disk_mib "$C_CONTAINER"; }
c_setup_steps() { echo "install verone and Docker; verone create NAME --android $ANDROID; verone start NAME"; }
c_cleanup() { v delete "$C_ID" --yes >/dev/null 2>&1 || true; }
