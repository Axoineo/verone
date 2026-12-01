# Verone documentation

This folder is the single source of truth for the project. The owner and all agents
work from it.

## Read in this order

| Document | What it answers | Status |
|---|---|---|
| [phone-first-plan.md](phone-first-plan.md) | **The current direction (2026-11-25):** how Verone becomes an easy, light, smooth phone with Google. Read this first. | Accepted (D-018 to D-021) |
| [vision-and-scope.md](vision-and-scope.md) | What Verone is, who it is for, what it will never do. | Approved baseline |
| [decisions.md](decisions.md) | What has been decided, by whom, and why. | Live log; all current entries accepted |
| [architecture.md](architecture.md) | How Verone is put together. | Current for version 0.1 |
| [roadmap.md](roadmap.md) | The milestones in order, their outcomes and exit tests. | In use (rewritten 2026-11-25) |
| [assumptions.md](assumptions.md) | What the design depends on, what has been tested, known risks. | Live register |
| [phases/phase-0.md](phases/phase-0.md) | Step-by-step proof tests for Phase 0. | Ready for owner review |
| [phases/phase-1.md](phases/phase-1.md) | Executable task plan for Phase 1: 18 tasks with acceptance tests. | Built 2026-11-15 |
| [m2-build-server.md](m2-build-server.md) | Options and costs for the rented build server that M2 needs. | Decided 2026-11-29: Google Cloud free trial |
| [phases/m2.md](phases/m2.md) | Task plan for milestone M2: the first Verone Phone build. | Started 2026-11-29 |
| [phases/m1.md](phases/m1.md) | Task plan for milestone M1: phone identity and lag, measured on the laptop. | Done 2026-11-27 |
| [user-guide/cli.md](user-guide/cli.md) | Every command, option, exit code and known limit of version 0.1. | Current |
| [benchmark.md](benchmark.md) | How close Verone and other virtual Android systems are to a real phone, and how that is measured. | Accepted (D-016); paused by the owner 2026-11-22 |
| [design/android-12-power.md](design/android-12-power.md) | How restart and power-off inside Android 12 are made to work. | Accepted (D-017) |
| [future-ideas.md](future-ideas.md) | Ideas not yet scheduled. Not to be built until approved. | Live backlog |

## Still to be written

| Document | Written when |
|---|---|
| `phases/<id>.md`: task lists for M2 onwards | Before each milestone starts |
| More of `user-guide/` (the desktop app) | During M4 and M5 |
| `developer-guide/` | During M6 |

## Rules for agents

1. Read `vision-and-scope.md` and `decisions.md` before any task.
2. Work only from the current milestone's task file (`phases/m2.md` since 2026-11-29). Do not start work from a later milestone.
3. A task is finished when its acceptance test passes, and not before. Record what was run and what happened.
4. Never depend on an assumption marked "untested" in `assumptions.md`. Test it first and record the result.
5. If a task conflicts with a decision or the scope, stop and ask the owner. Do not work around it.
6. Small improvements inside a task are welcome. New features, new dependencies and changes of approach go to the owner first.
7. Nothing that spoofs a device identity or bypasses integrity checks is ever added (D-005).
8. Write for the next reader: plain language, exact commands, no unexplained shorthand.
