# BALL HUNT

> A cheerful, original top-down Roblox party game: **Blue cats vs Red cats**, pass the ball, dodge tacklers, steal on touch, and carry it across the other team's line to score.

**Current phase:** Phase 0 — planning and setup has just been written; implementation has not started yet. See [PROJECT_STATUS.md](PROJECT_STATUS.md) for the live status.

## What is in this repository?

| File / folder | Purpose |
|---|---|
| `PROJECT_PLAN.md` | Phases, task IDs, acceptance criteria, risks, dependencies, effort estimates. |
| `PROJECT_STATUS.md` | Honest progress, current phase, next tasks and blockers. |
| `WORK_LOG.md` | Chronological record of actions, files changed, checks and errors. |
| `DECISIONS.md` | Confirmed decisions, provisional defaults for the brief's open questions, and owner approvals still needed. |
| `TESTING.md` | Test cases, environment, actual results and evidence. |
| `HANDOFF.md` | Everything another AI or developer needs to continue. |
| `src/` | Luau source (shared rules, server, client). |
| `tests/` | Lune automated tests. |
| `scripts/` | Tool bootstrap, build and test helpers. |
| `docs/reference/` | Extracted reference image from the supplied PDF (style direction only). |
| `art/` | Original art sources/previews for the game's procedural sprites. |
| `build/` | Generated Rojo place files (git-ignored). |

## Requirements for development

- Windows with **Roblox Studio** installed (used for real runtime checks).
- **Rojo 7.8.1** and **Lune 0.11.2** (fetched into `tools/bin/` by the bootstrap script).
- Python 3.12 is optional and only used for extracting the PDF reference image / generating art previews.

## Setup (after implementation)

```powershell
# 1. Fetch pinned local tools (git-ignored)
powershell -ExecutionPolicy Bypass -File scripts/bootstrap-tools.ps1

# 2. Build the Roblox place
powershell -ExecutionPolicy Bypass -File scripts/build.ps1

# 3. Run automated checks
powershell -ExecutionPolicy Bypass -File scripts/test.ps1

# 4. Open the built place in Roblox Studio (or use `rojo serve` + the Rojo plugin)
#    build/BALL_HUNT.rbxlx
```

## Design at a glance

- **View:** fixed top-down camera; flat 80×45-stud playable pitch; all gameplay happens on the X/Z plane.
- **Teams:** Blue (defends left/−X, attacks right/+X) and Red (defends right, attacks left), 3–5 per side.
- **Rules:** carry, pass, steal on touch, reach the opponent's scoring line to score. Out-of-bounds never ends the match.
- **Art:** original pixel-grid cats built from part voxels, checkerboard grass, wooden fences, goals, trees and cherry blossoms — no third-party or copyrighted assets.
- **Controls:** PC — WASD/arrows to move, Space to pass. Mobile — left joystick, right Pass button.
- **HUD:** Blue/Red scores, match timer, clock, possession indicator, contextual tip, countdown, goal and result overlays.

## Provisional decisions (awaiting owner confirmation)

The brief intentionally leaves several rules open. To deliver a playable end-to-end build autonomously, configurable defaults are used and clearly marked **PROVISIONAL** in [DECISIONS.md](DECISIONS.md): 2-minute matches, first to 3 or leader at full time (draw if tied), 3v3 bots filling open slots up to 5 humans/side, clamped out-of-bounds with soft ball bounces, and automatic rematches. Change them in `src/shared/Config.luau` once the owner decides.

## Status and limitations

Implementation status, verified checks, known limitations and exact next steps live in [PROJECT_STATUS.md](PROJECT_STATUS.md), [TESTING.md](TESTING.md) and [HANDOFF.md](HANDOFF.md). Nothing is claimed as tested until a test is actually run and recorded.
