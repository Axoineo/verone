#!/usr/bin/env bash
# Test boot of a fresh Verone Phone build on the build machine itself (M2-04), so a
# failing build never needs the slow copy to the laptop and never touches the laptop.
# Run on the build machine after phone/build.sh:  ~/verone-phone/../vm-boot.sh
# Prints whether the phone finished booting and, if not, why init stopped.
set -uo pipefail
TAR="${TAR:-$HOME/verone-phone-lineage-23.2.tar.lz4}"
ENTRY="${ENTRY:-[\"/init\", \"qemu=1\", \"androidboot.hardware=redroid\"]}"
IMG="$HOME/m2-test-data.img"
NAME=m2-test

sudo modprobe binder_linux devices=binder,hwbinder,vndbinder 2>/dev/null
# Android's firewall (netd) uses the legacy iptables tables; containers cannot load them.
sudo modprobe -a ip_tables ip6_tables iptable_filter iptable_mangle iptable_raw iptable_nat \
  ip6table_filter ip6table_mangle ip6table_raw ip6table_nat \
  xt_mark xt_connmark xt_owner xt_bpf xt_comment xt_conntrack xt_state xt_TCPMSS xt_NFLOG \
  xt_quota xt_socket xt_pkttype xt_length xt_limit xt_iprange xt_u32 xt_MASQUERADE xt_REDIRECT \
  ipt_REJECT ip6t_REJECT 2>/dev/null
sudo docker rm -f "$NAME" >/dev/null 2>&1
sudo docker volume rm "$NAME-data" >/dev/null 2>&1
for dev in $(losetup -j "$IMG" -O NAME -n 2>/dev/null); do sudo losetup -d "$dev"; done

# The phone's /data lives on its own filesystem, never on the machine's own disk.
rm -f "$IMG" && truncate -s 8G "$IMG" && mkfs.ext4 -q -F "$IMG"
LOOP=$(sudo losetup -f --show "$IMG")
sudo docker volume create --driver local --opt type=ext4 --opt device="$LOOP" "$NAME-data" >/dev/null

sudo docker rmi verone-phone:test >/dev/null 2>&1
lz4 -dc "$TAR" | sudo docker import -c "ENTRYPOINT $ENTRY" - verone-phone:test >/dev/null

since=$(date '+%Y-%m-%d %H:%M:%S')
sudo docker run -d --privileged --name "$NAME" -v "$NAME-data:/data" verone-phone:test \
  androidboot.redroid_width=1080 androidboot.redroid_height=2400 androidboot.redroid_dpi=420 \
  androidboot.redroid_gpu_mode=guest androidboot.redroid_fps=60 >/dev/null

SECONDS=0
state=running
until [ "$SECONDS" -ge 240 ]; do
  state=$(sudo docker inspect -f '{{.State.Status}}' "$NAME")
  [ "$state" = running ] || break
  [ "$(sudo docker exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ] && { state=booted; break; }
  sleep 2
done
echo "result: $state after ${SECONDS}s ($(sudo docker ps -a --filter name=$NAME --format '{{.Status}}'))"
if [ "$state" = booted ]; then
  sudo docker exec "$NAME" sh -c 'echo "android $(getprop ro.build.version.release), $(getprop ro.product.model), $(getprop ro.build.characteristics)"; wm size; wm density'
  ip=$(sudo docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$NAME")
  echo "debuggable=$(sudo docker exec "$NAME" getprop ro.debuggable) adb_secure=$(sudo docker exec "$NAME" getprop ro.adb.secure)"
  sleep 10  # the network comes up a few seconds after boot_completed
  ping -c1 -W2 "$ip" >/dev/null && echo "ping from host: ok" || echo "ping from host: FAILED"
  # Release builds accept adb only from known computers: authorise this one, as Verone
  # will authorise the user's computer.
  if [ "$(sudo docker exec "$NAME" getprop ro.adb.secure)" = 1 ] && [ -f "$HOME/.android/adbkey.pub" ]; then
    sudo docker exec -i "$NAME" sh -c 'cat >> /data/misc/adb/adb_keys; chmod 640 /data/misc/adb/adb_keys; chown system:shell /data/misc/adb/adb_keys' < "$HOME/.android/adbkey.pub"
  fi
  if command -v adb >/dev/null; then adb connect "$ip:5555" >/dev/null; echo "adb shell: $(timeout 10 adb -s "$ip:5555" shell echo ok 2>&1)"; adb disconnect "$ip:5555" >/dev/null; fi
else
  sudo journalctl --since "$since" --no-pager -o cat | grep -E "reboot_on_failure|Reboot start|exited with status [1-9]|FATAL|Fatal|crashed" | tail -8 | cut -c1-220
fi
sudo journalctl -k --since "$since" --no-pager -o cat | grep -iE "sysrq|shut down requested" | head -3
