#!/usr/bin/env bash
# Reproduces, with redroid's own image, what Verone Phone's first boots did to the
# owner's laptop on 2026-11-30 (A-26): Android's shutdown in a privileged container
# reaches the host. Run ONLY on a throwaway machine (the build machine), never on a
# computer someone uses: it is expected to send SIGTERM to every process on it.
#
#   setsid nohup bash redroid-repro.sh > ~/redroid-repro.txt 2>&1 &
#
# Steps: record host settings; start redroid's official Android 16 image the way its
# README does (privileged, /data from the host) but with /data on its own small
# filesystem; wait for boot; run `reboot` inside the phone; record what reached the host.
trap '' TERM HUP   # survive sysrq "terminate all tasks" long enough to write the result
set -u
IMAGE="redroid/redroid@sha256:d89f520484bd16aac244e9832a150f72a8b9296f0b4439f3667c8181d1f3b77f"
IMG="$HOME/redroid-repro-data.img"
NAME=redroid-repro

echo "== $(date -u '+%F %T') redroid reproduction, kernel $(uname -r)"
echo "image: $IMAGE"
bash "$HOME/host-check.sh" > /tmp/host-before.txt
sudo docker rm -f "$NAME" >/dev/null 2>&1
sudo docker volume rm "$NAME-data" >/dev/null 2>&1
rm -f "$IMG" && truncate -s 4G "$IMG" && mkfs.ext4 -q -F "$IMG"
LOOP=$(sudo losetup -f --show "$IMG")
if [ "${MODE:-folder}" = folder ]; then
  # Like redroid's README (-v ~/data:/data): /data is a folder on a host filesystem. Here
  # that filesystem is a small test disk mounted on the host, so only it can be shut down.
  MNT=/mnt/redroid-repro; sudo mkdir -p "$MNT"; sudo mount "$LOOP" "$MNT"; sudo mkdir -p "$MNT/data"
  DATA="$MNT/data"
  echo "/data is the folder $DATA on the test disk $LOOP (mounted on the host)"
else
  sudo docker volume create --driver local --opt type=ext4 --opt device="$LOOP" "$NAME-data" >/dev/null
  DATA="$NAME-data"
  echo "/data is $LOOP (its own filesystem, as a volume)"
fi

since=$(date '+%F %T')
sudo docker run -d --privileged --name "$NAME" -v "$DATA:/data" "$IMAGE" \
  androidboot.redroid_gpu_mode=guest >/dev/null
SECONDS=0
until [ "$(sudo docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge 180 ]; do sleep 2; done
echo "boot_completed=$(sudo docker exec "$NAME" getprop sys.boot_completed 2>/dev/null) after ${SECONDS}s"
echo "android $(sudo docker exec "$NAME" getprop ro.build.version.release) $(sudo docker exec "$NAME" getprop ro.build.fingerprint)"

echo "== $(date -u '+%T') running 'reboot' inside the phone"
sudo docker exec "$NAME" reboot >/dev/null 2>&1
sleep 40

echo "== kernel log since the phone started (host side)"
# dmesg reads the kernel's own buffer, which survives even if journald was terminated.
sudo dmesg -T | grep -iE "sysrq|shut down requested|EXT4-fs \($(basename "$LOOP")\)" | tail -20
echo "== host services that received SIGTERM"
sudo journalctl --since "$since" --no-pager -o short-precise | grep -iE "Received SIGTERM|caught SIGTERM|Terminating|signal 15" | head -20
echo "== host kernel settings, before -> after"
bash "$HOME/host-check.sh" | diff /tmp/host-before.txt - || true
echo "== container: $(sudo docker ps -a --filter name=$NAME --format '{{.Status}}')"
echo "== done $(date -u '+%T')"
