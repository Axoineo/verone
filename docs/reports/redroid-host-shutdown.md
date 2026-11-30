# Redroid report: comment for issue #366

Status: **posted** 2026-11-30 from the owner's account: <https://github.com/remote-android/redroid-doc/issues/366#issuecomment-7281320864>. Target:
a comment on <https://github.com/remote-android/redroid-doc/issues/366> ("Android
overwriting parameters in procfs of host system", open since 2023), posted from the
owner's GitHub account (Axoineo) only when the owner says so. Why a comment and not a new
issue: #366 already covers host settings; the maintainer answered that redroid shares the
host kernel by design and suggested `-v xxx:/proc/some_file`, which another user found
Docker refuses. This comment adds why that cannot work, the more serious effects, and a
fix inside Android's init. Background: A-26 in `../assumptions.md`, D-023.

Everything below the line is the comment text.

---

Adding some findings to this, with a fix that works from inside the image, since `-v xxx:/proc/...` cannot work: Docker refuses mounts into `/proc`, and Android's first-stage init mounts its own fresh `/proc` (and `sysfs`) anyway, so anything Docker places there is gone before `init.rc` runs.

**1. Host settings: the important one is `kernel.modprobe`.** Measured with `redroid/redroid:16.0.0-latest` (`sha256:d89f5204…3b77f`) on Ubuntu 24.04, kernel 7.0, privileged as in the README: just starting the container changed the host's

| setting | before → after |
|---|---|
| `kernel.modprobe` | `/sbin/modprobe` → *(empty)* |
| `kernel.sysrq` | 176 → 0 |
| `kernel.perf_event_paranoid` | 4 → -1 |
| `kernel.kptr_restrict` | 1 → 2 |
| `kernel.hung_task_timeout_secs` | 120 → 720 |
| `kernel.sched_schedstats` | 0 → 1 |

Emptying `kernel.modprobe` (`init.rc`, early-init) means the **host cannot load kernel modules on demand anymore** until it reboots. This happens before `apexd-bootstrap` needs `loop`/`dm_mod`, which may be why so many setups need them loaded by hand. `init.rc` and `llkd.rc` also write `kernel.panic_on_oops=1` and `kernel.hung_task_panic` (read from the code; not changed on that test host).

**2. The shutdown path can hit the whole host.** We build our own image from LineageOS 23.2 with redroid's device tree and patches. On an Arch Linux desktop (kernel 7.3, cgroup v2 only), a failed early boot (`reboot,bootloader,bootstrap-apexd-failed`) ran init's normal `DoReboot()`:

```
kernel: sysrq: Terminate All Tasks
init: Umount /data failed, try to use ioctl to shutdown
init: Invoking EXT4_IOC_SHUTDOWN during shutdown
kernel: EXT4-fs (nvme0n1p3): shut down requested (0)
```

`/data` was a folder on the host's `/home`, so the desktop session, NetworkManager, D-Bus and journald were all sent SIGTERM, and the host's `/home` partition was shut down. The user had to restart from a text console, twice in one day. The same function can also `swapoff`/reset `zram0` and, on timeouts, write `c` or `u` to `/proc/sysrq-trigger`. A normal `reboot` of the official image did not reach this path in our two tries (`/data` unmounted cleanly), so it takes a failed unmount, but nothing prevents it.

**3. A fix inside the image** (two small changes to `system/core/init`; with them our failed boots and reboots left the host's settings and filesystems untouched):

<details><summary>first_stage_init.cpp: hide sysrq-trigger, make /proc/sys (except net) and /sys/power read-only</summary>

```diff
@@ int FirstStageMain(int argc, char** argv) {
     CHECKCALL(mknod("/dev/null", S_IFCHR | 0666, makedev(1, 3)));
 
+    // Android mounted its own /proc and /sys above; in a privileged container they are
+    // the host's. Writes now land in a dummy file or fail, inside the container only.
+    // /proc/sys/net stays writable (per network namespace). If this fails, exit rather
+    // than run unprotected.
+    {
+        int fd = open("/dev/.sysrq-dummy", O_WRONLY | O_CREAT | O_CLOEXEC, 0200);
+        if (fd < 0) _exit(99);
+        close(fd);
+        if (mount("/dev/.sysrq-dummy", "/proc/sysrq-trigger", nullptr, MS_BIND, nullptr) ||
+            mount("/proc/sys", "/proc/sys", nullptr, MS_BIND, nullptr) ||
+            mount(nullptr, "/proc/sys", nullptr, MS_BIND | MS_REMOUNT | MS_RDONLY, nullptr) ||
+            mount("/proc/sys/net", "/proc/sys/net", nullptr, MS_BIND, nullptr) ||
+            mount(nullptr, "/proc/sys/net", nullptr, MS_BIND | MS_REMOUNT, nullptr) ||
+            mount("/sys/power", "/sys/power", nullptr, MS_BIND, nullptr) ||
+            mount(nullptr, "/sys/power", nullptr, MS_BIND | MS_REMOUNT | MS_RDONLY, nullptr)) {
+            _exit(99);
+        }
+    }
```

Follow-ups this needs: `init/security.cpp` `SetHighestAvailableOptionValue()` must accept a read-only `mmap_rnd_bits` (keep the host's value) instead of failing fatally, and netbpfload must not exit when it cannot write `kernel.unprivileged_bpf_disabled` (netd then needs `CAP_BPF` in `netd.rc` if the host keeps it at 2).
</details>

<details><summary>reboot.cpp: skip the device shutdown steps in a container</summary>

```diff
@@ static void DoReboot(unsigned int cmd, const std::string& reason,
     LOG(INFO) << "Reboot start, reason: " << reason << ", reboot_target: " << reboot_target;
 
+    // In a container the disks, swap and kernel belong to the host: no unmount,
+    // no EXT4_IOC_SHUTDOWN, no swapoff, no sysrq. Flush and end init; in a PID
+    // namespace the reboot call only ends the container.
+    sync();
+    RebootSystem(cmd, reboot_target, reason);
+
```
</details>

Happy to send these as patches against `redroid-patches` if that is useful. Keeping `/data` on its own filesystem (a loop-mounted image instead of a folder on the host's main partition) also limits the damage if the shutdown path ever runs.
