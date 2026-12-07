#!/usr/bin/env bash
# M2-09: boots a Verone Phone image with no root on the computer (rootless Podman: the
# phone's root is the calling user outside), and reports how far Android gets.
#
#   tests/m2/rootless-boot.sh IMAGE_TAR NAME [GPU]
#
# GPU: "host" passes /dev/dri/renderD128 (laptop); anything else uses software drawing
# (build machine). Init's log goes to $WORK/kmsg.log: a plain file bound over /dev/kmsg,
# because a container without host rights cannot use the kernel's log.
# Nothing here uses sudo.
set -uo pipefail
TAR="${1:?IMAGE_TAR}"; NAME="${2:?NAME}"; GPU="${3:-guest}"
WORK="${WORK:-$HOME/verone-m209/$NAME}"
IMG="verone-phone:$NAME"
mkdir -p "$WORK"

if ! podman image exists "$IMG"; then
  lz4 -dc "$TAR" | podman import -q -c 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - "$IMG" >/dev/null ||
    { echo "import failed"; exit 1; }
fi
podman rm -f "$NAME" >/dev/null 2>&1
podman volume rm -f "$NAME-data" >/dev/null 2>&1
podman volume create "$NAME-data" >/dev/null
: > "$WORK/kmsg.log"

gpu_args=(androidboot.redroid_gpu_mode=guest)
dev_args=()
if [ "$GPU" = host ]; then
  gpu_args=(androidboot.redroid_gpu_mode=host androidboot.redroid_gpu_node=/dev/dri/renderD128)
  dev_args=(--device /dev/dri/renderD128)
fi

# --privileged here gives every capability inside the phone's own user namespace only;
# outside, the phone's root is this user. pasta names the phone's interface eth0, which
# Android's Ethernet service expects.
podman run -d --name "$NAME" --privileged "${dev_args[@]}" \
  --network pasta:-I,eth0 -v "$NAME-data:/data" -v "$WORK/kmsg.log:/dev/kmsg:rw" "$IMG" \
  androidboot.redroid_width=1080 androidboot.redroid_height=2400 androidboot.redroid_dpi=420 \
  androidboot.redroid_fps=60 "${gpu_args[@]}" >/dev/null || { echo "start failed"; exit 1; }

# Android's own log (logcat) goes to $WORK/logcat.txt from the moment logd runs, because
# crashes before boot completes leave no crash files behind.
: > "$WORK/logcat.txt"
(for _ in $(seq 1 60); do
   podman exec "$NAME" getprop init.svc.logd 2>/dev/null | grep -q running && break; sleep 2
 done
 podman exec "$NAME" logcat -b all -v threadtime > "$WORK/logcat.txt" 2>&1) &

SECONDS=0
until [ "$(podman exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] || [ $SECONDS -ge "${BOOT_WAIT:-240}" ] ||
      [ "$(podman inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" != true ]; do sleep 3; done
state=$(podman inspect -f '{{.State.Running}} exit={{.State.ExitCode}}' "$NAME" 2>/dev/null)
echo "[$NAME] after ${SECONDS}s: running=$state boot_completed=$(podman exec "$NAME" getprop sys.boot_completed 2>/dev/null)"
echo "[$NAME] init log: $(wc -l < "$WORK/kmsg.log") lines in $WORK/kmsg.log"
echo "== first errors"
grep -E "^<[0-3]>" "$WORK/kmsg.log" | sed -E 's/[0-9]{2,}/N/g' | awk '!seen[$0]++' | head -25 | cut -c1-200
echo "== services that stopped"
grep -E "init: (Service '[^']+' \(pid [0-9]+\) (received|exited)|.*reboot|Got shutdown_command)" "$WORK/kmsg.log" |
  sed -E 's/\(pid [0-9]+\)//' | awk '!seen[$0]++' | head -20 | cut -c1-200
echo "[$NAME] system_server: $(podman exec "$NAME" pidof system_server >/dev/null 2>&1 && echo running || echo 'not running'); crashes so far: $(grep -c 'FATAL EXCEPTION IN SYSTEM PROCESS' "$WORK/logcat.txt") of the system process, $(grep -c 'FATAL EXCEPTION: ' "$WORK/logcat.txt") of apps, $(grep -c 'Fatal signal' "$WORK/logcat.txt") native"
echo "== crashes in Android's log ($(wc -l < "$WORK/logcat.txt") lines in $WORK/logcat.txt)"
grep -E "FATAL EXCEPTION|AndroidRuntime: (java|android|Caused by|	at )|Fatal signal|Abort message" "$WORK/logcat.txt" |
  sed -E 's/^.{31}//' | awk '!seen[$0]++' | head -24 | cut -c1-200
# Stop recording (the phone keeps running for inspection); otherwise this script would wait
# for the phone to stop.
podman exec "$NAME" pkill -x logcat >/dev/null 2>&1
wait
