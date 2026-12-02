#!/usr/bin/env bash
# M3-03 diagnosis, on the build machine only (redroid's own image has none of Verone
# Phone's host protections): does Google's translator run an ARM-only app on redroid's
# own Android 15? Compared with Verone Phone 16, where the same translator crashes.
#
#   bash arm-compare-redroid15.sh ARM_TGZ APP_APK
set -uo pipefail
TGZ="${1:?}"; APK="${2:?}"
BASE="redroid/redroid@sha256:81889852444606824d33eb0232fa5813bce3f0993afe871785120af0d7c991ad"
W="$HOME/arm-compare"; NAME=arm-compare; IMG="$HOME/arm-compare-data.img"
mkdir -p "$W/ctx/vendor"
tar -C "$W/ctx" -xzf "$TGZ"
id=$(sudo docker create "$BASE"); sudo docker cp "$id:/vendor/build.prop" "$W/ctx/vendor/build.prop"; sudo docker rm "$id" >/dev/null; sudo chown "$(id -u):$(id -g)" "$W/ctx/vendor/build.prop"; chmod 644 "$W/ctx/vendor/build.prop"
printf '\nro.dalvik.vm.native.bridge=libndk_translation.so\nro.dalvik.vm.isa.arm64=x86_64\nro.enable.native.bridge.exec=1\n' >> "$W/ctx/vendor/build.prop"
printf 'FROM %s\nCOPY system /system\nCOPY vendor/build.prop /vendor/build.prop\n' "$BASE" > "$W/ctx/Dockerfile"
sudo docker build -q -t arm-compare:15 "$W/ctx" >/dev/null && echo "image built"

sudo docker rm -f "$NAME" >/dev/null 2>&1; sudo docker volume rm "$NAME-data" >/dev/null 2>&1
truncate -s 8G "$IMG" && mkfs.ext4 -q -F "$IMG" && LOOP=$(sudo losetup -f --show "$IMG")
sudo docker volume create --driver local --opt type=ext4 --opt device="$LOOP" "$NAME-data" >/dev/null
sudo modprobe binder_linux devices=binder,hwbinder,vndbinder 2>/dev/null
sudo docker run -d --privileged --name "$NAME" -v "$NAME-data:/data" arm-compare:15 \
  androidboot.redroid_width=1080 androidboot.redroid_height=2400 androidboot.redroid_dpi=420 \
  androidboot.redroid_gpu_mode=guest >/dev/null
SECONDS=0
until [ "$(sudo docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge 240 ]; do sleep 3; done
echo "boot_completed=$(sudo docker exec "$NAME" getprop sys.boot_completed) after ${SECONDS}s; native bridge=$(sudo docker exec "$NAME" getprop ro.dalvik.vm.native.bridge)"
ip=$(sudo docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$NAME")
sleep 10; adb connect "$ip:5555" >/dev/null; A="adb -s $ip:5555"
$A install "$APK" 2>&1 | tail -1
$A logcat -c; $A logcat -c -b crash
$A shell monkey -p in.dikho.crm -c android.intent.category.LAUNCHER 1 2>&1 | tail -1
sleep 25
echo "app pid: $($A shell pidof in.dikho.crm)"
echo "top: $($A shell dumpsys activity activities | grep -m1 topResumedActivity | grep -oE 'u0 [^ ]+')"
echo "== crashes"; $A logcat -d -b crash | grep -E "signal|#00|Process:|Exception" | sed -E 's/^.{33}//' | head -6
echo "== translator"; $A logcat -d | grep -iE "berberis|flutter" | sed -E 's/^.{19}//' | head -6
$A exec-out screencap -p > "$HOME/arm-compare.png"
