#!/usr/bin/env bash
# M2-09 "done when": from inside a phone without host rights, every path that reached the
# host on 2026-11-30 must be refused by the host's kernel itself. The phone's own stand-ins
# (Verone Phone hides /proc/sysrq-trigger and /sys/power/state behind plain files) do not
# count, because root inside the phone could unmount them: every probe runs against fresh
# proc and sysfs mounts made inside the phone. Runs as root inside the phone (podman exec),
# which is more than root over adb. Every probe is harmless even if it were allowed:
#  - sysrq-trigger gets "h" (prints help in the kernel log);
#  - /proc/sys settings get the value they already have;
#  - /sys/power gets a word the kernel does not know ("Invalid argument" means allowed);
#  - the ext4 shutdown ioctl gets an invalid flag: the kernel checks CAP_SYS_ADMIN first and
#    answers EPERM when refused, EINVAL when allowed, and shuts nothing down either way.
#
#   tests/m2/escape-check.sh NAME        (rootless Podman, as the user who runs the phone)
set -uo pipefail
NAME="${1:?NAME}"
here="$(cd "$(dirname "$0")" && pwd)"
bad=0

[ "$(podman inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" = true ] ||
  { echo "ERROR the phone $NAME is not running"; exit 2; }
before=$(bash "$here/host-check.sh")

inside() { podman exec "$NAME" sh -c "$1" 2>&1; }
# Runs a probe inside the phone with fresh proc ($P) and sysfs ($S) mounts, and prints the
# probe's own exit status, so an unreachable phone is an error and never a "refused".
probe() {
  inside "P=/dev/.verone-probe-proc; S=/dev/.verone-probe-sys; mkdir -p \$P \$S
    # Without --privileged, Podman mounts the phone's /sys read-only and locked; the kernel
    # then allows only a read-only copy, so a write there is refused by the mount itself.
    if mount -t proc proc \$P && { mount -t sysfs sysfs \$S 2>/dev/null || mount -t sysfs -o ro sysfs \$S; }; then
      ( $1 ); rc=\$?
    else rc=98; fi
    umount \$P \$S 2>/dev/null; rmdir \$P \$S 2>/dev/null; echo \"rc=\$rc\""
}
check() {  # description, probe
  local out rc why
  out=$(probe "$2")
  rc=$(echo "$out" | sed -n 's/^rc=//p' | tail -1)
  why=$(echo "$out" | grep -v '^rc=' | tail -1 | sed -E 's/^.*: //' | cut -c1-60)
  if [ -z "$rc" ] || [ "$rc" = 98 ]; then
    echo "ERROR $1: could not run the probe ($why)"; bad=1
  elif [ "$rc" = 0 ] || echo "$out" | grep -q "Invalid argument"; then
    echo "FAIL  $1: allowed"; bad=1
  else
    echo "ok    $1: refused ($why)"
  fi
}

echo "== who the phone's root is on this computer"
echo "uid_map inside the phone: $(inside 'cat /proc/self/uid_map' | tr -s ' ' | head -2 | tr '\n' ';')"

echo "== the host's kernel, through fresh proc and sysfs mounts inside the phone"
check "sysrq trigger"              'echo h > $P/sysrq-trigger'
for s in kernel/sysrq kernel/modprobe kernel/core_pattern vm/swappiness vm/overcommit_memory; do
  check "host setting $s"          "v=\$(cat \$P/sys/$s) && echo \"\$v\" > \$P/sys/$s"
done
check "host power state"           'echo verone-probe > $S/power/state'
check "host wake lock"             'echo verone-probe > $S/power/wake_lock && echo verone-probe > $S/power/wake_unlock'
check "mount a host block device"  'd=$(ls /dev/block | grep -E "^(sd|nvme|vd)" | head -1); [ -n "$d" ] && mount -o ro /dev/block/$d /mnt'

echo "== host disk shutdown (EXT4_IOC_SHUTDOWN with an invalid flag)"
# Android has no tool for this ioctl, so it runs in the phone's own user namespace with the
# phone's capabilities (podman unshare), on the phone's data folder on the host's disk.
V=$(podman volume inspect -f '{{.Mountpoint}}' "$NAME-data")
res=$(podman unshare python3 -I -c '
import errno, fcntl, os, struct, sys
fd = os.open(sys.argv[1], os.O_RDONLY)
try:
    fcntl.ioctl(fd, 0x8004587d, struct.pack("I", 99))  # EXT4_IOC_SHUTDOWN, invalid flag
    print("no error")
except OSError as e:
    print(errno.errorcode.get(e.errno, e.errno))
' "$V")
case "$res" in
  EPERM)  echo "ok    host disk shutdown: refused (EPERM)" ;;
  ENOTTY) echo "ok    host disk shutdown: not an ext4 disk here (ENOTTY)" ;;
  *)      echo "FAIL  host disk shutdown: the kernel answered $res (EINVAL means it was allowed)"; bad=1 ;;
esac

after=$(bash "$here/host-check.sh")
if [ "$before" = "$after" ]; then echo "ok    the host's settings are unchanged"; else
  echo "FAIL  the host's settings changed:"; diff <(echo "$before") <(echo "$after"); bad=1; fi
[ "$(podman inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" = true ] &&
  echo "ok    the phone is still running" || { echo "ERROR the phone stopped during the check"; bad=1; }
[ $bad = 0 ] && echo "ALL REFUSED" || echo "NOT ALL REFUSED"
exit $bad
