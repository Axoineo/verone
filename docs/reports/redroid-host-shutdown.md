# Draft report for redroid: Android's shutdown in a privileged redroid container reaches the host

Status: **draft, not posted.** For the owner to read first. Target: a public issue on
`github.com/remote-android/redroid-doc` (redroid's issue tracker), posted from the
owner's account only if the owner says so. Why public: no attacker is needed and nothing
is exploitable from outside; it is a safety bug that already harms users' computers, so
users should be warned quickly. Evidence and fixes: A-26 in `../assumptions.md`.

Placeholders in `[brackets]` are filled in from `tests/m2/redroid-repro.sh` before posting.

---

## Title

Rebooting (or a failed boot of) a redroid container terminates every process on the host and can shut down the host filesystem under /data

## Summary

When Android's init shuts down inside a redroid container, for example after `reboot`
inside the container or after a boot failure such as `bootstrap-apexd-failed`, its
normal device shutdown sequence runs against the **host**, because the container is
`--privileged` and Android mounts its own `/proc` and `/sys`:

1. init writes `e` to `/proc/sysrq-trigger` ("terminate all tasks"). The host kernel
   logs `sysrq: Terminate All Tasks` and sends SIGTERM to **every process on the host**:
   the desktop session, NetworkManager, D-Bus, journald, dockerd.
2. If unmounting `/data` fails, init calls `EXT4_IOC_SHUTDOWN` on the filesystem under
   `/data`. With the usual `-v ~/data:/data`, that is the **host's home or root
   partition**: the kernel logs `EXT4-fs (...): shut down requested` and every program
   using that partition starts failing until the host is restarted.
3. The same path can also `swapoff` and reset `zram0` (the host's swap, if it has one)
   and, on timeouts, write `c` (crash the kernel) or `u` (remount all filesystems
   read-only) to `/proc/sysrq-trigger`.

We are not reporting a kernel bug: a privileged container is root on the host, so the
kernel does what it is told. The point is that Android's ordinary shutdown code does
these things, so ordinary use of redroid (a reboot, a failed boot) harms the host.

## Reproduction (redroid's official image)

Done on a throwaway Ubuntu 24.04 cloud machine (kernel [7.0.0-1018-gcp]), never on a
computer in use. Script: [link to redroid-repro.sh].

```
docker run -d --privileged -v <data>:/data \
  redroid/redroid@sha256:d89f520484bd16aac244e9832a150f72a8b9296f0b4439f3667c8181d1f3b77f \
  androidboot.redroid_gpu_mode=guest
# wait for sys.boot_completed=1, then:
docker exec <container> reboot
```

Result: [kernel log lines; services that received SIGTERM; host settings changed].

We first saw this on a desktop (Arch Linux, kernel 7.3.4) with our own LineageOS 23.2
build that uses redroid's device and patches: twice in one day the whole desktop session
was terminated and the `/home` partition shut down, and the user had to restart from a
text console.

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
