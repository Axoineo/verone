#!/usr/bin/env bash
# M3-05 on the owner's laptop: the release build plus Google, started on a fresh data disk.
#
#   tests/m3/release-google-phone.sh TAR GAPPS_ZIP GMS_PARTS_DIR
#
# 1. Imports the release build TAR (no qemu=1).
# 2. Adds MindTheGapps 16 (checked by tests/m3/gapps-layer.sh) with its GSF 16 given a new
#    modification time (Android's package cache keys on path and time).
# 3. Starts it on its own loop-mounted data disk, registers this computer's adb key
#    (release builds accept only known keys), and installs the current Google Play
#    services from GMS_PARTS_DIR (the eleven files the Play Store downloaded on M3-02,
#    signatures checked) before anyone signs in, then restarts the phone.
# Nothing here leaves the laptop (D-008).
set -euo pipefail
TAR="${1:?TAR}"; ZIP="${2:?GAPPS_ZIP}"; PARTS="${3:?GMS_PARTS_DIR}"
NAME=m3-release
D="$HOME/.local/share/verone-m2"
H=alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf
here="$(cd "$(dirname "$0")" && pwd)"

docker rmi verone-phone:16-user >/dev/null 2>&1 || true
lz4 -dc "$TAR" | docker import -c 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - verone-phone:16-user >/dev/null
"$here/gapps-layer.sh" "$ZIP" verone-phone:16-user
W="$HOME/verone-m3/release-gsf16"; rm -rf "$W"; mkdir -p "$W/system/system_ext/priv-app/GoogleServicesFramework"
cp "$HOME/verone-m3/layer-gapps/files/system/system_ext/priv-app/GoogleServicesFramework/GoogleServicesFramework.apk" \
   "$W/system/system_ext/priv-app/GoogleServicesFramework/"
touch "$W/system/system_ext/priv-app/GoogleServicesFramework/GoogleServicesFramework.apk"
printf 'FROM verone-phone:16-m3-gapps\nCOPY system /system\n' > "$W/Dockerfile"
docker build -q -t verone-phone:16-user-gapps "$W" >/dev/null

python3 -I "$here/apk-certs.py" "$PARTS"/*.apk | grep -v '^ok (v3) *5f2391277b1dbd48' && { echo "unexpected signature"; exit 1; } || true

IMG="$D/m3-data-release.img"
# One phone at a time on an 8 GB laptop: stop the M3-02 test phone (its data disk stays).
docker stop -t 10 m3-gapps >/dev/null 2>&1 || true
pkill -x scrcpy || true
docker rm -f "$NAME" >/dev/null 2>&1 || true
docker volume rm "$NAME-data" >/dev/null 2>&1 || true
truncate -s 16G "$IMG" && mkfs.ext4 -q -F -L verone-m3-release "$IMG"
docker run --rm --privileged -v "$D:/img" "$H" sh -c '[ -b /dev/loop3 ] || mknod /dev/loop3 b 7 3; losetup -d /dev/loop3 2>/dev/null; losetup /dev/loop3 /img/m3-data-release.img'
docker volume create --driver local --opt type=ext4 --opt device=/dev/loop3 "$NAME-data" >/dev/null

run() {
  docker run -d --privileged --name "$NAME" -v "$NAME-data:/data" verone-phone:16-user-gapps \
    androidboot.redroid_width=1080 androidboot.redroid_height=2400 androidboot.redroid_dpi=420 \
    androidboot.redroid_gpu_mode=host androidboot.redroid_gpu_node=/dev/dri/renderD128 \
    androidboot.redroid_fps=60 >/dev/null
  SECONDS=0
  until [ "$(docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge 240 ]; do sleep 2; done
  echo "booted in ${SECONDS}s"
}
run
docker exec -i "$NAME" sh -c 'cat >> /data/misc/adb/adb_keys; chmod 640 /data/misc/adb/adb_keys; chown system:shell /data/misc/adb/adb_keys; setprop persist.sys.timezone Asia/Kolkata' < "$HOME/.android/adbkey.pub"
IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$NAME")
sleep 5; adb disconnect >/dev/null 2>&1 || true; adb connect "$IP:5555" >/dev/null
cd "$PARTS"
adb -s "$IP:5555" install-multiple -r base.apk config.en.apk config.xxhdpi.apk AdsDynamite_installtime.apk \
  CronetDynamite_installtime.apk DynamiteLoader_installtime.apk DynamiteModulesA_installtime.apk \
  DynamiteModulesC_installtime.apk GoogleCertificates_installtime.apk MapsDynamite_installtime.apk \
  MeasurementDynamite_installtime.apk
docker restart -t 10 "$NAME" >/dev/null
SECONDS=0; until [ "$(docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge 240 ]; do sleep 2; done
docker exec "$NAME" sh -c 'echo "type=$(getprop ro.build.type) tags=$(getprop ro.build.tags) gms=$(dumpsys package com.google.android.gms | grep -m1 versionName | tr -s " ")"' 2>/dev/null
echo "phone $NAME at $IP:5555"
