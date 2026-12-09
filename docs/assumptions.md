# Assumptions and risks

The design rests on the assumptions below. Each one is tested once, on a real machine,
and the result is recorded here with the date, the machine and the evidence. No code
may depend on an assumption that is still **untested**.

Result values: **pass**, **fail**, **partial**, **untested**.
"Blocking" means the roadmap cannot continue past the stated phase until it passes or
the design is changed.

## Register

| ID | Assumption | Needed by | Blocking | Result |
|---|---|---|---|---|
| A-01 | A redroid container boots Android to the home screen on a current desktop Linux kernel. | Phase 1 | yes | **pass** 2026-11-13 |
| A-02 | The container gets working internet through the runtime's normal network. | Phase 1 | yes | **pass** 2026-11-14 |
| A-03 | Data survives stop and start. A restart requested inside Android comes back automatically with a restart policy. | Phase 1 | yes | **pass** 2026-11-14 |
| A-04 | Google apps can be added to a prebuilt image entirely on the user's machine, and the Play Store opens. | M3 | no | **pass** 2026-11-15 |
| A-05 | Google sign-in works after the user registers the device on Google's uncertified-device page. | M3 | no | **pass** 2026-12-06 (Verone Phone release build; each new phone's Google ID must be registered) |
| A-06 | Google sends "Yes, it's me" sign-in prompts to a signed-in Verone. Informational: see D-006. | none | no | untested |
| A-07 | An app that ships only ARM code installs and runs on an x86-64 host using the translation layer already in the image. | M3 | no | **pass** 2026-11-15 |
| A-08 | GPU-accelerated rendering (`host` mode) works on Intel graphics. Behaviour on NVIDIA and AMD is recorded. | M4 | no | **pass** 2026-11-15 (Intel); NVIDIA proprietary fails; AMD untested |
| A-09 | Phone data can be stored encrypted, unlocked only by a password, with Android running normally on top. | L1 | yes | **pass** 2026-11-15 (gocryptfs); disk-image method not yet tested |
| A-10 | Phone audio plays on the computer. | M4 | no | untested |
| A-11 | The container engine also works with Podman. | Phase 1 | no | untested |
| A-12 | Kernel binder support is available, built in or as a module, on current Ubuntu LTS, Debian stable, Fedora and Arch. | Phase 1 | yes | **pass** 2026-11-15 (by inspection) |
| A-13 | The phone's screen can be shown inside the Tauri app window with acceptable latency. | M4 | yes | untested |
| A-14 | adb can be reached without publishing any port, fast enough for screen streaming. | Phase 1 | no | **pass** 2026-11-15 |
| A-15 | With Google apps added, a fresh phone starts with the standard first-boot setup wizard. | M3 | no | **pass** 2026-12-09 (LineageOS 23.2 with MindTheGapps and one Verone file; fail on redroid's AOSP image 2026-11-15) |
| A-16 | The computer's webcam can be presented to Android as its camera on the container engine with a prebuilt image. | M5 | no | untested |
| A-17 | The Android Emulator runs an Android 14 x86-64 image without Google apps on the owner's laptop, and its `adb` works for the benchmark checks. | Benchmark | no | **pass** 2026-11-16 |
| A-18 | Cuttlefish runs Android 14 on the owner's laptop (8 GB RAM) on Arch Linux. Google documents Debian-based hosts and heavy memory use, so a fail here is likely; the alternative is a borrowed or rented larger machine. | Benchmark | no | untested |
| A-19 | Waydroid runs on the owner's laptop, and its image's Android version is recorded. It may not offer Android 14. | Benchmark | no | **pass** 2026-11-23 (Android 13; Google Play treats it as a tablet) |
| A-20 | The chosen CTS modules can be run over `adb` on every contender, including the container ones. | Benchmark | no | untested |
| A-21 | The owner has a real Android phone (ideally Android 14) that can be used with USB debugging as the reference. | Benchmark | yes | **partial** 2026-11-16 (phone is Android 12) |
| A-22 | redroid's Android 12 image (`redroid/redroid:12.0.0-latest`, 769 MiB compressed for amd64 on Docker Hub, last updated 2024-05-28) boots on the owner's laptop and reaches the home screen. Needed for benchmark set A, and before Verone can offer Android 12. | Benchmark | yes | **pass** 2026-11-16 (restart and power-off from inside do not work) |
| A-23 | The Android Emulator runs the Android 12 image without Google apps (`x86_64-31_r05.zip`, 626 MiB from `dl.google.com`) on the owner's laptop. | Benchmark | no | untested |
| A-24 | Setting phone values (phone screen, phone device type and, if needed, a modem) before the first Google sign-in makes the Play Store treat the system as a phone. | M2 | yes | **pass** 2026-11-27 (the screen size decides; a modem is not needed) |
| A-25 | Most of the lag on the reference laptop comes from the video path between phone and window, not from Android's own drawing. | M4 | yes | **pass** 2026-11-27 (Android draws fast; a 30 Hz screen setting and software video compression caused the lag) |
| A-26 | The newest stable LineageOS builds for an x86-64 redroid-style container target with adapted redroid patches. | M2 | yes | untested |
| A-27 | A modem simulator from AOSP (candidate: the one Cuttlefish uses) runs with the container engine, so the phone has a working modem without a fake carrier. | later | no | untested (M1: a modem is not needed for Google Play to see a phone) |
| A-28 | Google's apps added to Verone Phone on the user's computer give sign-in, Play Store and Google's setup screens. Google's setup wizard failed on redroid's AOSP image (A-15). | M3 | yes | **partial** 2026-12-09 (all three work with a current Google Play services; MindTheGapps' 2022 version gets no Google ID) |
| A-29 | A private channel between the phone and the desktop app can carry clipboard, files and notifications without any network port. | M5 | yes | untested |
| A-30 | A trustworthy Google apps package for x86-64 can be found or built for the Android version of Verone Phone (Android 17 at M2). On 2026-11-25 none was published for Android 16 or 17. | M3 | yes | untested |
| A-31 | Android 15 and newer boot in the container engine only when the host's kernel has loop devices and device-mapper available (modules `loop` and `dm_mod`). Verone's host check and first run must load them. | M2 | yes | **pass** 2026-11-27 (fails without, boots with) |
| A-32 | ARM-only apps can run on Verone Phone through a translation layer that Verone may legally fetch on the user's computer after consent (D-008), with acceptable speed. Candidates: Google's `libndk_translation`, Intel's `libhoudini`; neither is open source. | M3 | yes | **partial** 2026-12-06 (ARM-only apps start with the Android 16 QPR2 translator; speed not measured yet) |

## Evidence

**A-01 pass.** 2026-11-13, owner's laptop: Arch Linux, kernel 7.2.14, Docker 29.9.3,
Intel HD 530 + NVIDIA T400, 8 GB RAM, 4 cores. Image `redroid/redroid:14.0.0-latest`,
software rendering, 720×1280. Boot completed in 23 s; 860 MB RAM; 3.5% CPU idle; about
130% of one core while streaming to scrcpy with software rendering.

**A-02 pass.** 2026-11-14, same laptop after reboot into kernel 7.3.4 (test T-01).
Baseline command from `phases/phase-0.md` with Docker's default bridge network and
`-p 127.0.0.1:5555:5555`. Boot completed in 15 s. From inside Android,
`ping -c 3 8.8.8.8` and `ping -c 3 dns.google` each received 3 of 3 replies; the phone's
address was 172.17.0.2. On the host the adb port listened on 127.0.0.1 only. Pulling
the image used 2.7 GB of the root partition.

**A-03 pass.** 2026-11-14, same laptop (test T-02). A marker file in `/sdcard` and an
installed app (F-Droid) survived `docker stop` / `docker start` (boot 11 s). With
`--restart unless-stopped`, `adb shell reboot` brought the phone back fully booted in
12 s (Docker restart count 1) with marker and app intact. After `docker stop` the
container stayed stopped for 30 s. Note for Phase 1: adb must be disconnected and
reconnected after the container is recreated or restarted; a stale connection returns
`error: closed` and the command is silently not run.

**A-03 addendum: how the phone stops.** 2026-11-15, same laptop, measured while
preparing the Phase 1 plan.

| Action | Result |
|---|---|
| `docker stop` (10 s grace) | Android ignores the request; killed after 10.4 s, exit code 137 |
| `docker stop -t 60` | killed after 60.4 s, exit code 137 |
| `reboot -p` inside, restart policy `unless-stopped` or `on-failure` | container exits and the policy starts it again |
| `docker update --restart no`, then `reboot -p` inside | exits in 0.9 s with exit code 130 and stays stopped |
| `reboot` inside, restart policy `no` | exit code 129 |
| Start again after the clean stop | boots in 11 s, marker file intact |
| `svc power shutdown` inside | container still running after 40 s; not investigated |

Design consequences: Verone never uses `docker stop`; it switches the restart policy
off, powers Android off from inside and waits for exit code 130. Exit code 129 means
"restart requested" and 130 means "power off requested"; Docker's restart policy
cannot tell them apart, so until Verone supervises the phone itself (Phase 2), a
power-off chosen inside Android comes back on.

**A-04 pass.** 2026-11-15, reference laptop (test T-09, script
`tests/phase-0/t09-gapps.sh`). The script does by hand what `redroid-script` (commit
`a4951b7`) does for `-a 14.0.0 -mtg`: it downloads
`MindTheGapps-14.0.0-x86_64-20240226.zip` (196 MB) from
`github.com/s1204IT/MindTheGappsBuilder`, checks the MD5 the tool pins
(`a827a84ccb0cf5914756e8561257ed13`, matched), copies its `system/` tree (478 MB, 16
APKs) over `redroid/redroid:14.0.0-latest`, and builds
`redroid/redroid:14.0.0_mindthegapps` locally in 38 s. The image is reported as 3.7 GB
and used about 1.1 GB more of the root partition. A phone with fresh data booted in
36 s. Play Store (30.4.17), Play Services (22.21.16) and the Services Framework were
installed, and the Play Store opened to its "Sign in" screen with no fatal errors.
The owner approved the use of this package for the test; see the risk register about
its origin. Sign-in itself is A-05.

Note for T-10: on this phone the `sqlite3` query for the device identifier aborted
before any sign-in attempt. The identifier may only exist after Play Services has
checked in, or another way of reading it is needed.

**A-07 pass.** 2026-11-15, reference laptop (test T-06). The stock image reports
`ro.product.cpu.abilist=x86_64,arm64-v8a,x86,armeabi-v7a,armeabi` and contains
`libndk_translation.so`. VLC for Android 3.7.1, arm64-v8a build from
`get.videolan.org` (checksum matched the published one; the package contains only
`lib/arm64-v8a/`), installed with `primaryCpuAbi=arm64-v8a` and opened to its welcome
screen. The log showed `Initialized NDK translation (aarch64)` and no fatal errors.
Only one app was tried, and no video was played.

**A-08 pass on Intel.** 2026-11-15, reference laptop (test T-04, script
`tests/phase-0/t04-gpu.sh`). Each run: 720×1280, Settings scrolled by synthetic swipes,
scrcpy recording for 60 s at up to 60 frames per second, container CPU sampled 5 times.

| Mode | Boot | Renderer reported by Android | Frames in 60 s | Container CPU (avg of 5) |
|---|---|---|---|---|
| `guest` (software) | 11 s | SwiftShader through ANGLE | 790 | about 118% of one core |
| `host`, Intel `/dev/dri/renderD128` | 17 s | Mesa Intel HD Graphics 530, OpenGL ES 3.2 | 1420 | about 100% of one core |
| `host`, NVIDIA `/dev/dri/renderD129` (proprietary driver) | did not boot | `GRALLOC-GBM: failed to create gbm device`; graphics service restarts in a loop | – | – |
| `auto`, no node given | 21 s | Mesa Intel HD Graphics 530 | not measured | not measured |

A screenshot in Intel mode showed the Settings screen drawn correctly. The owner has
not yet confirmed this by eye in a live window.

Reading: GPU mode nearly doubles the frame rate for slightly less CPU. CPU did not fall
sharply because the container still encodes the video stream in software; that cost is
a Phase 2 concern (A-13). On this machine `auto` chose the working Intel card.

Design consequences: default to `auto`; `check_host` lists render nodes with their
drivers, never selects a node driven by the proprietary NVIDIA driver, and falls back
to `guest` when that is the only GPU; a boot that does not complete within a time
limit is retried once in `guest` mode.

**A-09 pass with gocryptfs.** 2026-11-15, reference laptop (test T-08, script
`tests/phase-0/t08-gocryptfs.sh`). gocryptfs 2.6.1 runs as root in a privileged helper
container and serves an encrypted folder as a FUSE mount, which the phone uses as
`/data`.

| Check | Result |
|---|---|
| First boot on encrypted storage | 10 s (unencrypted: 11 to 15 s) |
| Second boot | 10 s |
| Marker file and installed app after restart | intact |
| App launch (F-Droid) | started, no fatal errors |
| 200 MiB push to shared storage / pull back | 184 MB/s / 253 MB/s, content identical (unencrypted push: 430 MB/s) |
| After lock: search of all 1981 encrypted files for the marker text | 0 matches; file and folder names are encrypted |
| Wrong password | refused: "Password incorrect" |
| Right password, boot, recheck | marker and app intact |
| Helper cost while the phone is active | about 65 MB RAM |

Findings that the design must carry:

- **The helper must share the host's process namespace** (`--pid=host`). Without it
  the first attempt booted but Android's shared storage was not writable: gocryptfs
  could not look up the calling process's groups, so group-based access failed.
- Needs only FUSE, which was built into the kernel. No kernel module had to be loaded.
- Ownership, permission bits, file sizes and the folder tree shape remain visible on
  disk; contents and names do not.
- gocryptfs logged one `Unimplemented opcode TMPFILE`; nothing visibly failed.
- The test passed the password through the container environment. The product must
  not do that.
- Not tested: power loss during writes, long heavy use, many apps, low disk space.

**Candidate 1 (LUKS disk image) is blocked, not failed.** `cryptsetup luksFormat`
succeeded, but opening the image needs the `dm_crypt` kernel module, which is not
loaded on the reference machine and needs root to load. This is a real cost of that
method: on machines that do not already use disk encryption, Verone would have to load
a kernel module. To finish the comparison the owner runs `sudo modprobe dm_crypt`, then
`tests/phase-0/t08-luks.sh` can be completed.

**A-12 pass on Arch.** Same machine: kernel has `CONFIG_ANDROID_BINDER_IPC_RUST=y` and
the `binder` filesystem; redroid created its binder devices without any extra module.

**A-12 pass by inspection.** 2026-11-15 (test T-13). Method differed from the test
file: instead of downloading kernel packages, the distributions' published package
contents and kernel configuration sources were read. No phone was booted on these
systems.

| Distribution | Finding | Source |
|---|---|---|
| Debian 13 (trixie) | Module `binder_linux.ko.xz` is in the standard `linux-image-6.12.*-amd64` package, so it is present in a default install. | packages.debian.org file search |
| Ubuntu 24.04 (noble) | Module `binder_linux.ko.zst` is in `linux-modules-extra-<version>-generic`. Desktop installs include that package; minimal, server and cloud images may not. Cloud kernels (aws, azure, gcp, oracle) ship it in their own `linux-modules-extra-*` package. | packages.ubuntu.com file search; kernel annotations: `CONFIG_ANDROID_BINDER_IPC` = `m`, `CONFIG_ANDROID_BINDERFS` = `m` |
| Fedora (development kernel) | Built in on x86: `CONFIG_ANDROID_BINDER_IPC_RUST=y`, `CONFIG_ANDROID_BINDERFS=y`, devices `binder,hwbinder,vndbinder`. The older C driver is not set. Released Fedora versions were not checked one by one. | kernel-ark `redhat/configs/fedora/generic` |
| Arch | Built in (Rust driver), verified by booting. | reference machine |

Consequences for `verone doctor`: accept either the C or the Rust binder driver; on
Ubuntu, name `linux-modules-extra-$(uname -r)` as the fix; load `binder_linux` when it
is a module.

**A-14 pass.** 2026-11-15, reference laptop (test T-03, scripts
`tests/phase-0/t03-push.sh` and `t03-stream.sh`). Phone started with no published port.

| Method | 200 MiB `adb push` | 10-minute scrcpy stream | Host listener |
|---|---|---|---|
| A: container address (`172.17.0.2:5555`) | 430 MB/s | completed, 7971 frames | none |
| B: socat bridge through `docker exec` | 21 MB/s | completed, 7946 frames | `127.0.0.1:5555` |
| Baseline: published `127.0.0.1:5555` | 402 MB/s | not run | `127.0.0.1:5555` |

The stream was recorded to a file with synthetic swipes on a software-rendered phone
(about 13 frames per second). Reachability from a second device on the local network
was not tested; no method opened a listener on a network interface.

Design consequence: Phase 1 uses method A (container address) on Linux. Method B is
kept as the fallback for setups where the container address is not reachable from the
host, such as a runtime inside a virtual machine.

**A-15 fail.** 2026-11-15, reference laptop (test T-12). The Google apps image was
started with fresh data and `--entrypoint /init … androidboot.hardware=redroid`, which
leaves out the tool's `ro.setupwizard.mode=DISABLED`. Android booted in 38 s with
`device_provisioned=0` and Google's `WelcomeActivity` in front, but the screen stayed
black: the setup wizard crashed and restarted continuously (196 crashes in about a
minute) with

    java.lang.SecurityException: WifiService: Permission denied
        at android.net.wifi.WifiManager.getCurrentNetwork

The package manager also logged "There should probably be exactly one setup wizard;
found 2". Reading: the wizard is refused a privileged Wi-Fi call on this image, which
is presumably why the community tool switches the wizard off. Not yet tried: granting
the missing permission through an extra file in the image layer. Until that works, a
phone-like first boot is not available from a prebuilt image.

Design consequence: Phase 3 cannot promise the Google first-boot wizard. Options, in
order of cost: (1) try a permissions file added to the local image; (2) Verone's
desktop app provides its own first-run steps (language, optional Google sign-in,
screen lock) and starts Android already provisioned; (3) solve it in Verone's own
image in Phase 5.

**A-15 pass (M3-04).** 2026-12-09, owner's laptop: a fresh release phone without host
rights (M2-09), LineageOS 23.2 with the Google layer (`tests/m3/gapps-layer.sh`). Google's
setup wizard runs, with LineageOS's own steps inside it (LineageOS's setup app is the
partner app that adds them). One fix was needed:

- **A crash loop with two step managers.** Each setup screen asks a step manager for the
  next one (`com.android.wizard.NEXT`). On a phone with encrypted storage only Google's
  wizard can start at first boot (it runs before the storage is unlocked), and LineageOS's
  setup then switches its own start off. Verone Phone's storage is not encrypted, so
  LineageOS's first screen, which has the higher home priority (9, Google's 5), started
  first and switched its own step manager on. At the first LineageOS step Android then
  asked which of the two to use, and with LineageOS's chosen ("Always") the setup stopped
  in a crash loop ("Something went wrong"). Fix, in the Google layer:
  `/system/etc/sysconfig/verone-google-setup.xml`, Android's component overrides, which
  switch LineageOS's first screen and step manager off by default, as on a phone with
  encrypted storage. A phone without Google's apps keeps LineageOS's setup.
- Checked on a fresh phone with the new layer: the first screens are Google's
  (`SetupWizardActivity`, then `WelcomeActivity`), home resolves to Google's wizard,
  LineageOS's first screen never starts, and only Google's step manager answers
  `com.android.wizard.NEXT`; no crashes. The rest of the setup was checked on the owner's
  test phone, where LineageOS's step manager had been switched off by hand after the crash
  loop: the owner went through it to the home screen.

**A-17 pass.** 2026-11-16, owner's laptop: Arch Linux, kernel 7.3.4-arch1-2, Intel Core
i5-6500T, 7.6 GB RAM, `/dev/kvm` usable. Benchmark task BM-01.

- Installed without Google's command-line tools or Java: the emulator package
  `emulator-linux_x64-16740729.zip` (emulator 37.2.13, stable channel) and the system
  image `x86_64-34_r04.zip` (`system-images;android-34;default;x86_64`, no Google apps)
  were downloaded from `dl.google.com/android/repository/`, their SHA-1 checked against
  Google's catalogue, and unpacked with `bsdtar` into `~/Android/Sdk`. `adb` is linked
  from the system package. The phone `bench34` was written by hand to
  `~/.android/avd/` (2 cores, 2048 MB, 720×1280 at 320 dpi, GPU `auto`, emulated
  cameras), because `avdmanager` needs Java.
- Started with `emulator -avd bench34 -no-window -no-snapshot-save -no-boot-anim
  -port 5560`, with the phone 'work' stopped. First boot to `sys.boot_completed=1`: 37 s.
- Over `adb` these benchmark checks ran and gave a result: build properties, setup
  state, declared features, a posted notification, battery, cameras (2), sensors
  (accelerometer, gyroscope, proximity), network type, internet ping, rotation, app
  launch time (`am start -W`: Settings 1019 ms), `monkey`, and a 200 MiB push
  (213 MB/s as reported by `adb`).
- Notes for the check runner (BM-03): rotation must be set with
  `cmd window user-rotation lock 1` and read from `mCurrentOrientation` in
  `dumpsys display`; changing `user_rotation` in settings did nothing. The network type
  is in `dumpsys connectivity` as `Transports:`; the emulator shows WIFI and also
  CELLULAR. Use a fresh data partition (`-wipe-data`) for every benchmark run, because
  the checks change settings.
- Early observations, not yet scored: no setup wizard (`user_setup_complete=1` on first
  boot); `userdebug` build with test keys; model "Android SDK built for x86_64" and
  `ro.kernel.qemu=1`, so it identifies itself honestly as an emulator; it declares
  telephony. On the host the emulator used about 3.3 GB of memory (resident) and the
  phone's files took 678 MB.

**A-18 untested.** 2026-11-16: skipped on the owner's laptop by the owner's choice. It
has 7.6 GB of memory and runs Arch, while Google supports Cuttlefish hosts on
Debian-based systems only. To be tested on a larger or rented Debian machine.

**A-19 untested.** 2026-11-16: not attempted. Waydroid itself is in Arch's `extra`
repository (version 1.6.3), but its first-time setup downloads an Android image (about
1 GB) to the system partition, which had only 2.7 GB free. The owner did not approve
it for now. Free space on `/` first, or find a way to keep Waydroid's images on `/home`.

**A-20 untested.** 2026-11-16: not attempted. Google's Android 14 test suite,
`android-cts-14_r14-linux_x86-x86.zip`, is 10.7 GiB (size read from
`dl.google.com`). It also needs Java. Waiting for the owner's approval of the download.
Since set A uses Android 12, the Android 12 suite is needed first; the Android 14 suite
is only for set B. Look up the size of the Android 12 suite before asking.

**A-22 pass, with a limit.** 2026-11-16, owner's laptop (as for A-17). The image
`redroid/redroid@sha256:52332b2d74f337982d5ac281a8020ec297fb1ea05cbdcdaaa9c19a2065ae1adc`
(tag `12.0.0-latest`) is 2.78 GB once pulled. To make room on `/`, the Phase 0 images
`redroid/redroid:14.0.0_mindthegapps`, `verone-p0-gcfs` and `verone-p0-crypt` were
deleted with the owner's approval (they can be rebuilt from `tests/phase-0/`), and the
owner trimmed the system journal; `/` had 1.4 GB free afterwards.

- Plain redroid with the Phase 0 baseline command (software rendering, 720×1280):
  `sys.boot_completed=1` after 7 s, then the Launcher3 home screen; Android 12 (API 31),
  `userdebug`, ARM translation listed (`arm64-v8a`, `armeabi-v7a`); internet ping
  works; about 717 MB memory and under 1% CPU when idle; `user_setup_complete=1` once
  settled, no setup wizard.
- Through Verone, built from this branch: `verone create bench12 --android 12` and
  `verone start bench12` booted in 4.7 to 7.0 s using the GPU. A file written to
  shared storage survived stops and starts.
- **Shared storage is ready a few seconds after boot.** Writing to `/sdcard` right
  after `sys.boot_completed=1` failed with "Operation not permitted"; a few seconds
  later it worked. Scripts must wait for storage, not only for boot.
- **Restart and power-off from inside Android do not end the container.** After
  `reboot` or `reboot -p` inside, `sys.powerctl` is set (`reboot,shell`) but the
  container keeps running for at least 60 s, with restart count 0. Android 14 exits
  with code 129 or 130 instead (A-03 addendum). Effects on Verone with Android 12:
  `verone stop` waits its full 20 s and then kills the phone (exit code 137); a restart
  chosen inside Android is ignored and the phone keeps running normally (same system
  process, home screen and storage still working, checked 2026-11-17). Data survived
  three such kills.
- Cause, as far as found: the kernel log shows init receiving the request
  ("Got shutdown_command 'reboot,shell' Calling HandlePowerctlMessage()") and then
  logging nothing more; it never starts shutting down. The deeper reason inside
  Android 12's init was not found. Fixed without it by the power watcher (D-017,
  `design/android-12-power.md`), tested 2026-11-17: restart from inside brought the
  phone back in 6.2 s, `verone stop` took 1.2 s with exit code 130. The watcher's
  cost over 10 minutes with one Android 12 phone: 1.7% of one core on average (peaks
  up to 26% while it looks for phones every 10 s) and at most 3 MB of memory.

**A-21 partial.** 2026-11-16: the owner's phone, a vivo V2027, connected over USB with
USB debugging and was reached by `adb` without problems. It runs **Android 12** (API
31), not 14: a `user` build with release keys, ARM 64-bit, 720×1600 screen. Only
read-only checks were run, because it is the owner's personal phone. All gave results:
build properties, declared features (camera, front camera, telephony, Wi-Fi,
Bluetooth, GPS, accelerometer, gyroscope, proximity), battery, cameras (5), sensors,
network type (mobile data and Wi-Fi), screen orientation, and setup state. `monkey`,
`cmd` and `am` are present. No root (`adb shell` runs as the `shell` user), as expected
on a retail phone.

Consequence for the benchmark: the reference phone is two Android versions older than
the virtual contenders. Feature and behaviour checks can still be compared, but
Google's compatibility tests (B3-03) are made per Android version and cannot run the
same suite on Android 12 and 14. Options for the owner: (1) also run the virtual
contenders on Android 12 (redroid and the emulator both offer it) for a like-for-like
comparison; (2) keep Android 14 and record the version gap next to every result;
(3) use an Android 14 phone as the reference. Checks that change settings, post
notifications or copy files must ask the owner first when run on this phone.

**A-05 partial.** 2026-11-23, owner's laptop, Waydroid trial (A-19). The owner signed
in with a Google account in the Play Store of Waydroid's LineageOS 20 image with Google
apps, and installed apps from it (Telegram, YouTube, VLC and ChatGPT were on the home
screen). Whether Google's uncertified-device registration page was needed was not
recorded. Not yet tested on a Verone phone.

**A-05 pass.** 2026-12-06, owner's laptop, Verone Phone release build (LineageOS 23.2,
Google Play services 26.45.31), owner's data. The release phone started on a fresh data disk
(M3-05), so it had a new Google Services Framework ID that was not registered (the one the
owner registered earlier belonged to the test phone). Google then showed "This device isn't
Play Protect certified" and Play services refused apps: `SERVICE_INVALID` in Free Fire
(stuck at loading) and a Play services crash ("GoogleAuth.API is not available on this
device"). The ID is in Play services' own store
(`/data/data/com.google.android.gms/databases/gservices.db`, table `main`, name
`android_id`; GSF's database has moved there, the old path is empty). After the owner
registered it at <https://www.google.com/android/uncertified/> and the phone restarted:
no notice, no `SERVICE_INVALID`, no crash. Registration does not change Play Integrity
(still no verdict; see non-goals). The ID is a device identifier: it stays out of the
repository.

**A-19 pass.** 2026-11-22 and 2026-11-23, owner's laptop (KDE Plasma on Wayland, kernel
7.3.4-arch1-2). Waydroid 1.6.3 from Arch's `extra` repository, with lxc 7.0.0, dnsmasq
2.93, libgbinder 1.1.55 and python-gbinder 1.3.1 (1.9 MiB in total). Removed from the owner's
laptop on 2026-12-06 at the owner's request (Verone Phone does not use it): about 5.4 GB
of images, trial data and packages. It is reinstalled only if the benchmark runs it.

- Image: LineageOS 20.0 (Android 13) with Google apps,
  `lineage-20.0-20260927-GAPPS-waydroid_x86_64-system.zip` (1136 MiB) and
  `lineage-20.0-20261022-MAINLINE-waydroid_x86_64-vendor.zip` (181 MiB).
  `waydroid init -s GAPPS` fetched from SourceForge at about 35 KB/s, which would have
  taken about 10 hours. Instead, both files were fetched in 8 MiB pieces from several
  SourceForge mirrors at once. Each mirror gave 7 to 45 KB/s per connection, and 24
  connections reached about 1.2 MB/s. Both files matched the SHA-256 sums in Waydroid's
  update list. They were unpacked to `~/Android/waydroid/images` (system 2.6 GB, vendor
  0.56 GB), linked from `/etc/waydroid-extra/images`, and `sudo waydroid init -f` used
  them without downloading.
- Start: "Android with user 0 is ready" 15 to 20 s after `waydroid show-full-ui`.
  Graphics through Mesa on the Intel chip (`/dev/dri/renderD128`).
- Network: Android got no address at first. firewalld left `waydroid0` in no zone, and
  Docker's forwarding rules dropped its traffic. Fixed with
  `firewall-cmd --zone=trusted --add-interface=waydroid0` (made permanent on 2026-11-23)
  and `iptables -I DOCKER-USER -i waydroid0 -j ACCEPT` plus the same with `-o` (not
  permanent; lost at every restart of the computer).
- Window: full screen without a frame by default. `waydroid prop set
  persist.waydroid.width 360` and `... height 740` (saved only while a session runs) gave
  a phone-shaped window. `wm density` changed the layout, and the mouse pointer grew with
  lower densities.
- Phone or tablet: the Play Store labelled the device a tablet ("Install on tablet",
  "Optimized for tablets"), also in the phone-shaped window. Checked in the images on
  2026-11-25: `ro.build.characteristics=default` (the phone value) in the product and
  system_ext properties; vendor `handheld_core_hardware.xml`; **no `telephony` feature
  in any file**; `system/etc/permissions/pc.xml` is empty. Google first saw the device
  at the full 1366x768 screen size. The line `ro.build.characteristics=default` added to
  `/var/lib/waydroid/waydroid_base.prop` on 2026-11-23 changed nothing, because that was
  already the value.
- Owner's verdict: not what Verone should be, because it felt like and was treated as a
  tablet. Follow-up in `phone-first-plan.md`.

**A-24 (in progress, M1-02).** 2026-11-27, reference laptop, test image
`verone-m1/gapps15:test` (redroid 15.0.0-latest by digest plus MindTheGapps
15.0.0-x86_64-20250330, setup wizard off; `tests/m1/prepare.sh`), fresh data, Verone's
default screen 720x1280 at 320 dpi, GPU on the Intel chip (`tests/m1/phone.sh`).
Booted in 33 s. Declared: Android 15 (API 35), `userdebug`, model "redroid
redroid15_x86_64", fingerprint `redroid/redroid_x86_64:15/BP1A.250505.005.D1/...:userdebug/test-keys`;
device type `ro.build.characteristics=default`; 54 features, among them camera,
accelerometer and compass, `handheld_core_hardware.xml`, and **no `telephony` feature**;
`ro.radio.noril=yes` (the modem is switched off on purpose, although `vendor.ril-daemon`
runs); smallest width 360 dp (phone-sized). The image's entrypoint passes `qemu=1`, but
`ro.kernel.qemu` and `ro.boot.qemu` stay empty. Play Store and Google Play services are
installed. So redroid's Android 15, like Waydroid, has the phone device type but no
modem. Next: M1-03 with a phone screen, then M1-04 per the table in `phases/m1.md`.

**A-24 (in progress, M1-03): variant A seen as a phone.** 2026-11-27, reference laptop.

- The Android 15 Google apps package did not work as built: it pairs Google Play services
  22.21.16 (from 2022; the same `GmsCore.apk`, 119,003,080 bytes, as in the Android 14
  package of A-04) with an Android 15 Services Framework (`15-12154782`), which registers
  its settings provider only as `com.google.android.gms.gservices.provider.do.not.use`.
  Play services then crashed in a loop with "Failed to find provider
  com.google.android.gsf.gservices". For the test, `tests/m1/gsf14-layer.sh` replaced
  the Services Framework with the one from the Android 14 package (MD5-checked), giving
  image `verone-m1/gapps15-gsf14:test`. Google's setup wizard still crashed twice on
  "WifiService: Permission denied" (as in A-15), then the home screen appeared with
  `device_provisioned=1`.
- Variant A: that image, fresh data, phone screen 1080x2400 at 420 dpi (411 dp), the
  image's own device type (`default`) and **no `telephony` feature**. The owner signed in
  to the Play Store with a throwaway Google account; no device registration was asked for.
- Result: **phone.** WhatsApp's Play Store page shows a plain "Install" button, no
  "Install on tablet" and no "Optimized for tablets"; the Play Store shows its phone
  layout. Screenshot: `tests/m1/results/m1-03-A-whatsapp.png`.
- Reading: a modem is not needed for Google Play to treat the system as a phone. Next,
  M1-04 checks whether the screen at first contact decides (Waydroid was first seen
  full-screen).

**A-24 pass (M1-04).** 2026-11-27, same image and throwaway account as M1-03, each
phone with fresh data.

| Test | Screen when Google first met the phone | Modem | Google Play on WhatsApp's page |
|---|---|---|---|
| A (M1-03) | 1080x2400 at 420 dpi, 411 dp | none | **phone**: plain "Install" |
| B | 1366x768 at 160 dpi, 768 dp | none | **tablet**: "Install on tablet. More devices available." and the "Optimized for tablets" badge |
| B restarted with its data, now 1080x2400 at 420 dpi | (first met at 768 dp) | none | "Install **on phone**. More devices available."; the "Optimized for tablets" badge stays |

Screenshots: `tests/m1/results/m1-04-B-whatsapp.png` and
`m1-04-B-then-phone-screen.png`. Reading: **the screen size decides** whether Google Play
treats the system as a phone (under 600 dp) or a tablet, and it follows the current
screen; a modem is not needed. Why the tablet badge stays after the change is not known:
possibly because the account now also holds a tablet. Not fully explained either: in the
Waydroid trial (A-19) the label stayed "tablet" after the window was made phone-shaped;
there the size was changed inside Android with `wm` commands, not by the system's screen
size, on a different Android and Google apps version. Consequence for M2 and M4: Verone
sets a phone-sized screen when the phone starts, as the container engine does today, and
never changes it later with `wm` overrides.

**A-25 pass (M1-05, M1-06).** 2026-11-27, reference laptop, plain Android 15 image
(no Google apps), phone screen 1080x2400 at 420 dpi, GPU drawing on the Intel chip, sound
left out. `tests/m1/lag.sh`: 30 s of scripted scrolling in Settings while the window
(scrcpy 5.0.1, display only) shows the phone. Raw data: `tests/m1/results/lag.tsv`.

| Phone screen | Picture sent to the window | Android drew (30 s) | Frame time, median | Window frames/s while scrolling (median, best) | Phone container CPU | scrcpy CPU |
|---|---|---|---|---|---|---|
| 30 Hz (redroid default, as Verone 0.1.0) | full 1080x2400 | 899 | 9 ms | 26, 32 | 184% | 17% |
| 30 Hz | 576x1280 | 863 | 7 ms | 28, 32 | 117% | 8% |
| 30 Hz | 360x800 | 897 | 6 ms | 30, 31 | 87% | 6% |
| 60 Hz (`androidboot.redroid_fps=60`) | full 1080x2400 | 1792 | 10 ms | 16, 23 | 189% | 13% |
| **60 Hz** | **360x800** | 1764 | 6 ms | **42, 61** | 127% | 9% |

- **Android's own drawing is fast:** 6 to 10 ms per frame, almost no slow frames.
- **The phone's screen ran at 30 Hz** (`ro.boot.redroid_fps=30`, redroid's default; Verone
  0.1.0 never set it), which capped everything at about 30 frames per second.
- **The phone compresses every frame in software** (`google.h264.encoder`). At full size
  and 60 Hz it cannot keep up (16 frames per second in the window, nearly two cores).
- **60 Hz with a picture sized to the window** gave 42 frames per second (median, up to
  61). The owner rated it **4 of 5, "nearly like a phone"**. The owner's earlier verdict
  on Verone 0.1.0 (30 Hz, full picture), "everything lagging", is the baseline.
- Not tried, with reasons: hardware decoding on the computer (the window program used only
  6 to 17% of one core, so decoding is not the limit); software drawing in the phone
  (measured in A-08).
- Still missing for a steady 60: compression in hardware. The Intel chip supports H.264
  encoding (`vainfo` on `/dev/dri/renderD128`: `VAProfileH264Main: VAEntrypointEncSlice`),
  but the redroid image has no encoder that uses it; or no compression at all, by handing
  frames straight to the window.
- M1-08, 2026-11-28, real Verone phones (Android 14 image, Verone built from branch
  `m1/two-answers`, GPU on the Intel chip, 60 Hz): at Verone's default 720x1280 the
  window ran at a median of 56 frames per second (best 61) with the full picture, 54
  with a 1024-pixel limit and 59 with 800; at 1080x2400 it ran at 53 with a 1280-pixel
  limit and **59 (best 61) with 1024**. Verone now starts phones at 60 Hz and
  `verone open` limits the picture to 1024 pixels unless the user chooses a size. The
  owner tried it with `verone open` on 2026-11-28 and confirmed: "Yes, smoother".
- Method notes: the first baseline run is invalid. Scripted swipes plus the window's own
  mouse input crashed Android 15's input dispatcher (`addPointers - overlap with
  incoming pointers`, `system_server` aborted), so the window now runs display-only
  (`--no-control`) during measurements. The graphics allocator
  (`android.hardware.graphics.allocator@2.0`) crashed 7 times during start-up with SIGFPE
  on the Intel GPU path, never during a measurement. On Android 15, scrcpy's sound capture
  failed ("Could not read audio: -4"); sound is A-10.

**A-26 (in progress, M2-01): build machine.** 2026-11-29. Google Cloud, owner's free
trial (project "My First Project", trial billing account), instance `verone-build` in
`asia-south1-a` (Mumbai): `e2-highmem-8`, 8 cores (Intel Xeon 2.20 GHz), 62 GiB memory,
500 GB `pd-balanced` disk (484 GB usable), Ubuntu 24.04.5 LTS. Login only with the key
`~/.ssh/verone_build` on the owner's laptop, user `verone`; password login is off
(`passwordauthentication no`). On the first day all 36 logins came from the owner's
laptop; no failed attempts. Google's default firewall allows SSH (22) and remote desktop
(3389) from anywhere and ICMP; only SSH listens. Installed: the LineageOS build tools for
Ubuntu (356 packages), `repo` launcher 2.71, git 2.43 with git-lfs 3.4, ccache 4.9 (50 GB).
The Google Cloud command-line tool 594.0.1 is on the owner's laptop in `~/google-cloud-sdk`
(usage reporting off), signed in by the owner. Note: an install run over SSH hung when the
connection dropped; long jobs now run on the machine with `nohup` and a log file.

**A-26 (in progress, M2-02): source and patches.** 2026-11-29, build machine.
LineageOS `lineage-23.2` (Android 16) synced shallowly (`repo init --depth=1`) with
redroid's components for Android 16 (`device_redroid` branch `redroid-16.0.0`,
`device_redroid-prebuilts`, `redroid-c2`, `redroid-omx`, `vendor_redroid`; local
manifest in `tests/m2/sync-lineage-redroid.sh`). 151 GB on disk.

- Lessons: Google's AOSP server answered "429 too many requests" to 16 parallel
  fetches; `repo` then fell back to full-history fetches (the Rust and Clang prebuilts
  grew to 71 and 55 GB instead of about 1 to 2 GB). Interrupting fetches left 11
  projects that could not be checked out; they had to be deleted and fetched again
  (`tests/m2/repair-projects.sh`). What works: `-j2`, `--retry-fetches=5`, and a
  success check on `repo sync`'s exit status. The first script wrongly reported success
  because it only checked that `build/envsetup.sh` existed.
- redroid's `android-16.0.0_r2` patches on LineageOS 23.2, applied with `git am --3way`:
  **18 of 22 apply**. Not applying, because LineageOS changed the same code:
  `packages/modules/Connectivity` 0001 (fix booting) and 0002 (ignore
  nativeSynchronizeKernelRCU error), `system/bpf` 0001 (fix booting), `system/core`
  0001 (fix booting). These are ported by hand in M2-03.

**A-26 (in progress, M2-03): first build.** 2026-11-29 to 2026-11-30, build machine.
Product `lineage_verone_x86_64-bp4a-userdebug` (`phone/`), built with `phone/build.sh`.
**It builds:** a 1.5 GB container image (`verone-phone-lineage-23.2.tar.lz4`,
1,584,774,455 bytes, SHA-256 `7be8fe1e…703e5c`).

- Three runs, 16 h 20 min of building in all on 8 cores: run 1 stopped at 79% after
  13 h 51 min; run 2 was stopped after 59 min to apply a fix; run 3 finished in 88 min.
  Later runs reuse earlier work, so a rebuild after a small change takes about 1 to 2
  hours. Disk after the build: 277 GB used, 208 GB free.
- Fixes needed: lunch needs LineageOS's release name (`bp4a`, from
  `vendor/lineage/vars/aosp_target_release`); Android's build scripts need `set +u`;
  two of redroid's patches do not compile with LineageOS 23.2's newer clang, because
  code they switch off or bring back has variables set but not used: `system/netd`
  (fix booting) and `frameworks/av` ("bring back OMX": SoftAVCDec, SoftAVCEnc, SoftHEVC,
  SoftMPEG2). Both fixes are in `phone/patches/lineage-23.2/`. The build now runs with
  `m -k`, so one run shows every error.
- Copying the image to the laptop ran at well under 1 MB/s and stalled once; `rsync
  --partial` with retries resumes it.

**A-26 (fail, M2-04 first boot): the phone stopped, and its shutdown stopped the laptop.**
2026-11-30, reference laptop, `verone-phone:16-m2` with 1080x2400 at 420 dpi, 60 Hz.

- Why the phone stopped: Android 16 sets up its process groups (cgroups) in one pass and
  gives up at the first failure. On a host that uses only cgroup v2 (Arch), mounting
  the old v1 `blkio` controller fails ("Failed to setup blkio cgroup ... Operation not
  permitted"), so `/sys/fs/cgroup/system` (new in Android 16's system/app split) is
  never made. No service can start, `apexd-bootstrap` fails, and init reboots with
  `reboot,bootloader,bootstrap-apexd-failed`. Android 15 survived the same blkio
  failure because it did not need `/sys/fs/cgroup/system`. Fix for the build: a vendor
  `cgroups.json` that marks the v1 controllers optional (a later file replaces an
  earlier entry of the same name, `libprocessgroup/util/util.cpp`).
- Why the laptop stopped: during that reboot Android's init wrote `e` to
  `/proc/sysrq-trigger` (`init/reboot.cpp`; kernel log: `sysrq: Terminate All Tasks`).
  The phone container is privileged and Android mounts its own `/proc`, so this reached
  the **host kernel**: every process on the laptop got SIGTERM (NetworkManager, D-Bus,
  the desktop session). The owner had to restart the laptop from a text console.
- The same init can also write `u` (remount every disk read-only), `c` (crash the
  kernel) and `i` (kill all) there, and its start-up files write host-wide kernel
  settings: `kernel.sysrq`, `kernel.modprobe` (emptied, which stops the host loading
  modules on demand; a likely reason `loop` and `dm_mod` had to be loaded by hand in
  A-31), `kernel.panic_on_oops=1`, `hung_task_panic` (llkd), and `/sys/power/state`.
  This is redroid's design, so Verone 0.1.0's phones have the same exposure.
- Fix for the build (M2): in first-stage init, right after Android mounts `/proc`,
  hide `/proc/sysrq-trigger` behind `/dev/null` and make `/proc/sys` read-only except
  `/proc/sys/net` (per network namespace). Writes then fail harmlessly inside the phone.
  Longer term (M4 or later): an unprivileged container, so the host kernel is out of
  the phone's reach by default (D-021).

**A-26 (fail, M2-04 second boot): the protection held, but shutdown hit the host's disk.**
2026-11-30 14:29, same laptop, image with the protection and optional v1 cgroups.

- The protection worked: `write /proc/sys/kernel/sysrq 0` and the `modprobe` write failed
  with "Read-only file system", and the kernel log has no sysrq line.
- Android got one step further and stopped on cgroup v2: Docker has already mounted it
  for the container, so Android's own mount fails ("Device or resource busy") and the
  setup gives up again. Fix: the vendor `cgroups.json` also marks `Cgroups2` optional.
- The failed boot ran Android's shutdown again. Unmounting `/data` failed, so init called
  `EXT4_IOC_SHUTDOWN` on the filesystem under it. The phone's `/data` was a folder on the
  laptop's `/home` partition, so **the whole `/home` partition was shut down** (kernel:
  `EXT4-fs (nvme0n1p3): shut down requested`); Chrome and the desktop failed and the owner
  restarted the laptop. The 12:52 boot did the same. The shutdown flushes first, and
  `/home` mounted cleanly afterwards. The same shutdown code can also `swapoff` and reset
  `zram0` (the laptop's swap). Fix for the build: `DoReboot` flushes and goes straight to
  the final reboot call, which in a container only ends the container
  (`phone/patches/lineage-23.2/system/core/0003`).
- Defence in depth for M2-07: each phone's `/data` on its own filesystem (an image file
  mounted through a loop device), so nothing the phone does to its filesystem can reach
  the host's partitions. Tests from now on use that.

**A-26 (progress, M2-04): Verone Phone runs on the laptop.** 2026-11-30. After 14 more
fixes (all in `phone/`, each recorded in its commit), the build boots on the build
machine in 8 to 11 s (software graphics) and on the owner's laptop in 13 to 32 s with
the Intel GPU (Mesa, OpenGL ES 3.2), with the host's kernel settings unchanged before and
after every boot (`tests/m2/host-check.sh`). Test boots now run on the build machine first
(`tests/m2/vm-boot.sh`), so a failing build is never copied to the laptop.

- What the fixes were about: cgroup v2 hosts; device nodes Android needs before ueventd
  has walked the host's `/sys`; BPF on a host kernel that already has BPF programs and
  keeps unprivileged BPF off (netbpfload accepts both, netd gets `CAP_BPF`); memfd on
  kernels without ashmem, also inside WebView's sandbox; the shader-cache priming crash
  with software graphics; LineageOS's non-debuggable userdebug and adbd without a TCP
  port; the container's strict reverse-path filter, which dropped every incoming packet;
  secure screens (passwords) black in the window; lockdown crashing on the missing USB
  port manager.
- Host needs, besides `loop` and `dm_mod` (A-31): the legacy iptables tables and the
  `xt_*` modules Android's firewall uses (`MARK` is required for incoming connections).
  The owner's list is `/etc/modules-load.d/verone.conf`. Also: an Arch kernel update
  removes the running kernel's modules until the next restart, so nothing new loads.
- The owner's check (2026-11-30): setup screens, home screen and lock screen password
  work; "it seems smooth". Not working yet: YouTube video in the browser (the web
  renderer dies without a message; to investigate), apps built only for ARM (A-32), and
  everything that needs Google (M3). LineageOS's browser crashes once when opening its
  menu (its own bug).

**A-26 (progress, M2-04): 64-bit-only build, agent's own test on the laptop.** 2026-11-30
evening. The product now inherits redroid's `redroid_x86_64_only` (owner's decision): the
32-bit side had failed twice on x86 (WebView's 32-bit renderer stopped by its own seccomp
filter on syscall 373; `dex2oat32` hung in `futex_time32`). Results, fresh data disk:

- Boots in 13 s; `zygote64`; WebView `x86_64`; the host's kernel settings unchanged.
- Works: home screen; all 13 launcher apps open without a crash (Calculator, Contacts,
  Clock, Files, Messaging, Settings, Camera, AudioFX, Calendar, Gallery, Jelly, Recorder,
  Twelve); web pages render (example.com, google.com) without renderer crashes; lockdown
  no longer crashes system_server; the lock screen password shows in the window.
- Sound in the window works. It seemed missing because the media volume for the window's
  output (remote submix) started at 5 of 15, which is -33 dB there; at 15 of 15 the
  gain is 0 dB and the owner hears it well. Android keeps volume per output device, so
  `cmd audio set-volume 3 15` while the window is connected sets the window's volume.
  The build now starts at 12 of 15 (`ro.config.media_vol_default`). Not working yet: the clock used
  UTC until `persist.sys.timezone` was set (Verone must pass the host's time zone);
  the phone still lists `arm64-v8a` (native bridge from redroid's BoardConfig) without a
  translator (A-32); no dialer without a modem (A-27).
- Load: about 1.1 GB of memory at idle, 2.6 GB with the browser and a video page open;
  `media.swcodec` (software H.264 for the window) is the main CPU user while the screen
  changes (A-25, M2-08).
- Repeated automated loads of YouTube made Google show a reCAPTCHA for the owner's
  network. Agents must not automate page loads on Google sites; video tests are the
  owner's, by hand.

**A-26 (progress, M2-09): what the phone takes from the host; first boot without host
rights.** 2026-12-07, owner's laptop (kernel 7.3.6-arch1-2), release build without Google,
fresh data disks.

- Today (Docker `--privileged`): Android uses its own binder instance (binderfs), the GPU
  render node `/dev/dri/renderD128`, `/dev/dma_heap/system` (root-only on the host,
  `0600`), `/dev/fuse` (shared storage), `/dev/kmsg` and `/dev/device-mapper`; it mounts
  36 system modules (APEX, ext4 payloads) through the host's loop devices (72 mounts, 128
  loop nodes visible), plus `cgroup2`, `bpf`, `tracefs`, `debugfs`, `configfs` and
  `pstore`. Boot 15 s; the host's settings unchanged.
- The laptop offers: unprivileged user namespaces (on); binder and FUSE in the kernel; BPF
  only for real root (`kernel.unprivileged_bpf_disabled=2`). Docker 29.10.1 has user
  namespaces only daemon-wide (`userns-remap`, which changes every container on the
  computer). Podman 6.2.1 is installed and runs containers without root (rootless,
  `pasta` network, cgroup v2 with cpu, memory and pids delegated). The owner's account has
  65,536 subordinate IDs (`/etc/subuid`), fewer than Android's IDs reach (isolated
  processes use 90000-99999).
- Experiment 1: rootless Podman, every capability inside the phone's user namespace (root
  inside is the owner's own user outside), interface `eth0` (pasta), data in a Podman
  volume. A plain file bound over `/dev/kmsg` keeps init's log. Init's first stage and
  early init run; then `apexd-bootstrap` cannot open `loop-control` (no loop devices in a
  user namespace) or `device-mapper`, activates 0 modules, and init's `reboot_on_failure`
  restarts the phone (exit 129) after 4 s. `ueventd` also stopped with SIGABRT (reason not
  logged).
- Next: modules without loop devices. Plan: unpack each module's ext4 payload into a
  folder when the image is packaged, and patch `apexd` to bind-mount those folders, as it
  did for "flattened" modules up to Android 14; `apexd` keeps running as the service the
  system needs. Expected after that: `ueventd`, the network's BPF programs, cgroups, the ID
  range, `dma_heap` permissions.

**A-26 (progress, M2-09): three walls down, the fourth is BPF.** 2026-12-07, build machine
(Ubuntu 24.04, kernel 7.0.0-1018-gcp, rootless Podman 4.9.3, software drawing), release
build, `tests/m2/rootless-boot.sh`. Each wall below was found from init's log, fixed in the
build and tested again:

1. Modules without loop devices: `system/apex/0001` makes `apexd` bind-mount
   `<partition>/apex-unpacked/<name>` after the usual checks of the `.apex` file (verity
   data against the bundled key, matching manifest); `phone/build.sh` unpacks the 36
   pre-installed payloads into those folders (370 MB; the image grows from 1.3 to 1.5 GB).
   `apexd-bootstrap` now activates its packages and exits 0.
2. `init` aborted because it could not even read `/proc/sys/vm/mmap_rnd_bits` (root-only on
   the host): `system/core/0008` keeps the host's value, as `0002` already did for writes.
3. Binder: init's `mount binder binder /dev/binderfs stats=global` failed with EPERM, because
   `stats=global` needs root on the host; without it binderfs mounts in the user namespace
   (`system/core/0009`). Services also died when init could not raise their priority or
   resource limits (`setpriority`, `setrlimit` need host rights): `system/core/0010` caps
   limits at what the phone has and keeps the default priority. Now binder, `vold`, the key
   store, `aconfigd` and the data setup work.
4. Network rules: `NetBpfLoad` cannot create `/sys/fs/bpf/...` or BPF maps and programs
   (the host allows BPF only to real root, `unprivileged_bpf_disabled=2`), and its service
   restarts the phone on failure. Android 16's network stack needs BPF in about 7 Java
   classes (`BpfNetMaps`, `NetworkStatsService`, `ClatCoordinator`, ...) and 5 native parts
   (`netd`'s `BpfHandler`, the stats library, the DNS helper, ...). Options for the owner:
   run without BPF (tables in memory, fully rootless; no per-app data usage, Data Saver and
   background-data limits do not block) or a short root helper that loads Android's own
   BPF programs for each phone (everything works; Verone needs root at phone start).

Also seen: `ueventd` stops once with SIGABRT early in boot (no message, no tombstone); cgroup
v2 controllers cannot be enabled at the container's root (`Device or resource busy`), as on
the full-rights phone. Each build round took about 7 minutes (incremental, ccache).

**A-26 (progress, M2-09): first complete boot without host rights.** 2026-12-08, build
machine, rootless Podman, same test script (it now also records Android's log). After the
owner chose "no BPF" (D-027):

5. BPF: `packages/modules/Connectivity` 0005-0009. `NetBpfLoad` finds no BPF (a map cannot
   be created and `/sys/fs/bpf` is not a bpffs), sets `bpf.verone_no_bpf=1` and
   `bpf.progs_loaded=1`, and exits 0 without the `mainline_done` marker; `netd`, `BpfMap`
   and `BpfBitmap` (tables in memory), the traffic stats reader (no data) and the DNS helper
   (allow) all key on the missing marker. `netd`, `zygote`, audio, camera and Wi-Fi start.
6. `ueventd` stopped four times (critical, so init restarted the phone): its uevent socket
   asks for `SO_RCVBUFFORCE`, which needs `CAP_NET_ADMIN` on the host; `system/core/0011`
   keeps the smaller buffer the kernel allows. The phone then stays up.
7. `system_server` died at start: `Process.setThreadPriority(-2)` threw `SecurityException`
   (raising a priority needs the host's `CAP_SYS_NICE`); apps that raise a thread's
   priority would crash the same way. `frameworks/base/0003` keeps the priority and logs a
   warning instead (only "no such thread" and "invalid value" still throw). Result:
   **`sys.boot_completed=1` without host rights.**
8. After boot `system_server` crashed every few seconds (176 times in 14 minutes):
   AlarmManager could not create `CLOCK_REALTIME_ALARM`/`CLOCK_BOOTTIME_ALARM` timers
   (`CAP_WAKE_ALARM` on the host), fell back to a handler path, and that path dereferences a
   null `PendingIntent` (`getAlarmOperationBundle`). `frameworks/base/0004` uses the matching
   ordinary clocks. Built and committed, **not yet tested**: its build was stopped when the
   session ended on 2026-12-08.

Also seen: the Bluetooth app (`com.android.bluetooth`) aborts and restarts (not yet looked
at; check whether the full-rights phone does the same); `odrefresh` cannot label its staging
folder (`Operation not permitted`), so boot classes are not precompiled.

Next session: start the build machine (`gcloud`, see `m2-build-server.md`), run
`phone/build.sh` with `VARIANT=user` (it resumes), boot with `tests/m2/rootless-boot.sh`
and check that `system_server` stays up; then Bluetooth; then the M2-09 check from inside
the phone (sysrq, `/proc/sys/kernel`, `/sys/power`, host disk shutdown must all fail);
then the owner's laptop (larger `/etc/subuid` range, `/dev/dri/renderD128`,
`/dev/dma_heap/system`, and a `nice` limit so threads can keep their priorities).

**A-26 (M2-09 met on the build machine): Verone Phone runs without host rights.**
2026-12-08, build machine (Ubuntu 24.04, kernel 7.0.0-1018-gcp, rootless Podman 4.9.3,
software drawing), release build with the patches up to `frameworks/base/0004`.

- Boot: home screen (`com.android.launcher3`) after 10-14 s, `system_server` up with no
  crash of the system or of apps over several minutes; only the Bluetooth app aborted
  (real-time scheduling refused: `packages/modules/Bluetooth/0001`, building).
  Screenshot: `tests/m2/results/m2-09-home-rootless.png`.
- The phone's root is the build machine's own user: `uid_map` inside the phone is
  `0 1001 1`, `1 165536 200000`.
- Safety check, `tests/m2/escape-check.sh`, as root inside the phone through **fresh** proc
  and sysfs mounts (the phone's stand-ins for `/proc/sysrq-trigger` and `/sys/power/state`
  are not a protection, since the phone's root could unmount them): the sysrq trigger,
  `kernel.sysrq`, `kernel.modprobe`, `kernel.core_pattern`, `vm.swappiness`,
  `vm.overcommit_memory`, `/sys/power/state` and `/sys/power/wake_lock` all refused with
  "Permission denied"; `EXT4_IOC_SHUTDOWN` on the phone's data folder refused with EPERM
  (probed with an invalid flag, so nothing would have happened even if allowed); no host
  disk is visible in the phone; the host's settings unchanged; nothing in the host's
  kernel log; the phone still running afterwards.
- What the phone needs (rootless Podman), tested by booting without `--privileged`:
  `--cap-add=ALL` (inside its own user namespace only), `--security-opt unmask=ALL` (so
  Android can mount its own proc and sysfs), `--device /dev/fuse` (plus
  `/dev/dri/renderD128` where there is a GPU), `--network pasta:-I,eth0`, a Podman volume
  for `/data`. Podman's default seccomp filter can stay on: no `SIGSYS`, and the same
  refusals as without it. `tests/m2/rootless-boot.sh MODE=minimal`.
- What the computer needs: 100,000 or more subordinate IDs for the user (Android's
  isolated processes use 90000-99999; the build machine now has 200,000); binder in the
  kernel; and **linger** for the user (`loginctl enable-linger`). Without linger the system
  stops the user's containers when their last session ends: every service in the phone
  got SIGTERM and init restarted the phone (`reboot,vold-failed`) at the moment the SSH
  session closed.
- Known costs without host rights: threads keep the default priority (raising one needs
  `CAP_SYS_NICE` or an `RLIMIT_NICE` on the host; Android logs a warning each time);
  real-time scheduling is refused (audio and Bluetooth threads run at normal priority);
  `odrefresh` cannot label its staging folder, so boot classes are not precompiled; no BPF
  (D-027).
- Patches for M2-09: `system/apex/0001`, `system/core/0008`-`0011`,
  `frameworks/base/0003`-`0004`, `packages/modules/Connectivity/0005`-`0009`,
  `packages/modules/Bluetooth/0001`, and the APEX unpacking step in `phone/build.sh`.

Still open for M2-09: the same on the owner's laptop (Arch, GPU), and the Bluetooth fix.

**A-26 (M2-09 met on the owner's laptop too).** 2026-12-08, owner's laptop (Arch, kernel
7.3.7-arch1-1, rootless Podman 6.2.1, Intel HD Graphics 530), the final M2-09 image
(SHA-256 checked after the copy), `MODE=minimal` with Podman's default seccomp filter and
`/dev/dri/renderD128`.

- Bluetooth: after `packages/modules/Bluetooth/0001` (real-time priority) it still stopped
  in its timers: `osi/src/alarm.cc` asks for a SCHED_FIFO timer thread (`0002`: retry with
  a normal-priority thread) and `gd/os/linux_generic/alarm.cc` and `repeating_alarm.cc`
  use `CLOCK_BOOTTIME_ALARM` (`0003`: `CLOCK_BOOTTIME` on EPERM). On the build machine the
  Bluetooth process then runs, and the phone shows no crash of any kind over two minutes.
- The owner widened their subordinate IDs (`alice:100000:200000` in `/etc/subuid` and
  `/etc/subgid`, then `podman system migrate`); linger was already on.
- Boot to `sys.boot_completed=1` in 31 s; the launcher in front; SurfaceFlinger draws with
  the laptop's GPU ("Mesa Intel(R) HD Graphics 530 (SKL GT2), OpenGL ES 3.2").
  Screenshot: `tests/m2/results/m2-09-home-rootless-laptop.png`. No crash of the system or
  of apps; one native crash, the known `allocator@2.0-service` SIGFPE (FPE_INTDIV), which
  the full-rights phone has too (found on 2026-12-09 to restart Android's Java framework at
  every start; fixed, see "The phone restarted itself" below).
- `tests/m2/escape-check.sh`: the phone's root is the owner's user (`0 1000 1`); the
  sysrq trigger and the five host settings refused ("Permission denied"); power state and
  wake lock refused (read-only `/sys`); `EXT4_IOC_SHUTDOWN` on the owner's `/home` refused
  (EPERM, invalid flag, so harmless either way); the laptop's settings unchanged; the
  phone still running.

M2-09 is met: Verone Phone boots to its home screen without `--privileged`, and the host's
kernel refuses every path that reached the laptop on 2026-11-30, on both test computers.
What Verone itself must do with this (run phones this way, set up the IDs and linger) is
M2-07's.

**A-26 (M2-09, four failures found by M3-04).** 2026-12-08 and 09, owner's laptop and
build machine. The first fresh phone without host rights with Google's apps on it (M3-04)
lost Android's system process 18 times in its first minutes and never recovered. Two
causes:

- **Network stack.** Once Google Play services is online, the network stack's data-stall
  check (`TcpSocketTracker`, on by default through `ignore_tcp_info_for_blocked_uids`)
  asks for each app's sockets whether that app's networking is blocked, which reads the
  BPF configuration map. Without BPF (D-027) the maps are kept in each process's memory,
  so outside `system_server` they are empty: `BpfNetMapsUtils.getUidNetworkingBlockedReasons`
  got no entry (`NullPointerException`), the network stack's process died, and
  `system_server` stops on purpose when that happens ("Lost network stack"). Fix,
  `packages/modules/Connectivity/0010`: a missing entry reads as zero, as the kernel's
  array map would give. Nothing is blocked, which is also what happens without BPF.
- **No recovery after any restart of the system process.** apexd is started on demand;
  when it starts again it rebuilds its list of active APEXes from `/proc/mounts` and only
  understands loop and device-mapper mounts, not the bind mounts of the unpacked APEXes
  (M2-09): "Can't resolve /dev/block/overlay", 0 packages restored. The restarted
  `system_server` then finds no permission controller ("There must be exactly one
  permissions manager; found []") and stops again, in a loop until the phone itself is
  restarted. Reproduced on the build machine without Google's apps by stopping
  `system_server` once: 28 crashes in two minutes. Fix, `system/apex/0002`: such a mount
  is traced back to its pre-installed file, as apexd recorded it at boot. With it: 36
  packages restored, the system process back within 10 s, no further crash.

The same phone then showed nothing in Verone's window (scrcpy: "Could not create default
video encoder for h264"):

- **No media codecs.** Without host rights the phone has neither a dma-buf heap nor ION
  (on the laptop `/dev/dma_heap/system` belongs to root alone), and redroid then leaves
  Codec2 off (`redroid.c2.sh`). The 64-bit phone has no OMX codecs, so it had no codecs
  at all: no screen for the window, and no video in apps. Giving Codec2 gralloc buffers
  for its linear memory instead (pool `BLOB`) crashed redroid's prebuilt `gralloc.gbm.so`
  with the known SIGFPE: `gralloc_gbm_bo_create` divides by the bytes per pixel, which it
  has as zero for that format (the SIGFPE at boot is the same division). Fix,
  `frameworks/av/0002`: Codec2's linear buffers use shared memory (memfd) when neither
  device is usable, since the software codecs only map them; `hardware/redroid/c2/0001`:
  Codec2 is on for every phone. Result on the owner's laptop, 2026-12-09, laptop
  settings unchanged: scrcpy records the screen in H.264 at 1080×2400 (the codec process
  holds its buffers as `memfd:c2-linear`), and a clip recorded in the phone plays in its
  gallery app (`c2.android.avc.decoder`).

Once set up (2026-12-09), the same phone's apps had no internet, and the Play Store
showed an error:

- **No network for apps.** On LineageOS 23.2 the default network's own routing rule
  admits system processes only. Apps reach it through per-app rules: LineageOS's network
  firewall (which can cut single apps off) adds one rule for all of them, for UIDs 0 to
  2147483647. The phone's user namespace maps only UIDs 0-200000 (`uid_map`: `0 1000 1`,
  `1 100000 200000`), and the kernel refuses a rule whose UID range names a UID the
  namespace does not map (`EINVAL`): "failed to add users on interface eth0 of netId 100"
  at every start. Only system processes and Google Play services (which has a rule for
  its own UID) could connect. Fix, `system/netd/0003`: netd's rules name only the UIDs
  that the namespace maps from 0 (read from `/proc/self/uid_map`), and a rule for none
  of them is left out; without a user namespace nothing changes. Result on the owner's
  laptop: with the same rules added by hand, the Play Store worked and the owner's checks
  passed; with the fix, netd adds them by itself (`uidrange 0-200000`), and the phone's
  shell gets "204 No Content" from Google's connectivity check
  (`tests/m3/first-run.sh report`), against "Network is unreachable" with them removed.

M2-09's tests missed all four: no app held connections while the data-stall check ran,
nothing made the system process restart, no test used a codec, and none used the network
from an app or the shell. M2-09 now takes 20 changes to Android plus the APEX unpacking
step.

Also seen (2026-12-09), for M2-07: `podman stop` does not stop the phone. Android's init
listens for the stop signal only when it lacks `CAP_SYS_BOOT`, and inside its own user
namespace it has it (`--cap-add=ALL`), so the signal is ignored and Podman kills the
phone after its timeout. Android's own Power off (the power menu) ends it cleanly within
a second (exit 130). Verone must stop phones through Android's shutdown.

Also seen (2026-12-09), for M2-07: **the phone has no IPv6**, while the laptop has. Podman
starts pasta with `--config-net`, so pasta sets the phone's addresses itself and, by
design, answers no router solicitations (pasta's `conf.c`: `if (c->pasta_conf_ns)
c->no_ra = 1;`). Android clears the interface's addresses when its network setup starts,
keeps IPv4 from redroid's static configuration (which also fixes the DNS server at
8.8.8.8) and waits for a router advertisement that never comes: 11 solicitations, 0
advertisements. A phone on the same Wi-Fi gets IPv6 and the network's DNS. For M2-07:
attach pasta without `--config-net`, so that Android configures the phone as on Wi-Fi.

**The phone restarted itself (M3-04, 2026-12-09); the start-up crash was the same bug.**
About 30 minutes into the owner's checks, Android's whole Java framework restarted: the
graphics allocator (`allocator@2.0-service`) died of SIGFPE, and init's restart chain
took SurfaceFlinger, zygote, `system_server`, netd and the media services with it, which
also ended the Play Store's downloads. Cause, from the crash records and the machine code
of redroid's prebuilt `gralloc.gbm.so`: `gralloc_gbm_bo_create` divides the new buffer's
row pitch by the format's bytes per pixel, which gbm_gralloc has only for RGBA, RGBX and
BGRA 8888, RGB 888 and 565, YV12, NV16, NV21, YUY2, RGBA FP16 and RGBA 1010102; every
other format divides by zero. The software video decoders (`media.swcodec`) ask whether
10-bit `YCBCR_P010` is supported, and with mapper 2.0 `AHardwareBuffer_isSupported`
answers by allocating a 4×4 test buffer. Every crash record since that morning has that
buffer (4×4, format 54): the "known" SIGFPE at start was this, so every start restarted
the Java framework once, unnoticed, and so did any app that later started such a
decoder. Fix, `hardware/interfaces/0001`: when the loaded gralloc module is gbm_gralloc,
Android's allocator answers "unsupported" for the formats it has no bytes per pixel for;
each of them crashed the allocator before. Result on the owner's laptop: no crash at
start, one start of the system process, and the decoders' question gets "unsupported"
(`Failed to allocate (4 x 4) … format 54 …: 7`). Then the owner installed YouTube from the
Play Store and watched videos in it for three minutes (H.264, `c2.android.avc.decoder`
drawing to the screen): from its start at 12:33 to the final checks at 14:20 the phone
had no restart, no crash record and no new crash file, and the allocator, SurfaceFlinger
and `system_server` kept the processes they started with.

**A-30 and A-32 (M3-01): sources and licences.** 2026-11-30.

| Part | Source | Licence that applies | What Verone may do |
|---|---|---|---|
| Google apps for Android 16 x86-64 | `MindTheGapps-16.0.0-x86_64-20261129_045630.zip` (207,962,094 bytes, SHA-256 `d2158405…b1b99d1b5` as recorded by GitHub), built by GitHub Actions in `DaniTheSillyFem/MindTheGapps-16.0.0-x86_64` (a fork of `MustardChef/MindTheGapps-14.0.0-x86_64`, AGPL-3.0 build scripts). The workflow clones the official `gitlab.com/MindTheGapps/vendor_gapps` branch `baklava` and runs `make gapps_x86_64`; nothing else is added. | The APKs are Google's proprietary software; only the build scripts are open source. Google does not license redistribution. | Fetch on the user's computer after consent, from that release or by running the same build from MindTheGapps' official repository; never host or bundle (D-008). Before use, check that every APK is signed with Google's certificate. |
| ARM translation `libndk_translation` | Google's Android SDK emulator system images (for example `x86_64-35-ext15_r01`), extracted locally; community tools document which build works | Android Software Development Kit License Agreement: use only to develop applications for compatible Android implementations; no redistribution | For the developer preview only (D-025): the user's computer downloads Google's image from Google, extracts the translator locally after consent. The user guide states the licence risk. Reviewed before 1.0. |
| ARM translation `libhoudini` | Intel's, found in ChromeOS recovery images | Proprietary, no public licence for this use | Not used. |
| Google apps from Google's own GSI (`x86_64+GMS`) | Google's Android 16 GSI | Google's GSI terms: for testing apps | Not used (last resort only, after asking the owner). |

**A-30 (M3-02): the Google package is genuine; its old GmsCore needs GSF 14.** 2026-11-30,
owner's laptop. Every APK in `MindTheGapps-16.0.0-x86_64-20261129_045630` has a valid
v2/v3 signature whose content digest matches (`tests/m3/apk-certs.py`). Signers: Google's
well-known certificate `f0fd6c5b…2d60db83` (Play Store, Google app, setup wizard, sync
adapters, Exchange (v1), feedback, partner setup); GmsCore and GSF a newer key
`7ce83c1b…c2905053` with a signed rotation proof from `f0fd6c5b…`; Wellbeing,
GoogleRestore and AndroidAutoStub their own Google-named keys (valid, not linked to a
known key); MindTheGapps' four overlays AOSP's public test key (expected). The package
still pairs **GmsCore 22.21.16 (2022)** with GSF 16, which no longer serves
`com.google.android.gsf.gservices`: Google's setup wizard and GmsCore crashed in a loop.
With GSF 14 from the A-04 package (`MindTheGapps-14.0.0-x86_64-20240226`, same rotated
Google key) the loop is gone (M1's fix, `tests/m1/gsf14-layer.sh`).

**A-28 and A-24 (M3-02, progress): Google works on Verone Phone 16.** Same day. The owner
went through Google's setup wizard and signed in with the throwaway account; the Play
Store (updated itself to 54.4.11) installed **WhatsApp 2.26.46.82 as its native x86-64
split** (`config.x86_64`: no ARM translation needed for it), and the owner logged in to
WhatsApp. First, WhatsApp's country and number fields stayed disabled while the Play
Store's update of Google Play services had failed ("Can't install Google Play
services"); after the owner chose "Try again" it worked. GmsCore is still 22.21.16 with
downloaded modules, and the Play Store offers "Update Google Play services". Still to
check: the Play Store page's wording (phone or tablet), Chrome and Gmail. Privacy:
screenshots that show the owner's own pages or accounts are not kept in the repository.

**A-28 (M3-02): current Google Play services on Verone Phone 16.** 2026-11-30 evening.
The Play Store's update of Google Play services to 26.45.31 kept failing with
`INSTALL_FAILED_CONFLICTING_PROVIDER: provider name com.google.settings … is already
used`: newer GmsCore serves `com.google.settings` itself, and GSF 14 (the workaround
for the old GmsCore) still declares it. Route that worked, all on the owner's laptop:

1. Boot with MindTheGapps 16 plus GSF 14; the owner signs in.
2. While the Play Store downloads the update, keep hard links to every file in
   `/data/app/vmdl*.tmp/` (base APK, `config.en`, `config.xxhdpi` and eight
   `*Dynamite_installtime`-style splits). All eleven verify; signer `5f239127…9dfb5402`
   with a signed rotation chain `f0fd6c5b…` (Google) → `7ce83c1b…` → `5f239127…`.
3. Restart the same data with GSF 16 (the APK needs a new modification time: both GSF
   files carry the zip date 2009-01-01, so Android's package cache kept parsing GSF 14),
   and `adb install-multiple` the eleven files.
4. Result after a restart: GmsCore 26.45.31, GSF 16, the Google account still signed in,
   no crashes.

M3-04 must turn this into a cleaner first-run flow for M4. Google Pay refuses the
device ("does not meet required security standards"): Play Integrity, expected under
D-005; payment and banking apps go into the user guide's "not supported" list.

Owner's check after the update (2026-11-30, 21:30): "almost everything working"; Instagram
runs smoothly. Open: **WhatsApp registration** on the owner's real number hung on the
"use your other phone to confirm moving WhatsApp" code screen: tapping a code box shows no
keyboard, and Back did nothing until the app was force-stopped (nothing was moved). Focus
was on WhatsApp's window on display 0; scrcpy's mirror (display 2) holds no windows; no
ANR. To try next: WhatsApp's "link as companion device" (QR code, keeps the real phone's
account), and WhatsApp's own logs. Moving a real number off the owner's phone must be
avoided in tests.

**A-28 (M3-05, progress): Verone Phone release build.** 2026-12-01. `VARIANT=user`, signed
inline with Verone's own keys (`phone/make-release-keys.sh`; twelve keys, backed up on
the owner's laptop, never in Git). Fixes needed: sepolicy's `keys.conf` needs
`testkey` (a Verone key of that name); Android 16's **trade-in mode** limits adb to
`tradeinmode` commands on release builds until setup is finished, which would leave the
window black during setup (`ro.verone.no_trade_in_mode`, frameworks/base 0002); release
builds switch adb off by default (`persist.sys.usb.config=adb`; still `ro.adb.secure=1`,
only registered keys). It boots in 11 to 19 s **without `qemu=1`**, with
`ro.build.type=user`, `ro.build.tags=release-keys`, `ro.debuggable=0`. With the
eleven GmsCore 26.45.31 files from M3-02 installed before first use, the GSF 14 detour is
not needed (`tests/m3/release-google-phone.sh`).

Observation (2026-12-01): after the release phone was switched off from its power menu
(`shutdown,userrequested`, ending cleanly through Verone's shutdown path, exit 130), **no
loop device on the laptop was attached any more**, including the idle ones that backed
the other (stopped) test phones' data disks; the disk image files were intact. Likely
cause to verify: Android's `apexd` in a starting phone frees loop devices it sees as
unused, and loop devices are shared with the host. A host-reaching effect for M2-09; until
then Verone must attach a phone's data disk at every start (M2-07).

**A-28 (M3-05 result): Play Integrity fails on the release build too.** 2026-12-01, owner's
laptop, release build with Google signed in. Play Integrity API Checker: basic, device and
strong integrity all **not met** (the test build earlier: `NO_INTEGRITY`). So the build
type, keys and `qemu=1` were not the deciding factors. What remains cannot honestly
change: no hardware-backed keystore (software KeyMint in a container), SELinux disabled
(the host kernel does not run Android's policy), and a device model Google does not
know. Passing would need a faked identity, which D-005 forbids. Consequence for users:
apps that require Play Integrity (Google Pay, many banking apps, some games, ChatGPT's
app login) do not work on Verone; their websites do. ChatGPT's Google login had worked
in an earlier test while GmsCore was still the 2022 version, which probably did not
offer the check at all. The release build stays: it is what users must get anyway.

**A-28 (M3-04, open): a fresh phone gets no Google ID from MindTheGapps' Google Play
services.** 2026-12-08, owner's laptop: release build without host rights (M2-09),
MindTheGapps 16 with GSF 14 and the translator, built and started by
`tests/m3/first-run.sh`. Google Play services 22.21.16 sends its check-in and logs a
failed response 0.1 s later (`CheckinTask:SentRequest`, then
`CheckinTask:ReceivedFailedResponse`), at every retry, so the phone never gets a Google
ID and there is nothing to register: step 4 of M4's "Set up Google" cannot start. The same
phone with the current version (26.45.31, the files kept on 2026-11-30) checked in within
5 s, and its ID appeared at once. The same package did check in on 2026-11-30 (M3-02,
test build with full rights). Not known yet: whether Google's server now refuses the 2022
version, or what else differs. Either way, M4 needs a current Google Play services that
the user's own computer downloads (Verone may not ship it, D-008). Two lessons for the
GSF 16 step, already in `first-run.sh`: its file must be dated after the phone first
parsed GSF 14 (Android's package cache), and Podman reuses an earlier layer with the same
content, and with it the earlier date, so that layer is built with `--no-cache` when it
is needed.

**A-28 and A-30 (D-028): Google's own image holds current Google apps and the
translator.** 2026-12-09, owner's laptop. Google's emulator image with Google Play for
Android 16 QPR2, `x86_64-36.1_r04.zip` (2,001,299,692 bytes), matched the size and SHA-1 in
Google's repository index. `tests/m3/playstore-inspect.py` read it without unpacking it
(its partitions are EROFS):

- `product/priv-app/Phonesky` (Play Store 47.9.30), signed `f0fd6c5b…`, Google's
  well-known certificate.
- `product/priv-app/PrebuiltGmsCore` (Google Play services 25.34.34, 2025, not 2022),
  signed `5f239127…`, the end of the rotation chain that Play's own Google Play services
  updates carry (A-30, M3-02), so Play can keep it current.
- `system_ext/priv-app/GoogleServicesFramework` (GSF 16), signed `7ce83c1b…`.
- 22 `libndk_translation*` files in `system/lib64`: the ARM translator (D-025) as in the
  Google APIs image, so one download gives both.
- No Google setup wizard: only the emulator's own setup apps (`GoogleSdkSetup`,
  `PartnerSetupPrebuilt`, `GoogleOneTimeInitializer`, `GoogleRestorePrebuilt`). The new
  route signs in from the Play Store or Settings instead.

The Google APIs image of the same release carries the same Google Play services version,
but signed with another key (`8fd4a0e7…`, "com_google_android_gms-rotation-2024") and
without the Play Store, so Play could not update it. Not yet tested: whether this Google
Play services gets a Google ID on Verone Phone, which closes the entry above.

**A-25/M2-08 (open, 2026-12-01): video in apps broke with the 64-bit-only switch.** In the
YouTube app on the release build, videos show green horizontal stripes over a smeared
picture (GPU host mode, `ro.hardware.gralloc=gbm`, minigbm) or stay black (guest mode,
`gralloc.redroid`, which logs `C2AllocatorGralloc: lockYCbCr (err=-38)`: YUV locking
not implemented). Cause: `redroid_x86_64_only` sets `REDROID_DISABLE_OMX := true` and
`ro.boot.use_redroid_c2=1`, so decoding moves from OMX (with redroid's SoftwareRenderer
workaround, which worked on the 32+64-bit build) to Codec2 (`c2.android.*`) writing YUV
into gralloc buffers. In host mode the decoder and Mesa likely disagree on the YUV
layout (stride or plane offsets). Options: fix the Codec2 path with minigbm (the right
long-term fix, with hardware decoding later, M2-08), or bring OMX back in the 64-bit
build. Also seen: `gpu_config.sh` sets `ro.boot.redroid_fps 30` in host mode (ignored
when Verone passes 60).

**Fixed (2026-12-01): video in apps.** The green stripes came from redroid's prebuilt
`gralloc.gbm.so` (gbm_gralloc, MIT): for YV12 buffers it reports the image width as the
luma pitch instead of the buffer's real stride, so Codec2's software decoders write rows
shifted. Root cause and a three-point binary fix: redroid-doc #942 (by fogelmanjg; source
fix proposed as remote-android/gbm_gralloc#2). All original bytes and their context
matched Verone Phone's file (`f06f7b2e…b731621`); patched (`10015fc8…6699ea`) in the
running phone, the owner confirmed YouTube plays correctly. `phone/fix-gralloc-gbm-yv12.py`
now applies it in every build (idempotent, refuses any other file). Not fixed: the black
picture with software drawing (`gralloc.redroid` has no `lock_ycbcr`); Verone uses the
GPU path.

**A-32 (M3-03, progress): ARM translation installed.** 2026-12-01, owner's laptop.
`x86_64-35-ext15_r01.zip` from dl.google.com, SHA-1 `47bd387a…2fdb` as listed in
Google's own `sys-img2-*.xml`; the 82 translator files extracted with
fogelmanjg/redroid-ndk-translation's `extract.py` (kept as `tests/m3/vendor/ndk-extract.py`,
read before use) in a throwaway Alpine container; `libndk_translation.so` SHA-256
`504b0c8a…264a5d`, 3,893,208 bytes, the build that tool's catalog lists as working
(id `ndk-api35-fa529513`, MD5 prefix). Layer: `tests/m3/arm-layer.sh`, with
`ro.dalvik.vm.native.bridge=libndk_translation.so` in `/vendor/build.prop` (the build had
redroid's `libnb.so` without a translator). zygote64 starts with
`-XX:NativeBridge=libndk_translation.so`; only arm64 apps are possible (64-bit-only phone).

**A-32 (M3-03, open): the translator crashes on Verone Phone, works on redroid 15.**
2026-12-01. On the owner's laptop every ARM-only app (the owner's Flutter app, Free
Fire) crashes about a second after start: SIGSEGV reading `0x2fa1`, in translated code
(`/memfd:exec`), right after `berberis: Initialized Berberis (aarch64)`. The same happens
with the translator from Google's Android 16 image (`x86_64-36-ext19_r01.zip`, SHA-1
`68739f41…776f` as listed by Google; `libndk_translation.so` `fbadc774…9776d`, 5,403,704
bytes, not in the community catalog), so it is not a version mismatch. On the build
machine (`tests/m3/arm-compare-redroid15.sh`) redroid's own Android 15 with the ext15
translator **runs the owner's Flutter app to its sign-in screen**; Verone Phone 16 on
the same machine crashes the same way with or without `qemu=1`
(`tests/m3/arm-compare-verone.sh`). The tombstone shows the guest `linker64` running and
the text "linker … config" next to the guest state, with `0x2fa1` stored where a pointer
is expected: the ARM linker reads something at start that differs on Verone Phone.

**Cause (found 2026-12-01, build machine).** The guest linker's symbols name the crashing
function: `bionic_trace_begin` (for the `ScopedTrace("linker config …")` in
`Config::read_binary_config`), reading byte `0x2fa1` of a `bionic_tls` pointer that is
null. In the native-bridge build of the guest linker, `__libc_init_main_thread_early`
takes the **host's** `pthread_internal_t` (`__native_bridge_get_host_pthread`) and
`__libc_init_main_thread_late` copies `bionic_tls` from offset `0x2f8` of it. LineageOS
23.2 is Android 16 QPR2, whose bionic adds `uintptr_t stack_bottom` after `stack_top`
(present in AOSP `android16-qpr2-release`, absent in `android16-release` and
`android16-qpr1-release`), so on Verone Phone `bionic_tls` is at `0x300` (DWARF of the
build's `libc.so`; `__errno` adds `0x308` on Verone, `0x300` on redroid 15). The guest
reads `dlerror_buffer`'s last bytes (zero) instead. Both translators tried (ext15 and
36-ext19) expect `0x2f8`; a debug (userdebug) Verone build crashes the same way, so build
type is not involved. Fix options: the translator from Google's Android 16 QPR2 image
(`x86_64-36.1_r04.zip`, built from the same bionic), or moving `stack_bottom` to the end
of `pthread_internal_t` in Verone's bionic.

**A-32 (M3-03, progress): ARM-only apps start with the QPR2 translator.** 2026-12-02 to
2026-12-06, owner's laptop. `x86_64-36.1_r04.zip` (Google APIs, Android 16 QPR2) from
dl.google.com, 1,960,532,087 bytes, SHA-1 `15261872…5b23` as listed in Google's
`sys-img/google_apis/sys-img2-4.xml`. Its system partition is ext4 (debugfs from Alpine's
`e2fsprogs-extra`), it has no `cpuinfo.arm64.txt` and it adds a proxy for `libm`; Verone's
list for it is `tests/m3/ndk-extract-qpr2.py`, run with the vendored extractor unchanged
(82 files). `libndk_translation.so` SHA-256 `af88b2c1…e0d5`, 5,991,312 bytes; its guest
linker reads `bionic_tls` at `0x300`, as Verone's bionic stores it. The image's
`ndk_translation.rc` (registers ARM programs with binfmt_misc, which from a privileged
container would reach the host kernel) is left out, as before. On the owner's phone
(release build, owner's data): the owner's Flutter app starts and stays running, with its
Flutter engine threads (`1.io`, `1.raster`, `dart:io`) alive after 30 s and no crash;
Free Fire starts and stays in front. Not measured yet: speed against an x86-64 app.

**Free Fire India stops at its first loading screen (2026-12-06): Play Integrity.** Free Fire
India 1.134.1 (Play Store install, ARM-only, Unity) runs through the translator: graphics
start, its startup code logs, the loading screen draws ("LOADING...", empty bar), and it uses
little CPU. About 30 s after start it makes a classic Play Integrity request with its cloud
project; the Play Store answers `requestIntegrityToken() failed for com.garena.game.ffi`
(`IntegrityException`, no reason in the log even with `log.tag.Finsky VERBOSE`), the same
whether the Play Store was cold-started or already running. After that the game opens no
connection to Garena (only two HTTPS connections, to what look like Facebook's and VK's
login services) and waits forever. Control on the same phone a minute later: the "Play
Integrity API Checker" app's classic request **finishes** (token issued; basic, device and
strong integrity all fail, as expected). So the phone's Play Integrity path works; Google
refuses this game's request, and the game does not continue without it. This is the
certified-device limit in the non-goals: not fixable without faking the device's identity.

**Memory on an 8 GB computer (2026-12-02).** With VS Code and Chrome open, the laptop's swap
filled; the phone's `lmkd` then closed the foreground app eight times in a row (`device is
low on swap (232kB < 399920kB) and thrashing (290%)`), also the home screen, and the
phone's `system_server` restarted (back to the lock screen). `lmkd` counts the computer's
swap as the phone's (`SwapTotal` 3,999,228 kB is the laptop's). After the owner closed
those apps and the laptop restarted (4.3 GB available, swap empty), the same apps run.
Open: how Verone Phone should behave when the computer, not the phone, is short of memory.

**A-31 pass.** 2026-11-27, reference laptop. The first boot of the Android 15 test image
ended after 3 s with exit code 129: `apexd-bootstrap` could not activate the APEX packages
(`DM_DEV_CREATE failed ... Bad file descriptor` and `Could not create loop device ...
Failed to open loop-control: No such device`), and init rebooted with reason
`bootstrap-apexd-failed`. The modules `loop` and `dm_mod` exist in the Arch kernel
(`/lib/modules/7.3.4-arch1-2/kernel/drivers/block/loop.ko.zst`, `.../md/dm-mod.ko.zst`)
but were not loaded. After `sudo modprobe loop dm_mod` the phone booted in 33 s. Android
14 (Verone 0.1.0) did not need them. Loading lasts until the computer restarts; a file in
`/etc/modules-load.d/` makes it permanent.

## Other Phase 0 findings

**T-14, name check (2026-11-15): no conflict found, formal trademark search not done.**

- Package names: `verone` is unused on crates.io, npm, PyPI, the AUR and Flathub.
- GitHub: about a dozen repositories named "verone", all personal or unrelated (a
  WordPress theme, HTML exercises), none with more than a few stars.
- Domains: `verone.org` resolves to a server, so it is taken. `verone.dev`,
  `verone.app` and `verone.io` have no DNS record; that does not prove they are
  unregistered, so check with a registrar before relying on one.
- Trademarks: a web search found no software mark spelled "Verone". Similar marks
  exist in the computing class: "Veroneus", "Verona", "Vero" and "Verosoft".
  Microsoft Research also has a programming-language project named "Verona".
- Not done: searches in the USPTO, EUIPO, WIPO and Indian registers themselves. These
  need their interactive search pages and should be done by the owner before any
  public launch or logo work.

## Known risks

| Risk | Effect | Response |
|---|---|---|
| Google does not accept honestly identified virtual devices for sign-in or prompts. | "With Google" mode is limited or unavailable. | D-006 and D-014: Google-free mode is fully supported; limits are documented. |
| redroid upstream slows or stops. Its documentation repository showed little recent activity when checked. | No new Android versions or fixes. | Engine interface (D-002) allows a second engine; own image build in Phase 5 reduces dependence. |
| Privileged container on the user's machine. | A malicious app inside the phone has a shorter path to the host than on a real phone. | State it plainly; never expose adb; evaluate reduced privileges; offer the VM engine for untrusted workloads. |
| The host can always read the guest. | Verone lock cannot defend against a compromised computer. | Security statement in `vision-and-scope.md`; repeat it in the app. |
| Proprietary components fetched on the user's machine change or disappear. | "With Google" setup breaks. | Pin versions and checksums; fail with a clear message; keep Google-free mode independent. |
| No official x86-64 Google apps package exists. The MindTheGapps project publishes ARM builds only; the x86-64 package that the community tool `redroid-script` pins comes from an individual's repository (`s1204IT/MindTheGappsBuilder`, last built 2024-02-26). | "With Google" mode on x86-64 would depend on a low-profile third party for software that runs with system privileges. | Phase 0 uses that package in a throwaway phone only, with the owner's approval. Before M3, decide on a better-trusted route: build the package on the user's machine from the official MindTheGapps source, or pin and audit a specific build. Checked 2026-11-25: official MindTheGapps publishes x86-64 only up to Android 13; the third-party builder up to Android 15 (release 20250330); nothing for Android 16 or 17, where official packages are ARM only (A-30). |
| `redroid-script` builds its images with the setup wizard switched off. (Correction, 2026-11-15: the tool is MIT-licensed; an earlier version of this file wrongly said it had no licence.) | Its default output does not give a phone-like first boot. | Its code may be reused with attribution, but Verone writes its own installer in Phase 3 and enables the wizard. |
| Kernel features differ between distributions. | Verone does not start on some systems. | `check_host` with specific guidance; A-12 covers the main distributions. |
| One maintainer. | Slow progress, no review. | Small phases with exit tests; everything scripted and documented so contributors can join. |
| Low-memory hosts (8 GB or less). | Poor experience next to a browser and IDE. | Measure in every phase on the owner's 8 GB laptop; expose screen-size and memory options. |
