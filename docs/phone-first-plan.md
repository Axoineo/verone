# Phone-first plan

Status: **accepted** by the owner on 2026-11-25 (decisions D-018 to D-022). `roadmap.md`
follows this plan. Milestone M1 has started; its tasks are in `phases/m1.md`.

## Why this plan exists

The owner tried Verone 0.1.0 and found it unusable: it lags, the home screen is old, the
browser cannot download, and there is no Google. Two other systems were then tried on
the owner's laptop:

| Tried | What worked | Why it is not the answer |
|---|---|---|
| Verone 0.1.0 (redroid's plain AOSP Android 14) | Boots fast, light, keeps its data | A bare test system: old launcher, test browser, no Google, lags in the window |
| Waydroid, LineageOS 20 with Google (2026-11-23) | Google sign-in, Play Store, installing apps, internet once the firewall was fixed | **Google Play treats it as a tablet.** It offered tablet-optimised apps only, even in a phone-shaped window. Its build declares the phone device type but **no modem** (no `telephony` feature), and Google first saw it on a desktop-sized screen |
| Google's Android Emulator with Google's images | (not tried) | Heavy, and it would only repackage Google's product. Rejected by the owner as not meaningful |

## The goal, in the owner's words

> We're building an easy to install and ready to use system, lightweight, smooth
> experience; developers can do testing with a UI instead of the emulator; and it can
> also interact with the host system, but this demands special permission from the host.

Together with what the owner said on 2026-11-22 and 2026-11-25:

1. **Feels like a recent phone** (Pixel or Samsung): home screen, apps, feel. It is a
   **phone by system**, not a tablet.
2. **Open source only.** Nothing copied. LineageOS or similar as the base.
3. **Google services are a must:** Play Store, Chrome, Gmail, Google sign-in.
4. **Easy to install, ready to use.** One package, no command line, no firewall fixes.
5. **Light and smooth** on an ordinary laptop (the reference has 8 GB of memory).
6. **For developers too:** test apps with a real phone UI instead of the emulator.
7. **Talks to the computer only with permission.** Each kind of access is granted by the user.
8. **Users choose the Android version** during Verone's setup; the latest is the default
   (D-022, which corrects D-019).

## What is missing today

Every gap comes from one of four missing pieces. Verone's own code (Rust core, command
line, container engine, engine interface, host checks, tests) stays: it is the
foundation all four pieces sit on.

| Missing piece | Causes these complaints |
|---|---|
| **1. Verone's own phone system** | old UI, test browser, treated as a tablet, no setup screens |
| **2. A smooth phone window** | lag; terminal-only use |
| **3. A bridge to the computer, behind permissions** | no clipboard, files, notifications, camera |
| **4. One-step install with Google set up** | Docker, command line and firewall steps; no Google |

## The four pieces

### 1. Verone Phone: our own system, built as a phone

**What:** LineageOS, compiled by the project from its open-source code, configured as a
**phone** for Verone's light container engine. Published by the project with no Google
software inside (D-008). Google is added on the user's computer (piece 4).

**Why our own build:** a system decides at build time what hardware it has. Waydroid's
LineageOS has no modem, and redroid's AOSP is a bare base. Only a build of our own can
declare a phone's hardware from the first boot, ship LineageOS's own apps (its Jelly
browser downloads files) and its setup screens, and get updates on our schedule.

**What "a phone by system" needs.** These are the signals Android and apps read. How
Google Play decides "phone" or "tablet" is **not documented**, so milestone M1
tests it before any money is spent.

| Signal | Phone value | Waydroid had |
|---|---|---|
| Device type (`ro.build.characteristics`) | `default`, not `tablet` | `default` (correct) |
| Phone hardware | a **virtual modem** that is really there, as Google's emulator and Cuttlefish have (candidate: Cuttlefish's modem simulator, part of AOSP; to verify in M2); no fake carrier | **none**: no `telephony` feature at all |
| Screen | phone-shaped, narrower than 600 dp (for example 1080×2400 at 420 dpi) | the whole desktop screen at first sign-in |
| Sensors | virtual accelerometer and the like, so rotation and apps behave | accelerometer and compass declared |
| First contact with Google | made already as a phone, because Google remembers the first report | made as the large-screen device |

The two most likely reasons Waydroid looked like a tablet are therefore **the missing
modem** and **the large screen at first sign-in**. M1a checks which one matters.

This is honest identity (D-005): the system says truthfully that it is a Verone phone
with virtual hardware. It never copies a retail phone's identity or fakes certification.

**Which versions:** users choose the Android version during setup, and the newest is the
default (D-022). M2 builds the newest stable LineageOS first: **LineageOS 24 (Android 17)**,
released on 2026-10-11. LineageOS 23 is Android 16 and 22.2 is Android 15. Each further
version is its own build to make, test and keep up to date, so versions are added one at
a time.

**What it costs:** a **rented build server**. LineageOS's own build pages ask for about
**400 GB of disk** and **32–64 GB of memory** for recent versions (exact figures to be
confirmed on the build page for the chosen version). The owner's laptop cannot build it. The price is to be checked with providers; it can be rented by the hour
for each build.

**Main unknown:** redroid's build recipe is made for plain AOSP. Building LineageOS with
it means adapting redroid's device files and patches; nobody publishes this for x86-64
today. A community build of LineageOS 20 for redroid on ARM boards shows it can be done.

### 2. A smooth phone window

**What:** the Verone desktop app (Tauri, D-011) shows the phone in a phone-shaped,
movable window with a side toolbar (back, home, recent apps, rotate, volume, screenshot).

**The lag:** today the picture is compressed into video inside the phone, sent over
`adb` and decompressed on the computer (scrcpy). On the owner's laptop the decompression
runs on the processor: hardware decoding failed to start. The phone itself draws with the
graphics chip (A-08). The working guess is that most of the lag is in this video path.
That is a guess, and M1 measures it.

**Options, decided in M1:** use the Intel chip for decoding; send frames without video
compression, because the phone and the window are on the same computer; or, because we
build the system ourselves, let it hand finished frames straight to the window, as
Waydroid does.

**Found in M3-04 (2026-12-09):** the phone compresses its picture in software at its full
size (1080×2400) even when the window shows it much smaller. On the owner's laptop that
took up to 1.6 processor cores, and the owner found the window laggy. Asked for at the
window's size (scrcpy's `--max-size 800` on the laptop's 768-pixel-high screen: 360×800),
it is a ninth of the pixels. M4's window asks for the picture at its own size.

### 3. A bridge to the computer, behind permissions

**What:** a small Verone app inside the phone and the desktop app outside, connected by a
private local channel. Each capability is **off until the user allows it**, the way a
phone asks before an app uses the camera:

| Capability | Example |
|---|---|
| Clipboard | copy on the computer, paste on the phone |
| Files | drag a file or APK onto the window; a shared folder |
| Notifications | phone notifications shown on the desktop |
| Links | open a link from the phone in the computer's browser, and the other way |
| Camera, microphone | the laptop's webcam and microphone as the phone's |
| Location | the computer's approximate location |

**Honest limit:** the phone container is privileged today (`SECURITY.md`). Permissions
make access visible and deliberate. They are **not** a wall against a malicious app inside
the phone. That needs a phone without full host rights (D-023, required before the preview
for friends, task M2-09) or the VM engine. The app and the user guide must say so.

### 4. One-step install, with Google set up

**What:** one package per Linux family, and a first-run screen that checks the computer,
fixes what it can, downloads Verone Phone, and offers **"Set up Google"** as the
recommended choice. Google's apps are fetched on the user's computer, only after the user
agrees (D-008). The first run then walks the user through Google's device-registration
page (D-005).

**Known obstacles:**

- **Docker.** Ordinary users do not have it, and joining the `docker` group is an admin
  step. Options to compare in M4: Podman (A-11), or a small Verone system service, set up
  by the package, that runs the phone with the container tools directly.
- **Firewalls.** firewalld and Docker blocked Waydroid's network on the owner's laptop.
  The first run must detect and fix this, or explain it.
- **Google's apps for x86-64.** On 2026-11-25 nobody published Google's apps for x86-64
  PCs on Android 16 or 17: MindTheGapps stops at Android 13 for x86-64, and a third-party
  builder at Android 15 (risk register, A-30). M3 must find or build a trustworthy
  package for the Android version Verone Phone uses. This is the biggest open risk for
  "latest Android with Google".
- **Apps built only for phone chips (ARM).** Many apps, including the owner's own Flutter
  app as first installed (2026-11-30), contain only ARM code and do not start on an
  x86-64 computer ("libflutter.so is for EM_AARCH64"). Ordinary users need an ARM
  translation layer, as Google's emulator and Waydroid use. The usable ones today are not
  open source (Google's `libndk_translation`, Intel's `libhoudini`), so under D-008 Verone
  could only fetch one on the user's computer after consent. Part of M3, next to Google's
  apps (A-32).

#### "Set up Google" and "Add ARM apps": the exact steps (M3-04, 2026-12-08)

Everything below runs on the user's computer, in Verone's first run, and was proven by
hand in M3 (A-05, A-28, A-30, A-32); `tests/m3/` holds the reference scripts, and
`tests/m3/first-run.sh` runs the whole flow in order (`build`, `start`, `restart`,
`finish`, and `update` for a new image under the same data). Verone never
hosts or bundles Google's files (D-008, D-025). Each download is shown with its name,
source and size before the user agrees. The layers are built with `podman build` as the
user, and the phone runs without host rights as in M2-09.

**Blocked since 2026-12-08 (A-28, M3-04):** on a fresh phone, MindTheGapps' Google Play
services (22.21.16) no longer gets a Google ID, so "Set up Google" stops at step 4.
**Decided 2026-12-09 (D-028):** Google's apps come from Google's own emulator image with
Google Play for the same Android release, `sys-img/google_apis_playstore/x86_64-36.1_r04.zip`
(2,001,299,692 bytes, SHA-1 `ab58abb8…5286795` in Google's index). Checked the same day: it
holds the Play Store, a 2025 Google Play services signed so that Play can update it, GSF 16
and the ARM translator, but no Google setup wizard (A-28 and A-30 in `assumptions.md`). The
steps below are the MindTheGapps route proven in M3-04; steps 2, 3 and 6 are rewritten once
the new route passes the same checks.

**Set up Google**

1. **Consent.** Say what is fetched (Google's apps, proprietary, packaged by
   MindTheGapps from Google's own files), from where, how big, and what will not work:
   Play Integrity fails on every virtual phone, so Google Wallet, many banking and payment
   apps and some games refuse to run (D-005), and UPI apps need a SIM.
2. **Download and check.** `MindTheGapps-16.0.0-x86_64-<build>.zip` (about 208 MB) from
   MindTheGapps' releases; check its checksum, then check that every APK carries Google's
   signature (`tests/m3/apk-certs.py`; the expected signers are in A-30) and refuse the
   package otherwise. Until MindTheGapps ships a current Google Play services, also take
   Google Services Framework 14 from `MindTheGapps-14.0.0-x86_64-20240226` (same rotated
   Google key): MindTheGapps 16 still pairs Google Play services 22.21.16 (2022) with GSF
   16, which crashes Google's setup in a loop (A-30).
3. **Build the local Google layer:** MindTheGapps' `system/` tree with GSF 14 in place of
   GSF 16, plus one Verone file that leaves Google's setup wizard as the phone's only one
   (`/system/etc/sysconfig/verone-google-setup.xml`, A-15), on top of Verone Phone's image
   (`tests/m3/gapps-layer.sh`). It stays on the computer.
4. **Register the phone with Google** (A-05). After the first boot with network, read the
   phone's Google ID (`/data/data/com.google.android.gms/databases/gservices.db`, table
   `main`, name `android_id`), show it with a copy button, and open
   <https://www.google.com/android/uncertified/>. The user signs in there and registers it
   themselves; Verone never fills in or submits the form. Then restart the phone. Without
   this, Google shows "This device isn't Play Protect certified" and Google Play services
   refuses apps (`SERVICE_INVALID`).
5. **The user signs in** to Google on the phone. Verone never sees the password.
6. **Bring Google Play services up to date** (A-28). The Play Store downloads the current
   version (26.45.31 on 2026-11-30) but cannot install it beside GSF 14
   (`INSTALL_FAILED_CONFLICTING_PROVIDER: com.google.settings`). While it downloads, keep
   hard links to the files in `/data/app/vmdl*.tmp/` (eleven APKs), check every signature
   (rotation chain `f0fd6c5b…` → `7ce83c1b…` → `5f239127…`), rebuild the layer with GSF 16
   given a new modification time (Android's package cache keys on path and time), restart,
   and install the eleven files with `adb install-multiple`. The account stays signed in.
7. **Check:** Google Play services at the downloaded version, GSF 16, the account
   present, no "not certified" notification, no `SERVICE_INVALID` in the log.
8. **Finish Google's setup; add Chrome and Gmail** (M3-04, 2026-12-09). Google's setup
   wizard leaves an ongoing notification, "Verone Phone setup in progress, Tap to finish
   setting up", and until the user finishes it, the wizard pauses the Play Store's
   automatic app updates at every start (installs the user starts still go ahead). It
   took the owner about three minutes. Chrome and Gmail are not in MindTheGapps: the user
   installs them from the Play Store (about a minute and a half each on the owner's
   laptop); Verone can open their Play Store pages for the user.

**Add ARM apps**

1. **Consent.** Google's translator (`libndk_translation`) is proprietary, and the Android
   SDK licence it comes under allows use only for developing Android apps: say so plainly
   (D-025). Verone never hosts it.
2. **Download and check** Google's emulator image `x86_64-36.1_r04.zip` (Google APIs,
   Android 16 QPR2, 1,960,532,087 bytes) from Google's repository; check its SHA-1 against
   Google's own index (`sys-img2-*.xml`, `15261872…5b23`). The translator must come from
   the same Android release as Verone Phone, because it reads bionic's thread record at a
   fixed place (A-32: the Android 15 and 16.0 translators crash).
3. **Extract** the 82 translator files in a throwaway container (the vendored extractor
   with Verone's list for this image) and check `libndk_translation.so` (SHA-256
   `af88b2c1…e0d5`): `tests/m3/arm-layer.sh`. Leave out the image's `ndk_translation.rc`:
   its binfmt_misc registration would reach the host's kernel.
4. **Add the files** to the local layer, then delete the 2 GB download.

**Open for M4:** keeping the layers when Verone Phone's image updates (rebuild them
locally, keep the phone's data); checking each new MindTheGapps build, so that steps 2
(GSF 14) and 6 are dropped once it ships a current Google Play services; and whether to
list `arm64-v8a` in the phone's ABIs when the user declines ARM apps (it is listed today,
so the Play Store offers ARM-only apps that then cannot start).

## Milestones

Each milestone ends with something the owner can see and judge. No time estimates
(`roadmap.md` rule); the size of the work is shown instead.

| ID | Name | What the owner sees at the end | Cost | Size |
|---|---|---|---|---|
| **M1** | Two answers on the laptop | (a) whether the Play Store treats a phone-configured system as a phone; (b) where the lag comes from, and a smoother window | none | small |
| **M2** | Verone Phone, first build | `verone start` boots our LineageOS phone: modern home screen, Jelly browser downloading a file, setup screens; the phone runs without full host rights (D-023) before a preview is shared | build server | large |
| **M3** | Google on Verone Phone | signs in with Google; Play Store offers phone apps (WhatsApp without "tablet"); Chrome and Gmail work; ARM-only apps start (A-32) | none | medium |
| **M4** | The app, version 0.2 | a friend installs one package, clicks through the first run and reaches a phone with Google, never opening a terminal | none | large |
| **M5** | Bridge to the computer | clipboard, files, notifications, links, camera and microphone, each behind a permission | none | large |
| **M6** | Developer mode | Android Studio sees the phone; logs, screen recording, APK drop, phone sizes, several phones, headless mode for CI | none | large |

After M4 the owner decides whether 0.2 is "the first version that satisfies us". If yes,
the benchmark (D-016) resumes.

Verone's first public release comes before M4: right after M2-09, Verone Phone's Android
16 image is published on its own as a developer image (M2-10, D-026), for people who run
Android in Docker.

**M1 in detail**, because it decides M2:

- **M1a, phone identity.** On the laptop, take the existing Android 14 image, add
  Google's apps (the A-04 method), and set the phone values above (screen, device type,
  and the modem if possible) **before** the first Google sign-in, with a throwaway Google
  account. Pass: the Play Store shows WhatsApp without "Install on tablet". This shows
  which settings make Google see a phone. Our build then has those settings from the start.
  Needs two downloads, each approved by the owner first: the Android 14 image again
  (832 MiB, because the laptop's Docker images were removed) and the Google apps package
  used in A-04 (196 MB, from the third-party source in the risk register).
- **M1b, lag.** Measure the phone's own frame rate and the window's frame rate and
  delay, then try the smoother display options above. Pass: the owner judges scrolling
  and animation smooth in a window on the laptop.

## M1 results (2026-11-27)

Measured on the reference laptop with Android 15 test phones (`phases/m1.md`; evidence
in `assumptions.md`, A-24, A-25, A-30, A-31).

**Answer 1, phone or tablet (A-24 pass): the screen size decides.** With a phone-sized
screen (411 dp) Google Play treats the system as a phone ("Install", "Install on phone");
the same system with a large screen (768 dp) is a tablet ("Install on tablet",
"Optimized for tablets"). A modem is not needed: neither test phone had one.

**Answer 2, lag (A-25 pass): two settings, not Android's drawing.** Android draws each
frame in 6 to 10 ms. The phone's screen ran at redroid's default 30 Hz, and the phone
compresses every frame in software at full size. 60 Hz plus a picture sized to the window
raised the window from about 30 to about 42 frames per second (up to 61); the owner rated
it 4 of 5, "nearly like a phone".

**What M2 must build into Verone Phone:**

1. A phone-sized screen, set when the phone starts (for example 1080x2400 at 420 dpi,
   411 dp), never changed later with `wm` overrides inside Android (A-24).
2. A 60 Hz screen, not redroid's 30 Hz default (A-25).
3. Video compression in hardware: the Intel chip supports H.264 encoding, but the redroid
   image has no encoder that uses it (A-25). Alternative, decided in M4: no compression
   at all.
4. A modem is **not** needed for Google to see a phone. It stays useful for apps that
   need phone features, but moves from M2 to later (A-27 no longer blocks M2).

**What Verone's host check and first run must handle (new):** the kernel modules `loop`
and `dm_mod`, which Android 15 and newer need (A-31).

**Display path for M4:** start from 60 Hz and a picture sized to the window (rated 4).
To reach 5, a steady 60: hardware compression inside Verone Phone, or frames handed
straight to the window; M4 decides with a prototype. Hardware decoding on the computer
is not needed (the window program used 6 to 17% of one core).

**Problems found on the way:**

- The only Google apps package for x86-64 PCs on Android 15 pairs Google Play services
  from 2022 with an Android 15 Services Framework, and did not start until the Android 14
  framework was swapped in. This makes A-30 (a trustworthy, current x86-64 package) the
  main risk for M3.
- Google's setup wizard still crashes on a Wi-Fi permission (A-15, A-28).
- The window captured no sound on Android 15 (A-10).

## How this changes the existing plan

The old roadmap order was: desktop app → Google and lock → developer tools → own image.
This plan moves **our own image to the front**, because it is what makes Verone a phone.

| Old phase | Becomes |
|---|---|
| 2, Desktop app | M1b and M4 |
| 3, Phone fidelity and lock | Google in M3; lock, backups and encryption after M6 |
| 4, Developer toolkit | M6 |
| 5, Verone's own image | **M2**, moved to the front |
| 6 server, 7 VM engine, 8 Windows | unchanged, after M6 |

## Decisions

Accepted by the owner on 2026-11-25 and recorded in `decisions.md`.

| ID | Proposal | Replaces or changes |
|---|---|---|
| D-018 | Verone builds its own phone system from LineageOS, built as a phone for the container engine, before the desktop app. | supersedes D-004 |
| D-019 | ~~One Android version, chosen by Verone.~~ Superseded by D-022: it came from a misreading of the owner. | — |
| D-022 | Users choose the Android version during setup; the newest is the default. Versions are added one at a time, newest first. | supersedes D-019 |
| D-020 | Google is offered as the recommended choice at first run, still fetched on the user's computer after consent. Whether a Google-free phone stays possible is the owner's call. | changes D-014 |
| D-021 | The phone reaches the computer only through capabilities the user grants, each off by default, with the security limit stated plainly. | new |
| D-023 | Phones run without full host rights before anyone but the owner gets Verone (accepted 2026-11-30). | promotes F-33 |

Still open, for the owner:

- **Build server budget**, needed before M2.
- Whether a **Google-free** phone stays a supported mode (D-020).
- Whether to keep **Waydroid** on the laptop for comparison, or remove it.

## New unknowns

Added to `assumptions.md` on 2026-11-25:

| ID | Assumption | Tested in |
|---|---|---|
| A-24 | Setting phone values (phone screen, phone device type and, if needed, a modem) before the first Google sign-in makes the Play Store treat the system as a phone. | M1a |
| A-25 | Most of the lag on the reference laptop comes from the video path between phone and window, not from Android's own drawing. | M1b |
| A-26 | The newest stable LineageOS builds for an x86-64 redroid-style container target with adapted redroid patches. | M2 |
| A-27 | A modem simulator from AOSP (candidate: the one Cuttlefish uses) runs with the container engine, so the phone has a working modem without a fake carrier. | M2 |
| A-28 | Google's apps added to Verone Phone on the user's computer give sign-in, Play Store and Google's setup screens; Google's setup wizard failed on redroid's AOSP image (A-15). | M3 |
| A-29 | A private channel between the phone and the desktop app can carry clipboard, files and notifications without any network port. | M5 |
| A-30 | A trustworthy Google apps package for x86-64 can be found or built for the Android version of Verone Phone (Android 17 at M2). | M3 |
| A-32 | ARM-only apps can run on Verone Phone through a translation layer that Verone may legally fetch on the user's computer after consent, with acceptable speed. | M3 |

## Sources

- LineageOS build requirements: device build pages, for example
  <https://wiki.lineageos.org/devices/zeroltexx/build/> and
  <https://wiki.lineageos.org/devices/bullhead/build/>
- LineageOS 23 on Android 16: <https://heise.de/-10751613>,
  <https://www.androidcentral.com/apps-software/android-os/lineageos-23-brings-android-16-to-over-100-devices-despite-googles-holdups>
- redroid build recipe: <https://github.com/remote-android/redroid-doc/blob/master/android-builder-docker/README.md>
- LineageOS 20 for redroid on ARM boards: <https://github.com/CNflysky/redroid-rk3588>
- Screen size rule (600 dp): Android developer documentation on supporting multiple
  screens, mirrored at <https://api.pkstate.com/android_sdk_docs/docs/guide/practices/screens_support.html>
- Waydroid trial: `assumptions.md`, A-19 and A-05
