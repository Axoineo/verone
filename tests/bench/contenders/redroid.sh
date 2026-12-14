# Contender: plain redroid, started the way its documentation and Phase 0 did.
# shellcheck shell=bash
C_NAME=redroid
C_CAN_RESET=yes C_CAN_KILL=yes C_CAN_POWER=yes
case "$ANDROID" in
  14) C_IMAGE=redroid/redroid@sha256:a3e654caad74faed03cd5ead057a989e06f507778cda678e5d3b9772e0092f1c C_TAG=14.0.0-latest ;;
  12) C_IMAGE=redroid/redroid@sha256:52332b2d74f337982d5ac281a8020ec297fb1ea05cbdcdaaa9c19a2065ae1adc C_TAG=12.0.0-latest ;;
  *) die "no redroid image chosen for Android $ANDROID" ;;
esac
C_CONTAINER="bench-redroid$ANDROID"
C_DATA="$BENCH_DIR/redroid$ANDROID-data"

c_version() { echo "redroid $C_TAG"; }
c_prepare() {
  docker image inspect "$C_IMAGE" >/dev/null 2>&1 \
    || die "the image is not downloaded; run: docker pull $C_IMAGE"
  mkdir -p "$C_DATA"
}
c_address() { docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$C_CONTAINER"; }
c_adb() {
  local serial; serial="$(c_address):5555"
  adb connect "$serial" >/dev/null 2>&1
  adb -s "$serial" "$@"
}
c_start() {
  if docker inspect "$C_CONTAINER" >/dev/null 2>&1; then
    docker start "$C_CONTAINER" >/dev/null
  else
    docker run -d --privileged --name "$C_CONTAINER" -v "$C_DATA:/data" "$C_IMAGE" \
      androidboot.redroid_gpu_mode=guest androidboot.redroid_width=720 \
      androidboot.redroid_height=1280 androidboot.redroid_dpi=320 >/dev/null
  fi
  wait_boot
}
# What a user of plain redroid has: the runtime's stop, which kills Android after
# its grace period (A-03 addendum).
c_stop() { adb disconnect "$(c_address):5555" >/dev/null 2>&1; docker stop -t 10 "$C_CONTAINER" >/dev/null; }
c_kill() { docker kill "$C_CONTAINER" >/dev/null; }
c_running() { [ "$(docker inspect -f '{{.State.Running}}' "$C_CONTAINER" 2>/dev/null)" = true ]; }
c_reset() { docker rm -f "$C_CONTAINER" >/dev/null 2>&1; remove_root_folder "$C_DATA"; mkdir -p "$C_DATA"; }
c_mem_mib() { docker_mem_mib "$C_CONTAINER"; }
c_cpu_pct() { docker_cpu_pct "$C_CONTAINER" "$1"; }
c_disk_mib() { docker_disk_mib "$C_CONTAINER"; }
c_setup_steps() { echo "install Docker; load binder; docker run --privileged ... redroid/redroid:$C_TAG; adb connect ADDRESS:5555"; }
c_cleanup() { docker rm -f "$C_CONTAINER" >/dev/null 2>&1; remove_root_folder "$C_DATA"; }
