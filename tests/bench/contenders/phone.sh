# Contender: a real phone over USB, the reference. Never reset, restarted or locked.
# shellcheck shell=bash
C_NAME=phone
C_CAN_RESET=no C_CAN_KILL=no C_CAN_POWER=no
C_ASK_CONSENT=yes
C_SERIAL="${PHONE_SERIAL:-}"

c_version() { echo "$(c_adb shell getprop ro.product.manufacturer | tr -d '\r') $(c_adb shell getprop ro.product.model | tr -d '\r')"; }
c_prepare() {
  if [ -z "$C_SERIAL" ]; then
    C_SERIAL=$(adb devices -l | awk '/ usb:/ && $2 == "device" {print $1}')
    [ "$(printf '%s\n' "$C_SERIAL" | grep -c .)" = 1 ] \
      || die "connect exactly one phone over USB, or set PHONE_SERIAL"
  fi
  [ "$(adb -s "$C_SERIAL" get-state 2>/dev/null)" = device ] || die "the phone $C_SERIAL is not ready for adb"
  local release; release=$(c_adb shell getprop ro.build.version.release | tr -d '\r')
  [ "${release%%.*}" = "$ANDROID" ] || log "note: the phone runs Android $release, the set is Android $ANDROID"
}
c_adb() { adb -s "$C_SERIAL" "$@"; }
c_start() { wait_boot 10; }
c_stop() { return 1; }
c_kill() { return 1; }
c_running() { [ "$(adb -s "$C_SERIAL" get-state 2>/dev/null)" = device ]; }
c_reset() { return 1; }
c_mem_mib() { :; }
c_cpu_pct() { :; }
c_disk_mib() { :; }
c_setup_steps() { echo "a phone: switch it on"; }
c_cleanup() { :; }
