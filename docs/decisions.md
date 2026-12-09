# Decision log

One entry per decision. Never edit an accepted entry's meaning; add a new entry that
supersedes it. Status values: **accepted** (owner approved), **proposed** (designer's
recommendation, awaiting owner approval), **superseded**.

Agents: follow accepted decisions exactly. If a task seems to require breaking one,
stop and raise it with the owner.

| ID | Date | Decision | Status |
|---|---|---|---|
| D-001 | 2026-11-13 | Linux first, then self-hosted server, then Windows. Windows will not depend on WSL2. | accepted |
| D-002 | 2026-11-14 | Container engine (redroid) first. A virtual-machine engine is added later as a full-fidelity mode. All code talks to engines through one interface so the second engine plugs in. | accepted |
| D-003 | 2026-11-14 | The server edition is self-hosted: the owner or their team runs it for themselves. No public multi-tenant hosting. | accepted |
| D-004 | 2026-11-14 | Early phases use prebuilt Android images, modified on the user's machine. Verone's own image, built on a rented server, comes in a later phase. | superseded by D-018 |
| D-005 | 2026-11-14 | Verone identifies itself honestly. No fingerprint spoofing, no integrity or attestation bypass. Each user registers their own device with Google if they want Google apps. | accepted |
| D-006 | 2026-11-14 | If Google does not use an honestly identified Verone for sign-in prompts, the project continues and documents prompts as unsupported. | accepted |
| D-007 | 2026-11-14 | Verone has its own lock: phone storage is encrypted and unlocked by a Verone password, independent of the computer login. | accepted |
| D-008 | 2026-11-14 | Proprietary components (Google apps, and any ARM translation layer not already present in the upstream image) are never redistributed by Verone. They are fetched on the user's machine after the user opts in. | accepted |
| D-009 | 2026-11-14 | Documentation lives in this repository under `docs/` as Markdown and is the single source of truth for the owner and all agents. | accepted |
| D-010 | 2026-11-14 | Light package: Verone ships only its own binaries. Container runtime, Android images and optional components are system dependencies or on-demand downloads. | accepted |
| D-011 | 2026-11-14 | Core language is Rust: one `verone-core` library, a `verone` command-line tool, and a desktop app built with Tauri on top of the same library. | accepted |
| D-012 | 2026-11-14 | Supported container runtimes: Docker first; Podman evaluated in Phase 0 (assumption A-11) and added if it works. | accepted |
| D-013 | 2026-11-14 | The project licence is Apache-2.0, replacing the MIT licence the repository started with. The copyright notice is in `NOTICE`. | accepted |
| D-014 | 2026-11-14 | Google apps are optional. First-run offers "with Google" or "without Google"; a Google-free phone is a fully supported mode, not a fallback. | accepted; first-run order changed by D-020 |
| D-015 | 2026-11-14 | Verone collects no usage data. | accepted |
| D-016 | 2026-11-16 | Progress towards "behave like a phone" is measured with a public, repeatable benchmark (`benchmark.md`) that scores Verone, redroid, the Android Emulator, Cuttlefish and Waydroid against a real phone. It runs at the end of every phase and all results are published, including unfavourable ones. | accepted |
| D-017 | 2026-11-17 | On Android versions whose init ignores restart and power-off requests (Android 12 today), a small helper container, `verone-power`, notices the request and ends the phone with the same exit codes Android 14 produces. Design: `design/android-12-power.md`. | accepted |
| D-018 | 2026-11-25 | Verone builds its own phone system, "Verone Phone", from LineageOS, configured as a phone (phone device type, phone screen, a virtual modem, virtual sensors) for the container engine. This comes before the desktop app. Supersedes D-004. Plan: `phone-first-plan.md`. | accepted |
| D-019 | 2026-11-25 | One Android version, chosen by Verone: the newest that passes Verone's tests. Users do not pick versions. Android 12 support stays for internal tests only (D-017). | superseded by D-022 |
| D-020 | 2026-11-25 | Google services are the recommended choice at first run. Google's apps are still fetched on the user's computer after the user agrees (D-008), and the user registers the device with Google (D-005). Whether a Google-free phone stays a supported mode (D-014) is for the owner to decide. | accepted |
| D-021 | 2026-11-25 | The phone reaches the computer (clipboard, files, notifications, links, camera, microphone, location) only through capabilities the user grants, each off until allowed. The app states plainly that permissions are not a security wall while the container is privileged. | accepted |
| D-022 | 2026-11-25 | Users choose the Android version during Verone's setup. The newest version is the default and recommended choice. Verone offers only versions it builds and tests; the first Verone Phone build (M2) is the newest LineageOS, and more versions are added as choices afterwards. Supersedes D-019. | accepted |
| D-023 | 2026-11-30 | Phones run without full host rights before anyone but the owner gets Verone. No `--privileged`: only the devices and permissions Android needs, and root inside the phone mapped to an unprivileged user on the computer where the kernel allows it. Until then, Verone Phone's own build blocks the known paths to the host (sysrq, kernel and power settings, disk shutdown) and each phone keeps its data on its own filesystem. Promotes F-33. | accepted |
| D-024 | 2026-11-30 | Verone's first preview runs Android 16. Android 17 becomes a choice once Google's apps exist for it on x86-64 and it passes Verone's tests; the newest *tested* version stays the default (D-022). | accepted |
| D-025 | 2026-11-30 | For the developer preview, ARM apps run through Google's `libndk_translation`, fetched from Google's own download and extracted on the user's computer after consent; Verone never hosts it, and the user guide states its licence risk. A cleaner route is reviewed before 1.0. | accepted |
| D-026 | 2026-12-07 | Verone Phone's Android 16 image is published on its own as a developer image, Verone's first public release, right after M2-09 and before the app: on GitHub (container registry and a release download, each with its SHA-256), with the exact sources, Verone's patches and the source of every GPL or LGPL part, a run command that needs no full host rights (D-023), and no Google apps or ARM translator inside (D-008). Updates are best effort and always signed with the same release keys. Plan: M2-10. | accepted |
| D-027 | 2026-12-08 | When the computer refuses BPF to the phone (a phone without host rights, D-023), Verone Phone runs Android's network stack without BPF: the loader records that BPF is unavailable, and the per-app network tables are kept in memory. Per-app data usage is not counted, and Data Saver, background-data limits and the VPN kill switch do not block. A root helper that loads Android's own BPF programs may be added later. | accepted |
| D-028 | 2026-12-09 | Google's apps on Verone Phone come from Google's own Android emulator image with Google Play (`google_apis_playstore`, x86-64, the same Android release as Verone Phone), downloaded on the user's computer after consent and checked against the SHA-1 in Google's own repository index; Verone never hosts it (D-008). It replaces MindTheGapps, whose Google Play services (2022) no longer gets a Google ID (A-28). If it also holds the ARM translator (D-025), as the Google APIs image of the same release does, one download gives both. Its licence, the Android SDK's, is meant for developing apps: the first run and the user guide say so plainly, as for the translator. The phone still registers honestly with Google (D-005). | accepted |

## Reasons

**D-028.** On 2026-12-09, after M3-04 showed that MindTheGapps' Google Play services no
longer gets a Google ID (A-28), the owner chose among three sources for a current one:
Google's own emulator image with Google Play; a mix of Google Play services and Services
Framework from the Google APIs image already used for the translator, with the Play Store
from MindTheGapps; or waiting for MindTheGapps to ship a current version, with no date.
Google's image brings current Google-signed files from Google's own repository with a
published checksum, the translator's trust path, and a simpler "Set up Google": no
Services Framework swap and no update of Google Play services after sign-in. Costs: about
2 GB to download instead of 208 MB, and a licence meant for developing apps.
MindTheGapps' files are Google's too, passed on without a licence from Google (A-30).
Owner's answer: "Google's own image".

**D-027.** On 2026-12-08, during M2-09: without host rights the kernel refuses BPF to the
phone (`unprivileged_bpf_disabled=2` on both test computers), and Android 16's network stack
loads its per-app rules as BPF programs and maps (`NetBpfLoad`, `netd`, `BpfNetMaps`,
`NetworkStatsService`, the DNS helper). The alternative, a short root helper that loads
Android's own BPF programs for each phone, keeps every feature but needs root at each start
and makes the standalone image (D-026) harder to run. Owner's answer: "Option 1, no BPF".

**D-026.** On 2026-12-07 the owner asked whether the LineageOS Android 16 image should be
published on its own, since not everyone has a server to build it from this repository.
Worth it: people who run Android in Docker can use Verone Phone before Verone's app
exists (video, sound, lock screen, release keys and the host-shutdown protection that
redroid's own images lack), their reports and attention reach Verone early, and the
licence check, the clean-image check and the hosting are needed for the preview anyway.
Costs: questions and bug reports to answer, an expectation of security updates (each
rebuild uses build-server credit), and no Google apps or ARM translator inside, which
users add on their own computer as Verone will. Not before M2-09: D-023, and M2-09 is
what gives the safe run command. Owner's answer: "Yes, plan it".

**D-023.** On 2026-11-30 the first boots of Verone Phone on the owner's laptop stopped
every program on it (Android's shutdown wrote to `/proc/sysrq-trigger`) and shut down
its `/home` partition (Android's `EXT4_IOC_SHUTDOWN` on the filesystem under `/data`).
This is not a kernel bug: a privileged container is root on the host with the limits
switched off, so the kernel obeys it. Every Verone phone so far, including 0.1.0, has
had that power, and the userdebug build gives root inside the phone over `adb`. The
build-level blocks (A-26, M2-04) close the paths seen so far but cannot prove there are
no others; only a phone without host rights can. Owner's decision on 2026-11-30: this is
required before the preview for friends.

**D-002.** Measured on the owner's laptop (8 GB RAM, 4 cores): the container engine
boots Android 14 in 23 s and uses about 860 MB RAM. A virtual machine needs roughly
2–4 GB and is harder to set up, but has its own Android kernel and security model, which
security testing needs. Shipping the light engine first reaches users soonest; the
interface keeps the second engine from being a rewrite.

**D-005.** Copied device identities break Google's terms, get blocked once shared by
many users, and expose an open-source project to takedown. Honest identity plus the
official per-user registration page is the only route that can last.

**D-007.** See the security statement in `vision-and-scope.md` for what the lock does
and does not protect against.

**D-011.** Rust gives one small static binary for the command line and the server, and
Tauri reuses that code in a desktop app that is far lighter than Electron. It is also a
language Claude Code agents write and test reliably. Alternative considered: Go (simpler
Docker integration, but a second language would be needed for the desktop app).

**D-013.** Apache-2.0 gives the same freedoms as MIT and adds a patent grant from
every contributor. Android, redroid and scrcpy use it, so code can move between them
and Verone without licence friction. Code from GPL projects (for example Waydroid)
must not be copied into Verone.

**D-014.** Widens the audience (privacy-minded users, testers who need a clean system)
and removes the hard dependency on Google's acceptance of the device.

**D-016.** Without a measurement, "behave like a phone" cannot be checked, and claims
about Verone cannot be shown to others. A search on 2026-11-16 found speed comparisons
of virtual Android systems but no test that scores them against a real phone, so the
benchmark is also something new that other projects can use. Every contender is driven
through `adb`, which keeps the comparison fair. Publishing unfavourable results is what
makes the favourable ones believable.

**D-017.** Measured on 2026-11-17 (A-22): Android 12's init receives the request and
does nothing, and the cause was not found. A helper outside the phone can read the
request and make the real `reboot` system call, which the kernel turns into the same
exit codes 129 and 130 that Verone already handles for Android 14. It needs no new
download. The cost is one more privileged container and a shutdown that is abrupt
(after a `sync`) rather than clean; both are stated in the design.

**D-018 to D-021 (accepted by the owner on 2026-11-25).** On 2026-11-22 the owner tried Verone 0.1.0 and found it
unusable (lag, old interface, a browser that cannot download, no Google). On 2026-11-23
the owner tried Waydroid's LineageOS with Google: Google worked, but Google Play treated
it as a tablet. The owner's goal is an easy, light, smooth phone that is a phone by
system, built from open source, with Google, usable by developers instead of the
emulator, and reaching the computer only with permission. A prebuilt image cannot
declare a phone's hardware, so an own build moves to the front. Reasons and trade-offs
are in `phone-first-plan.md`.

**D-022.** On 2026-11-25 the owner said: "user can choose which Android version they want
during Verone setup", with the latest version used. D-019 had recorded the opposite, from
a misreading of the owner's words of 2026-11-22 ("we're giving so much freedom to our
user, they can even decide which Android version they want in Verone"). Each version
offered is its own Verone Phone build to make, test and keep up to date, so versions are
added one at a time, newest first.

**D-016 status (2026-11-22).** The owner paused the benchmark until there is a first
version the owner is satisfied with. The decision stands; the runner in `tests/bench/`
is unfinished and not committed.
