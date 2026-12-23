# BALL HUNT

> A cheerful, original top-down Roblox party game: **Blue cats vs Red cats**, pass the ball, dodge tacklers, steal on touch, and carry it across the other team's line to score.

**Current phase:** Phase 6 — release preparation, delivered for owner review (2026-12-23). Implementation, the Lune automated suite (59/59), the Rojo place build and a Roblox Studio **Play Solo** smoke test are done. Mobile touch controls, multi-client and device checks, and publishing are **not** verified — see [PROJECT_STATUS.md](PROJECT_STATUS.md) and [TESTING.md](TESTING.md).

## What is in this repository?

| File / folder | Purpose |
|---|---|
| `PROJECT_PLAN.md` | Phases, task IDs, acceptance criteria, risks, dependencies, effort estimates and final task status. |
| `PROJECT_STATUS.md` | Honest progress, current phase, verified vs unverified items and next tasks. |
| `WORK_LOG.md` | Chronological record of actions, files changed, checks and errors. |
| `DECISIONS.md` | Confirmed decisions, provisional defaults for the brief's open questions, and owner approvals still needed. |
| `TESTING.md` | Test cases, environment, actual results and evidence. |
| `HANDOFF.md` | Everything another AI or developer needs to continue. |
| `src/shared/` | Pure Luau rules (`MatchSim`), bot AI (`BotBrain`), central tunables (`Config`) and UI tokens (`Theme`). |
| `src/server/` | Arena map (`ArenaBuilder`), voxel cats (`CatFactory`), ball (`BallFactory`), Roblox adapter (`MatchService`) and server boot. |
| `src/client/` | Camera, keyboard/touch input, HUD and sound/particle effects. |
| `tests/` | Lune automated tests (syntax compiles, config, simulation, rules, bots). |
| `scripts/` | Pinned tool bootstrap, build and test helpers. |
| `docs/media/` | Studio Play Solo evidence screenshots and an early sprite preview. |
| `docs/reference/` | Extracted style reference image from the supplied PDF (style direction only — not used as an asset). |
| `build/` | Generated Rojo place file (`BALL_HUNT.rbxlx` is generated and git-ignored; rebuild with one command). |

## Requirements for development

- Windows with **Roblox Studio** installed (used for real runtime checks).
- **Rojo 7.8.1** and **Lune 0.11.2** — fetched into the git-ignored `tools/bin/` by the bootstrap script (network access to GitHub needed once).
- Python 3.12 is optional; it was only used to extract the PDF reference image.

## Setup and run

```powershell
# 1. Fetch pinned local tools (git-ignored)
powershell -ExecutionPolicy Bypass -File scripts/bootstrap-tools.ps1

# 2. Build the Roblox place -> build/BALL_HUNT.rbxlx
powershell -ExecutionPolicy Bypass -File scripts/build.ps1

# 3. Run syntax checks and all Lune automated tests (59 checks)
powershell -ExecutionPolicy Bypass -File scripts/test.ps1

# 4. Open the built place in Roblox Studio and press Play (F5)
#    build/BALL_HUNT.rbxlx
```

## How to play

- **Blue** defends the left (`-X`) goal and attacks the right (`+X`) goal; **Red** defends the right and attacks the left.
- The team holding the ball attacks the opposite goal line. Run across the opponent's score line with the ball to score.
- **Pass** to a teammate with **Space** (PC) or the **PASS** button (mobile): the pass aims along your movement input (or facing when standing still), leads the receiver slightly, can be intercepted by an opponent, and can be caught by any teammate.
- **Steal** by touching the ball carrier. The ball changes hands, the new carrier's team attacks the other way, and a brief grace window plus a steal-back lockout stops instant ping-pong.
- Out of bounds never ends the match or costs possession: cats and the ball are clamped to the pitch/an inset, and loose or passed balls bounce softly off the walls.
- Matches are 3v3 by default (3–5 players per team as humans join); open slots are filled by bots, and a joining human takes over a bot.

### Controls

| Platform | Move | Pass |
|---|---|---|
| PC | WASD or arrow keys | Space (or the on-screen PASS button) |
| Mobile | Virtual joystick (touch in the lower-left area of the screen) | PASS button in the bottom-right |

### What is on screen

Blue/Red score bar with the match clock and match number, a possession chip (`BLUE BALL` / `RED BALL` / `LOOSE BALL` + event flashes), rotating coaching tips, `YOU` / `BALL` world markers, floating `STEAL!` / `GOAL!` announcements, a 3-2-1 kickoff countdown with `GO!`, goals with confetti/sound, and a full-time result panel with the auto-rematch countdown.

## Design at a glance

- **View:** fixed top-down camera (38° FOV) fitted to the viewport; flat 80×45-stud playable pitch, 16×9 checkerboard tiles, all gameplay on the X/Z plane.
- **No Roblox avatars:** `Players.CharacterAutoLoads = false`; every cat is an anchored model built from original pixel-grid voxels and driven by the server-authoritative `MatchSim`. Clients only send a movement vector and pass requests.
- **Art:** original pixel-grid Blue/Red cats, checkerboard grass, wooden fences, goals, trees, bushes and cherry blossoms — all built from parts, no third-party or uploaded assets.
- **Audio:** only built-in Studio `rbxasset://sounds/...` files, pitch/volume adjusted; no uploads.
- **Architecture:** `Config`, `MatchSim` and `BotBrain` are pure Luau (no Roblox APIs) and are tested directly in Lune; `Theme` only returns values.

## Provisional decisions (awaiting owner confirmation)

The brief intentionally leaves several rules open. To deliver a playable end-to-end build, configurable defaults are used and clearly marked **PROVISIONAL** in [DECISIONS.md](DECISIONS.md). The main ones:

- **Match:** 2:00 clock, first to 3 goals; if time expires, the leader wins; a tie is a Draw; automatic rematch after 6 s.
- **Teams:** 3v3 by default, scaling up to 5 humans per team; bots fill open slots.
- **Kickoff:** Blue starts the first match; the conceding team restarts with the ball; first possession alternates each new match.
- **Out of bounds:** clamped players, softly bouncing ball, no throw-ins or losses.
- **Steal/possession tuning:** 0.65 s steal grace after a possession change, 1.1 s steal-back lockout for the dispossessed cat.
- **Speed tiers:** humans 17.5 (carrier 18.7) studs/s; bots 19.0 (carrier 16.9); bots chasing a held ball jockey at 0.85× speed and sprint at 0.99× once the carrier enters their own half.

Change them in `src/shared/Config.luau` once the owner decides. See [DECISIONS.md](DECISIONS.md) for the full table and alternatives.

## Status and limitations

Implementation status, verified checks, known limitations and exact next steps live in [PROJECT_STATUS.md](PROJECT_STATUS.md), [TESTING.md](TESTING.md) and [HANDOFF.md](HANDOFF.md). Nothing is claimed as tested until a test has actually been run and recorded. Verified here: Lune automated tests, Rojo build, and Studio **Play Solo** (desktop keyboard, single client). Not verified: touch/mobile controls at runtime, a multi-client Local Server session, device emulation/real devices, or publishing to Roblox.
