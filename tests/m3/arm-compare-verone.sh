#!/usr/bin/env bash
# M3-03 diagnosis on the build machine: Verone Phone (a built image TAR) plus a
# translator package, booted with a chosen entrypoint, then an ARM-only app started.
#
#   bash arm-compare-verone.sh IMAGE_TAR ARM_TGZ APP_APK 'ENTRYPOINT_JSON' LABEL
set -uo pipefail
TAR="${1:?}"; TGZ="${2:?}"; APK="${3:?}"; ENTRY="${4:?}"; LABEL="${5:?}"
W="$HOME/arm-compare-$LABEL"; NAME="arm-$LABEL"; IMG="$HOME/arm-$LABEL-data.img"
mkdir -p "$W/ctx/vendor"
sudo docker rmi "verone-test:$LABEL" "verone-base:$LABEL" >/dev/null 2>&1
lz4 -dc "$TAR" | sudo docker import -c "ENTRYPOINT $ENTRY" - "verone-base:$LABEL" >/dev/null
tar -C "$W/ctx" -xzf "$TGZ"
id=$(sudo docker create "verone-base:$LABEL"); sudo docker cp "$id:/vendor/build.prop" "$W/ctx/vendor/build.prop"
sudo docker rm "$id" >/dev/null; sudo chown "$(id -u):$(id -g)" "$W/ctx/vendor/build.prop"; chmod 644 "$W/ctx/vendor/build.prop"
printf '\nro.dalvik.vm.native.bridge=libndk_translation.so\nro.dalvik.vm.isa.arm64=x86_64\nro.enable.native.bridge.exec=1\n' >> "$W/ctx/vendor/build.prop"
printf 'FROM verone-base:%s\nCOPY system /system\nCOPY vendor/build.prop /vendor/build.prop\n' "$LABEL" > "$W/ctx/Dockerfile"
sudo docker build -q -t "verone-test:$LABEL" "$W/ctx" >/dev/null

sudo docker rm -f "$NAME" >/dev/null 2>&1; sudo docker volume rm "$NAME-data" >/dev/null 2>&1
truncate -s 8G "$IMG" && mkfs.ext4 -q -F "$IMG" && LOOP=$(sudo losetup -f --show "$IMG")
sudo docker volume create --driver local --opt type=ext4 --opt device="$LOOP" "$NAME-data" >/dev/null
sudo modprobe binder_linux devices=binder,hwbinder,vndbinder 2>/dev/null
sudo docker run -d --privileged --name "$NAME" -v "$NAME-data:/data" "verone-test:$LABEL" \
  androidboot.redroid_width=1080 androidboot.redroid_height=2400 androidboot.redroid_dpi=420 \
  androidboot.redroid_gpu_mode=guest >/dev/null
SECONDS=0
until [ "$(sudo docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge 240 ]; do sleep 3; done
echo "[$LABEL] boot_completed=$(sudo docker exec "$NAME" getprop sys.boot_completed) after ${SECONDS}s, qemu=$(sudo docker exec "$NAME" getprop ro.kernel.qemu)/$(sudo docker exec "$NAME" getprop ro.boot.qemu)"
# Release builds: authorise this machine's adb key and finish setup so apps can start.
sudo docker exec -i "$NAME" sh -c 'cat >> /data/misc/adb/adb_keys; chmod 640 /data/misc/adb/adb_keys; chown system:shell /data/misc/adb/adb_keys; settings put global device_provisioned 1; settings put secure user_setup_complete 1' < "$HOME/.android/adbkey.pub"
ip=$(sudo docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$NAME")
sleep 10; adb connect "$ip:5555" >/dev/null; A="adb -s $ip:5555"
$A install "$APK" 2>&1 | tail -1
$A logcat -c; $A logcat -c -b crash
$A shell am start -W -n in.dikho.crm/.MainActivity 2>&1 | grep -E "Status"
sleep 25
echo "[$LABEL] app pid: $($A shell pidof in.dikho.crm)  top: $($A shell dumpsys activity activities | grep -m1 topResumedActivity | grep -oE 'u0 [^ ]+')"
$A logcat -d -b crash | grep -E "signal|#00" | sed -E 's/^.{33}//' | head -3
[ "${KEEP:-0}" = 1 ] || { sudo docker rm -f "$NAME" >/dev/null; sudo docker volume rm "$NAME-data" >/dev/null; sudo losetup -d "$LOOP"; }
