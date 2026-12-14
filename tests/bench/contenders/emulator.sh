# Contender: Google's Android Emulator, headless, from the SDK in ~/Android/Sdk.
# shellcheck shell=bash
C_NAME=emulator
C_CAN_RESET=yes C_CAN_KILL=yes C_CAN_POWER=yes
SDK="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
export ANDROID_SDK_ROOT="$SDK" ANDROID_HOME="$SDK"
case "$ANDROID" in
  14) C_API=34 ;;
  12) C_API=31 ;;
  *) die "no emulator image chosen for Android $ANDROID" ;;
esac
C_AVD="bench$C_API"
C_AVD_DIR="$HOME/.android/avd"
C_SYSDIR="system-images/android-$C_API/default/x86_64"
C_PORT=5560
C_SERIAL="emulator-$C_PORT"
C_WIPE=""

c_version() { echo "emulator $("$SDK/emulator/emulator" -version 2>/dev/null | grep -o 'version [0-9.]*' | head -1 | cut -d' ' -f2), image $C_SYSDIR"; }
c_prepare() {
  [ -x "$SDK/emulator/emulator" ] || die "no emulator in $SDK (assumption A-17)"
  [ -d "$SDK/$C_SYSDIR" ] || die "no Android $ANDROID image in $SDK/$C_SYSDIR (assumption A-23)"
  [ -e /dev/kvm ] || die "/dev/kvm is missing"
  [ -f "$C_AVD_DIR/$C_AVD.ini" ] && return 0
  # Written by hand, because avdmanager needs Java (A-17).
  mkdir -p "$C_AVD_DIR/$C_AVD.avd"
  printf 'avd.ini.encoding=UTF-8\npath=%s\npath.rel=avd/%s.avd\ntarget=android-%s\n' \
    "$C_AVD_DIR/$C_AVD.avd" "$C_AVD" "$C_API" > "$C_AVD_DIR/$C_AVD.ini"
  cat > "$C_AVD_DIR/$C_AVD.avd/config.ini" <<CONFIG
AvdId=$C_AVD
avd.ini.displayname=$C_AVD
abi.type=x86_64
hw.cpu.arch=x86_64
hw.cpu.ncore=2
image.sysdir.1=$C_SYSDIR/
tag.id=default
tag.display=Default Android System Image
PlayStore.enabled=false
hw.ramSize=2048
disk.dataPartition.size=6G
hw.lcd.width=720
hw.lcd.height=1280
hw.lcd.density=320
hw.keyboard=yes
hw.gpu.enabled=yes
hw.gpu.mode=auto
hw.camera.back=emulated
hw.camera.front=emulated
CONFIG
}
c_pid() { pgrep -f -- "-avd $C_AVD( |$)" | head -1; }
c_adb() { adb -s "$C_SERIAL" "$@"; }
c_start() {
  # shellcheck disable=SC2086 # C_WIPE is empty or one option
  nohup "$SDK/emulator/emulator" -avd "$C_AVD" -no-window -no-snapshot -no-boot-anim \
    -port "$C_PORT" $C_WIPE > "$BENCH_DIR/emulator-$C_API.log" 2>&1 &
  C_WIPE=""
  adb -s "$C_SERIAL" wait-for-device >/dev/null 2>&1
  wait_boot
}
c_stop() {
  adb -s "$C_SERIAL" emu kill >/dev/null 2>&1
  local tries=60; while [ -n "$(c_pid)" ] && [ "$tries" -gt 0 ]; do sleep 1; tries=$((tries - 1)); done
}
c_kill() { local pid; pid=$(c_pid); [ -n "$pid" ] && kill -9 "$pid"; sleep 2; }
c_running() { [ -n "$(c_pid)" ]; }
c_reset() { c_running && c_stop; C_WIPE="-wipe-data"; }
c_mem_mib() { ps -o rss= -p "$(c_pid)" | awk '{printf "%.0f", $1 / 1024}'; }
c_cpu_pct() {
  local pid ticks a b; pid=$(c_pid); ticks=$(getconf CLK_TCK)
  a=$(awk '{print $14 + $15}' "/proc/$pid/stat"); sleep "$1"
  b=$(awk '{print $14 + $15}' "/proc/$pid/stat")
  echo "scale=1; ($b - $a) * 100 / ($ticks * $1)" | bc
}
c_disk_mib() { du -smL "$C_AVD_DIR/$C_AVD.avd" "$SDK/$C_SYSDIR" | awk '{s += $1} END {print s}'; }
c_setup_steps() { echo "install the Android SDK command-line tools and Java; sdkmanager emulator and system image; avdmanager create avd; emulator -avd NAME"; }
c_cleanup() { c_running && c_stop; return 0; }
