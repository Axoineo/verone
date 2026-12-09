# Roadmap

Status: **in use**. Rewritten on 2026-11-25 after the owner accepted the
[phone-first plan](phone-first-plan.md) (decisions D-018 to D-022). Phase 0 is done,
Phase 1 is built and released as 0.1.0, milestone M1 is done (2026-11-27), and M2 has
started (2026-11-29).

## How to work from this roadmap

- Milestones run in order. One starts only when the previous one's exit test passes,
  unless the owner decides otherwise.
- Every milestone ends with something the owner can see and judge on the phone, not
  only internal work (see `phone-first-plan.md`).
- Before a milestone starts, the designer writes its task list in
  `docs/phases/<id>.md`: one task per unit of work, each with an ID, the files it
  touches and an acceptance test. Agents work from that file, not from this overview.
- Every task ends with its acceptance test passing on the owner's laptop (8 GB RAM).
- Results of assumption tests go into `assumptions.md` with date and evidence.
- A task that would contradict `decisions.md` or `vision-and-scope.md` stops and goes to the owner.
- No time estimates are given here.

## At a glance

| ID | Name | Outcome | Status |
|---|---|---|---|
| 0 | Proof | Every blocking assumption tested. | done |
| 1 | Core and command line | `verone` creates, starts, stops, resets and lists phones. | built, released as 0.1.0 |
| M1 | Two answers on the laptop | The screen size decides phone or tablet; the lag came from a 30 Hz screen and software video compression. | done 2026-11-27 |
| **M2** | Verone Phone, first build | Our own LineageOS phone system boots in Verone, on Android 17 at the end. Built on the owner's Google Cloud trial. | **started** 2026-11-29 |
| M3 | Google on Verone Phone | Google sign-in; the Play Store offers phone apps. | exit test met 2026-12-09; two ARM checks open (M3-03) |
| M4 | The app, version 0.2 | A non-technical user installs one package and reaches a phone with Google, without a terminal. | |
| M5 | Bridge to the computer | Clipboard, files, notifications, links, camera, microphone, location, each behind a permission. | |
| M6 | Developer mode | Verone as a developer's phone instead of the emulator. | |
| L1 | Lock and backups | Encrypted phone storage with its own password; encrypted backups. | later |
| L2 | Self-hosted server | Phones on a server, reached from a browser or the app. | later |
| L3 | VM engine | Phones with their own Android kernel and real isolation. | later |
| L4 | Windows | Native Windows app on the VM engine. | later |

Packaging, user documentation and release work run inside every milestone.

Older documents use the earlier phase numbers. They map as follows: Phase 2 (desktop
app) → M1b and M4; Phase 3 (fidelity and lock) → Google in M3, camera, microphone and
notifications in M5, lock and backups in L1; Phase 4 (developer toolkit) → M6; Phase 5
(own image) → M2; Phase 6 → L2; Phase 7 → L3; Phase 8 → L4.

The [phone fidelity benchmark](benchmark.md) (D-016) is **paused** by the owner (since
2026-11-22) until a first version the owner is satisfied with exists, at the earliest
after M4. It then runs at the end of every milestone.

---

## Phase 0 — Proof (done)

Every blocking assumption for Phase 1 was tested on the owner's laptop. Steps:
[phases/phase-0.md](phases/phase-0.md); results: `assumptions.md`.

## Phase 1 — Core and command line (built, 0.1.0)

`verone-core` with the engine interface and the container engine; `verone doctor`;
`verone create | start | stop | restart | list | info | reset | delete | open | adb |
install`; image download pinned by digest; automatic return after a restart inside
Android; clean shutdown; adb reachable locally only; tests that boot real phones; Arch
package. Tasks: [phases/phase-1.md](phases/phase-1.md). Added after 0.1.0: Android 12 for
internal tests with the power watcher (D-017), and the `verone open` window fix.

The owner's verdict on 0.1.0 (2026-11-22): not usable as a phone. That led to the
phone-first plan.

## M1 — Two answers on the laptop

Purpose: answer the two questions that decide M2 and M4, without spending money.
Tasks: [phases/m1.md](phases/m1.md).

- **M1a, phone identity (A-24):** which settings make the Play Store treat the system as
  a phone.
- **M1b, lag (A-25):** where the lag between phone and window comes from, and which
  display path is smooth.

Exit test: A-24 and A-25 have results with evidence; the owner has seen both results;
`phone-first-plan.md` states what M2 must build in and which display path M4 uses.

## M2 — Verone Phone, first build

Purpose: Verone's own phone system (D-018). Needs a rented build server (budget: owner).

Deliverables:

- A reproducible build recipe for LineageOS as a phone for the container engine
  (A-26): phone device type, a phone-sized screen set at start (A-24), a 60 Hz screen
  and hardware video compression (A-25), virtual sensors. The modem (A-27) is not needed
  for Google to see a phone and moves to later. See "M1 results" in
  `phone-first-plan.md`.
- LineageOS's own apps and setup screens; settings that cannot work (SIM, mobile data)
  hidden or explained.
- Images published by the project with no Google software inside (D-008), pinned by
  digest like today's images.
- Verone Phone on the newest Android first (LineageOS 24, Android 17); the user chooses
  among the versions Verone offers (D-022).

Exit test: `verone start` boots Verone Phone on the owner's laptop; the owner sees the
modern home screen, the setup screens, and a file downloaded in the browser.

## M3 — Google on Verone Phone

Purpose: the owner's must-have, Google services (D-020).

Deliverables:

- Google's apps added on the user's computer after the user agrees, from a
  better-trusted source than in Phase 0 (risk register). No x86-64 package for Android 16
  or 17 was published as of 2026-11-25 (A-30): find or build one.
- Google's setup screens working (A-28; failed on redroid in A-15).
- Guidance through Google's device-registration page (D-005).

Exit test: the owner signs in with Google; the Play Store offers phone apps (WhatsApp
without "Install on tablet"); Chrome and Gmail work; an app installs from the Play Store.

## M4 — The app, version 0.2

Purpose: the experience for people who never open a terminal. Starts from the M1b
result for the display path.

Deliverables:

- Desktop app (Tauri, D-011): a phone-shaped, movable window with a side toolbar (power,
  volume, rotate, back, home, recent apps, screenshot); sound; keyboard and mouse wheel.
- First run: host check with fixes (including firewalls), choice of Android version (the
  newest is the default, D-022), download of Verone Phone, "Set up Google" as the
  recommended choice, first phone created.
- Phone list: create, rename, start, stop, reset, delete.
- Updating Verone Phone to a newer image without losing the phone's data.
- Install without Docker knowledge: compare Podman (A-11) with a small Verone system
  service set up by the package; choose one.
- Packages: Arch package and one more format for other distributions; interface text
  translatable, English first; no usage data (D-015).

Exit test: a non-technical friend installs one package, follows the first run and
reaches a phone with Google, never opening a terminal. The owner then decides whether
0.2 is the first version that satisfies us; if so, the benchmark resumes.

## M5 — Bridge to the computer

Purpose: the phone works with the computer, only with permission (D-021).

Deliverables: a Verone app inside the phone and a private channel to the desktop app
(A-29); clipboard both ways; files by drag and drop and a shared folder; notifications
on the desktop; links opened across; the laptop's camera (A-16) and microphone;
approximate location. Each off until allowed, with a settings page to change it. The
security limit is stated in the app (privileged container).

Exit test: the owner grants clipboard and files, copies text both ways and drops an APK
that installs; with camera access refused, no app sees a camera.

## M6 — Developer mode

Purpose: developers test on Verone instead of the emulator.

Deliverables: Android Studio and `adb` see the phone; logs, screenshots and screen
recording from the app; APK drop; phone sizes and densities; several phones at once;
snapshots and temporary phones; network conditions (proxy, offline, slow) for one's own
apps; headless mode and a container image for CI; developer guide.

Exit test: a developer friend runs their app from Android Studio on Verone, and a CI
job creates a phone, installs an app, runs its tests and removes the phone.

## L1 — Lock and backups (later)

Verone lock (D-007): encrypted storage (A-09), password, auto-lock; encrypted backup and
restore to a file. Exit test: a backup restores on a second machine; the data on disk is
unreadable without the password.

## L2 — Self-hosted server (later)

`verone serve` with an authenticated API; browser and app connect over an encrypted
connection; users, permissions and an audit log for a team (D-003). Exit test: a remote
phone is used from a browser; an unauthenticated visitor reaches nothing.

## L3 — VM engine (later)

A second engine with its own Android kernel behind the same interface (D-002): real
isolation for security work and for untrusted apps, and the base for Windows. Exit
test: the Phase 1 exit test passes on the VM engine with no change to front-end code.

## L4 — Windows (later)

Native Windows app on the VM engine, without WSL2 (D-001). Exit test: the M4 exit test
passes on Windows 11.

---

## Not scheduled

Ideas kept for later are listed in [future-ideas.md](future-ideas.md). Each needs the
owner's approval before entering a milestone.
