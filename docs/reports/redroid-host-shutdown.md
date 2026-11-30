# Draft report for redroid: Android's shutdown in a privileged redroid container reaches the host

Status: **draft, not posted.** Owner's decision (2026-11-30): not serious enough to post on its own; publish, if still meaningful, together with Verone's first public pre-release. Target: a public issue on
`github.com/remote-android/redroid-doc` (redroid's issue tracker), posted from the
owner's account only if the owner says so. Why public: no attacker is needed and nothing
is exploitable from outside; it is a safety bug that already harms users' computers, so
users should be warned quickly. Evidence and fixes: A-26 in `../assumptions.md`.

Evidence: summarised below; the test files were removed on 2026-11-30 (the owner keeps only this draft). The test was a privileged `docker run` with `/data` as a volume and as a host folder, followed by `reboot` inside the phone, with the host's kernel settings recorded before and after.

---

## Title

A redroid container changes host-wide kernel settings on every boot, and Android's emergency shutdown can terminate every host process and shut down the host filesystem under /data

## Summary

Because the container is `--privileged` and Android mounts its own `/proc` and `/sys`,
Android's init acts on the **host** kernel:

1. **On every boot and reboot (reproduced with redroid's own image):** init writes
   host-wide kernel settings. Most notably it empties `kernel.modprobe`, so the host can
   no longer load kernel modules on demand until it is restarted (we believe this is why
   `loop` and `dm_mod` often have to be loaded by hand), and it sets
   `kernel.perf_event_paranoid=-1`, opening performance monitoring to every user. Full
   list below.
2. **When the emergency shutdown path runs** (seen after a failed early boot, when
   unmounting `/data` fails): init writes `e` to `/proc/sysrq-trigger`, and the host
   logs `sysrq: Terminate All Tasks` and sends SIGTERM to every process on the host
   (desktop session, NetworkManager, D-Bus, journald, dockerd); and it calls
   `EXT4_IOC_SHUTDOWN` on the filesystem under `/data`, which with `-v ~/data:/data` is
   the host's home or root partition (`EXT4-fs (...): shut down requested`). The same
   path can also `swapoff` and reset `zram0`, and on timeouts write `c` (crash) or `u`
   (remount read-only) to `/proc/sysrq-trigger`. Code: `system/core/init/reboot.cpp`.

We are not reporting a kernel bug: a privileged container is root on the host, so the
kernel does what it is told. The point is that Android's ordinary start-up and shutdown
code does these things, so ordinary use of redroid harms the host.

## What we observed

**With redroid's own image** (`redroid/redroid:16.0.0-latest`,
`sha256:d89f520484bd16aac244e9832a150f72a8b9296f0b4439f3667c8181d1f3b77f`), on a
throwaway Ubuntu 24.04 cloud machine (kernel 7.0.0-1018-gcp), never on a computer in
use, with `/data` once as a separate volume and once as a host folder:

```
docker run -d --privileged -v <data>:/data <image> androidboot.redroid_gpu_mode=guest
docker exec <container> reboot
```

Both times the host's settings changed (before -> after): `kernel.sysrq` 176 -> 0,
`kernel.modprobe` `/sbin/modprobe` -> empty; in the first run also
`kernel.hung_task_timeout_secs` 120 -> 720, `kernel.kptr_restrict` 1 -> 2,
`kernel.perf_event_paranoid` 4 -> -1, `kernel.sched_schedstats` 0 -> 1. A normal reboot
unmounted `/data` cleanly, so the emergency path (sysrq, filesystem shutdown) did not run
in these two tries. (Side note: this image did not reach `sys.boot_completed` within
180 s on this 7.0 kernel.)

**With our own LineageOS 23.2 build** using redroid's device and patches, on a desktop
(Arch Linux, kernel 7.3.4, cgroup v2 only): twice in one day a failed early boot
(`reboot,bootloader,bootstrap-apexd-failed`) ran the emergency path. Unmounting `/data`
(a folder on `/home`) failed, the host's kernel log shows `sysrq: Terminate All Tasks`
and `EXT4-fs (nvme0n1p3): shut down requested`, the whole desktop session was
terminated, and the user had to restart from a text console. Logs available.

## Other host-wide changes made by Android's init in a privileged container

Android's start-up files write these **host** kernel settings (from `init.rc`,
`llkd.rc`, `init-perfetto.rc`, netbpfload), all of which persist on the host:

| Setting | Written value | Effect on the host |
|---|---|---|
| `kernel.modprobe` | empty | the host can no longer load kernel modules on demand (we believe this is why `loop` and `dm_mod` have to be loaded by hand on many hosts) |
| `kernel.panic_on_oops` | 1 | any kernel oops on the host now panics it |
| `kernel.hung_task_panic` | 1 (llkd) | a hung task on the host now panics it |
| `kernel.sysrq` | 0 | the host's sysrq keys are disabled |
| `kernel.unprivileged_bpf_disabled` | 0 | unprivileged BPF is enabled for every user on the host |
| `kernel.kptr_restrict`, `perf_event_paranoid`, `sched_*`, `vm.*` | various | host-wide tuning changed |
| `/proc/sysrq-trigger` | owner `root:system`, mode 0220 | on hosts where gid 1000 is a normal user's group, that user can now send sysrq commands |

## What we changed in our build (patches attached)

Both are small changes to `system/core/init`, Apache-2.0 like the rest:

1. **First-stage init keeps the phone away from the host kernel** (`0002`): right after
   Android mounts its own `/proc` and `/sys`, it bind-mounts a dummy file over
   `/proc/sysrq-trigger` and makes `/proc/sys` (except the per-namespace
   `/proc/sys/net`) and `/sys/power` read-only. Writes then fail inside the container
   only. init exits if this fails, rather than run unprotected. Two follow-ups were needed:
   `mmap_rnd_bits` keeps the host's value, and netbpfload keeps the host's
   `unprivileged_bpf_disabled` (netd then needs `CAP_BPF`).
2. **No device shutdown steps in a container** (`0003`): `DoReboot` flushes and goes
   straight to the final `reboot` call, which in a PID namespace only ends the container.
   No unmount, no `EXT4_IOC_SHUTDOWN`, no swapoff, no sysrq.

With these, our failed boots and reboots left the host's kernel settings unchanged
(checked before and after) and the host's filesystems untouched.

## Suggestions

- Document the risk in the README next to `--privileged`.
- Consider carrying the two init changes (or equivalents) in redroid's patches.
- Recommend keeping `/data` on its own filesystem (a loop-mounted image) rather than a
  folder on the host's main partition.

---

*Reported by the Verone project (open source, Apache-2.0). Patches: [links].*
