# BALL HUNT — Work Log

Chronological record. Newest entries are appended at the bottom. Every meaningful task records: date, files changed, what changed, why, checks/tests actually performed, results and errors.

## 2026-12-23 — Baseline: inspection and planning (Phase 0)

**Goal:** Understand existing work and environment, extract the brief, write the plan and initial docs before coding.

**Actions**
1. Read the agent prompt text and extracted all 5 pages from `BALL_HUNT_Project_Brief_and_AI_Prompt.pdf` with Python `pypdf`; extracted the page-1 reference image to `docs/reference/`.
2. Inspected `C:\Users\pcuse\roblox game` — empty. Checked git, python, node, Roblox Studio versions, CLI tool availability and GitHub reachability.
3. Initialised a local git repository with `main` branch and created the source/doc/tool folders.
4. Wrote `PROJECT_PLAN.md`, `README.md`, `PROJECT_STATUS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`, `HANDOFF.md` and `.gitignore`.

**Why:** The brief's non-negotiable workflow requires an audit, a plan and honest 0% baseline documentation before implementation. The workspace was empty, so no existing user work was overwritten.

**Checks performed**
- PDF extracted: 5 pages, one embedded image; text confirmed core rules and open decisions.
- Tool/env inspection only; no game code, build or runtime tests yet.

**Errors / caveats**
- The built-in `read` tool could not parse the PDF directly (model input limitation); used `pypdf` successfully instead.
- Initial `npm --version` call hit PowerShell execution policy for `npm.ps1`; npm is not needed for this build.
- Studio is installed but BALL HUNT has not yet been opened or tested in Studio.

**Next task:** Finish Phase 0 project/tooling setup, then Phase 1 map-first prototype.

## 2026-12-23 — Phase 0.3–0.4: git baseline, pinned tools, project mapping and scripts

**Actions**
- Committed the planning baseline as `54f20d6` on `main`.
- Made pinned **Rojo v7.8.1** and **Lune v0.11.2** available in git-ignored `tools/bin/` (Windows x64 binaries from the GitHub releases); `tools/bin/rojo.exe --version` → `Rojo 7.8.1`, `tools/bin/lune.exe --version` → `lune 0.11.2`.
- Wrote `scripts/bootstrap-tools.ps1` (idempotent download/extract of the two pinned tools), `scripts/build.ps1` (`rojo build default.project.json -o build/BALL_HUNT.rbxlx`, prints size, non-zero exit fails), `scripts/test.ps1` (`lune run tests/run`, non-zero exit fails).
- Wrote `default.project.json` mapping `src/shared` → `ReplicatedStorage/BallHunt`, `src/server` → `ServerScriptService/BallHuntServer`, `src/client` → `StarterPlayer/StarterPlayerScripts/BallHuntClient`; later added a `Lighting` node with `"Technology": "Future"` so the built place does not trigger Studio's Compatibility→Voxel migration prompt.
- Updated `.gitignore` to ignore `tools/`, generated place files and lock files under `build/` (`build/.gitkeep` tracked).

**Checks:** both tool version commands succeeded; git baseline commit present.

**Errors:** none.

## 2026-12-23 — Phases 1–4: arena, characters, rules, HUD and client implementation

**Files created**
- Shared (`src/shared/`): `Config.luau` (central provisional tunables + `validate()`), `MatchSim.luau` (pure deterministic rules: phases, clock, movement, passing/catching/interception, stealing, loose balls, clamping/bounce, scoring, kickoff, rematch, snapshots, roster helpers), `BotBrain.luau` (pure bot AI), `Theme.luau` (palette/fonts/pixel cat grids).
- Server (`src/server/`): `ArenaBuilder.luau` (checkerboard pitch, boundary markings, goals, fences, paths, trees, bushes, cherry blossoms — 1718 instances at runtime), `CatFactory.luau` (anchored voxel cats from pixel grids), `BallFactory.luau` (football with shadow), `MatchService.luau` (roster, bots, models, remotes `Move`/`Pass`/`StateSync`/`MatchEvent`/`Notice`/`Ready`, 60 Hz sim / 20 Hz sync, event processing), `init.server.luau` (boot, `CharacterAutoLoads = false`).
- Client (`src/client/`): `CameraController.luau` (fixed top-down camera fitted to aspect), `InputController.luau` (WASD/arrows + Space, lower-left touch joystick, PASS button, 30 Hz move send), `Hud.luau` (score pills, clock, match number, possession chip, rotating tips, countdown/GO/GOAL/result overlays, PASS button, hints, assignments/spectator overlay), `Effects.luau` (built-in Studio sounds, confetti, trail, world markers, floating labels), `init.client.luau` (boot wiring).
- Tests (`tests/`): `run.luau` harness, `helpers.luau`, `spec_config.luau`, `spec_simulation.luau`, `spec_rules.luau`, `spec_bots.luau`.

**Checks:** built `build/BALL_HUNT.rbxlx` with Rojo; ran Lune suite repeatedly during development.

**Errors found and fixed**
- `Config.validate()` had an inverted `ScoreLineInset` vs `BoundsInsetX` check (B-01) — test failed, comparison corrected.
- `MatchSim.removeEntity` wiped the carrier's `pickupBlockedId` (B-02) — loose-ball test failed, fixed.
- `BotBrain.predictBall` used dot-definition/colon-call so `self` was `nil` (B-03) — test failed, changed to colon method.
- Several test expectations/harness details corrected (B-04: config row regex, pass-lead comparison, Draw/run timing, position checks, bot call sites).

## 2026-12-23 — Phase 3.6/5: bot balancing and provisional rule tuning

**Why:** Bot-only matches initially produced endless steal ping-pong (one probe: 3v3 over 123 s ended 0–0 Draw with 177 steals and 1 pass), and after slowing chasers, the opposite problem appeared (4v4 probe with `ChaseSpeedScale = 0.92`: 0 steals, 3 quick Red goals).

**Changes (all in `src/shared/Config.luau` unless noted)**
- Added `StealBackBlockSeconds = 1.1` (O-14) and per-entity `stealReadyAt` in `MatchSim.luau` (`setupKickoff`, `addEntity`, `replaceEntity` preserve, tackle sets dispossessed cat's lockout and clears tackler's).
- Adjusted movement tiers: `HumanSpeed = 17.5`, `HumanCarrierSpeed = 18.7`, `BotSpeed = 19.0`, `BotCarrierSpeed = 16.9`, `Acceleration = 0`.
- Formation became mirror-friendly in X: `{2.5,0}, {-5,-8}, {14,8}, {-14,10}, {9,-4}` (slot 1 kickoff taker, slot 2 forward).
- `BotBrain.luau`: chasing a held ball runs at `ChaseSpeedScale` (0.85), but sprints at `UrgentChaseSpeedScale` (0.99) once the carrier is in the chaser's own half (`carrier.x * attackDir(team) < 2`); sideline dodge decision with `DodgeLookahead = 11.0`, `DodgeLaneWidth = 4.5`, `DodgeSideStep = 5.5`.
- Defaults kept at `TeamSize = 3` (range 3–5), `DurationSeconds = 120`, `ScoreLimit = 3`.
- `MatchService.luau`: `tryAdmitHuman` now replaces the team's **lowest-slot** bot (O-16, slot 1 kickoff taker) instead of the highest-slot bot, so a joining human enters the play immediately; `MatchService:onPlayerAdded` now calls `self:promoteSpectators()` with a colon (B-06).
- Temporary `tests/_probe.luau` was used for bot-pacing measurements and deleted before committing.

**Checks (probe runs, `lune run tests/_probe`, since deleted):** intermediate probes recorded 3v3 `0-0 Draw, 177 steals` at `ChaseSpeedScale = 1.0`; 3v3 `3-0` in 29.1 s at 0.92; 4v4 `0-3` in 21.3 s with 0 steals at 0.92; after the urgent-chase rule, 3v3 `0-3` in 33.2 s (9 passes, 6 catches, 18 steals), 4v4 `3-2` in 47.6 s (40 passes, 23 catches, 17 steals), 5v5 `3-2` in 44.3 s (33 passes, 21 catches, 14 steals). Final suite results are recorded in `TESTING.md`.

**Errors:** none outstanding at the end of this step; "pacing fast / balance not human-playtested" remains a documented provisional caveat.

## 2026-12-23 — Studio runtime verification (Play Solo)

**Actions**
- First Studio inspection showed only sky because the place being viewed was a stale 48 KB placeholder with no working arena/scripts (B-07). Rebuilt from the final sources with `scripts/build.ps1`.
- Ran Studio automation helpers kept outside the repo (`%TEMP%\opencode\shot.ps1`, `click.ps1`, `holdkeys.ps1`, `combo.ps1`) to launch `build/BALL_HUNT.rbxlx`, click Play, capture window screenshots and inject keyboard input. One existing user Studio window ("Place1") was left untouched; only our own Studio PIDs were closed afterwards.
- **Bug found via Studio server log:** `ServerScriptService.BallHuntServer.MatchService:315: attempt to index nil with 'humanOrder'` (from `self.promoteSpectators()` dot-call in `onPlayerAdded`). Fixed to colon call (B-06), rebuilt (160,980 → 161,750 bytes with the `tryAdmitHuman` slot change) and re-ran Studio.
- **Final Studio run (PID 8264, 161,750-byte build):** log showed `[BallHunt] server ready (v0.1.0) - 1718 arena instances` and `[BallHunt] client ready (touchMode=false)`, with no `FLog::CreatorError` lines. Captured frames show the full arena, HUD, countdown, GO, live possession/steal feedback, passes, goals, `BLUE WINS! 3 – 2 RED` result panel and auto-rematch (`MATCH 2` → `MATCH 7` → `MATCH 12`).
- Synthetic input: held `D` for 3000 ms with a Space tap at 1500 ms. First helper attempt failed on a PowerShell byte cast (no input sent); after fixing the cast, the `YOU` cat moved from the centre spot to the right flank and the HUD showed `RED PASS` at 1:57.
- Screenshots copied to `docs/media/`: `studio_countdown.png`, `studio_go_kickoff.png`, `studio_pass_in_flight.png`, `studio_inplay_match.png`, `studio_match_over.png`.

**Why:** The brief requires real Roblox Studio testing and evidence, not just code generation or Lune tests.

**Checks:** see `TESTING.md` T-005/T-006. Studio was then closed and the stale lock file removed.

**Errors:** B-06, B-07, B-08 and helper cast issue — all fixed (B-08: added `Lighting.Technology = Future` to `default.project.json` after the legacy-lighting migration prompt).

## 2026-12-23 — Phase 6: final tests, final build and documentation

**Actions**
- Ran `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` on the final code → exit 0, **59 passed, 0 failed** (14 compiles + 8 config + 14 simulation + 15 rules + 8 bots).
- Ran `powershell -ExecutionPolicy Bypass -File scripts/build.ps1` → `build/BALL_HUNT.rbxlx`, **161,750 bytes**, SHA-256 `9A80DF5ED80664869307AA82E3AE50BEA9A3D8D8992CA56C9FB909A55AF635B1`.
- Updated `README.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`, `HANDOFF.md` with the verified results, provisional values, unverified items and next steps.
- Committed the delivery on `main`.

**Checks:** test run and build above; docs match the repository contents and evidence files.

**Errors / caveats:** mobile/touch controls, other viewport sizes, multi-client Local Server and publishing were **not** verified and are recorded as such. No paid services or uploaded assets were used.

## 2026-12-24 — Master Prompt v2 Part II: Stage 0 and Stage 1

**Actions**
- Read `BALL_HUNT_Master_Development_Prompt(1).pdf` (4 pages) and both embedded reference images; copied them to `docs/reference/`.
- Wrote `PROJECT_PLAN.md` Part II (§9–§21: gap analysis, architecture, 9-stage plan, test plan, decisions D-01…D-12, risks, acceptance mapping) and `PROJECT_PROGRESS.md`; committed as `cbd7c9b` on `visual-redesign` (pushed to `origin/visual-redesign`; `main` untouched at `4b7e7e6`).
- Created branch `3d-redesign` from `cbd7c9b`.
- **Sprite-API spike:** built a minimal probe place (`%TEMP%\opencode\probe`) and ran it in Studio 0.751 Play Solo. First attempt failed on a UTF-8 BOM in the generated script (`U+FEFF` error) and a second run sent F5 to a leftover Studio window; killed stray Studio processes, re-ran cleanly. Results: `AssetService:CreateEditableImage` OK; `WritePixels`/`ReadPixels` are **not** members of `EditableImage` in this build; `WritePixelsBuffer`/`ReadPixelsBuffer` exist; `Content.fromObject` + `ImageLabel.ImageContent` OK; `ResampleMode = Enum.ResamplerMode.Pixelated` OK; `GuiService:GetGuiInset()` = 0,0 in Studio.
- **Config v0.2.0:** 160×96 pitch (20×12 tiles of 8) at world origin z=1600; third-person camera sections (Match/Lobby/Hall/Menu); Kick tunables; `MinTeamSize=1`; new `Lobby`, `Hall`, `Matchmaking` sections; `validate()` updated.
- **MatchSim:** added `requestKick` (loose long kick with cooldown, light drag, self-pickup block, kick attribution window, kick-goal rule for the kicker's team, snapshot fields). Fixed back-wall-vs-goal-line edge case so a kick crossing the score line in the same tick as the wall bounce still counts.
- **New pure modules:** `CameraMath.luau`, `LobbyLogic.luau`, `Matchmaking.luau` (no Roblox APIs).
- **Art generator:** wrote `tools/art/gen_sprites.py` (48×58 chibi Blue/Red cats: Idle 3, Run 4, Kick 3, Pass 3, Celebrate 3 × front/back = 32 frames; 40×34 rugby ball Tilt/TiltAlt/Spin; 17 icons); emits `src/shared/SpriteData.luau` and preview PNGs in `docs/media/stage2_art/`. Fixed missing palette order keys `S` and `W` found by the new sprite spec.
- **Tests:** updated `spec_config`, `spec_simulation`, `spec_rules` for the new pitch/modes/camera; added `spec_world`, `spec_sprites`, `spec_matchmaking`, `spec_kick`; registered them in `tests/run.luau`. Result: **94 passed, 0 failed**.

**Checks:** see `TESTING.md` T-008 (Stage 1 Lune + probe); evidence committed on `3d-redesign`.

**Errors:** B-10 BOM in probe script; B-11 leftover Studio window stole F5; B-12 `WritePixels` removed from EditableImage API (use `WritePixelsBuffer`); B-13 palette order missing `S`/`W`; B-14 kick cleared on wall bounce before goal check; B-15 `LobbyLogic` used `script.Parent` (broke Lune require) — all fixed.

## 2026-12-24 - Master Prompt v2 Part II: Stage 2 (sprites in engine)

**Actions**
- Wrote `src/shared/SpriteAnimator.luau` (pure) + `tests/spec_animator.luau`; registered in `tests/run.luau` (now also compiles `viewer/src/**.luau`).
- Wrote `src/spritekit/SpriteFactory.luau` (EditableImage rasteriser, per-frame cache, `getFrame`/`applyToLabel`/`newImageLabel`/`isAvailable`/`clearCache`, team-coloured card fallback) and `src/spritekit/SpriteEntity.luau` (upright billboard quad + SurfaceGui + ground shadow, facing front/back, setMoving/play/setStaticFrame/setBallFrame, faceCamera, setPosition, destroy).
- Added `StarterPlayerScripts.SpriteKit` (`src/spritekit`) to `default.project.json`.
- Built temporary viewer place (`viewer/`, built to `%TEMP%\opencode\SpriteViewer.rbxlx`): 4 phases (hero, blue sheet, red sheet, icons), keys 1-4 pin, 5 resumes auto-cycle.
- Studio Play Solo run #1: crashed at viewer line 80 (`Text` is not a valid member of `ImageLabel`, SpriteFactory fallback). Fixed `SpriteFactory.applyToLabel` fallback (no `.Text` on ImageLabel).
- Studio Play Solo run #2 (PID 6520, log `0.751.0.7511598_20261224T163055Z_Studio_4843D_last.log`): `[BallHunt] viewer READY`, `sprites=true`; captured `docs/media/stage2_art/studio_viewer_{hero,blue_sheet,red_sheet,icons}.png` with `holdkeys.ps1`/`shot.ps1`.
- Updated `PROJECT_PROGRESS.md`, `TESTING.md`, `ARCHITECTURE_AND_CONTROLS.md`, `DECISIONS.md` (D-15 visual checkpoint).

**Checks:** 105/105 Lune tests; Studio in-engine screenshots inspected (pixel cats front/back all frames, ball Tilt/TiltAlt/Spin, icons).

**Errors:** (1) `ImageLabel` has no `Text` member - fallback card is now colour-only. (2) `capture_viewer.ps1` log polling via `ReadAllText` never detected READY (lock / encoding) - kept looping until timeout; replaced by manual `holdkeys.ps1` + `shot.ps1` for this run. (3) First Studio log check showed stale READY from an old session - always pick the newest log and verify timestamp.

## 2026-12-25 — Master Prompt v2 Part II: Stages 3–8 (uncommitted)

**Actions**
- Main menu: `src/client/MenuGui.luau` (wordmark + ball sprite, hero cats, Play / Settings / Profile, tagline); client boots into `menu` phase and Play fires the `Play` remote.
- Lobby/hall: `src/server/LobbyBuilder.luau` (plaza, PLAY portal, signs, pad, trees, fences, signboard, neon hall) + server-authoritative lobby/hall walking in `MatchService` using `LobbyLogic`; portal trigger → hall.
- Mode select / matchmaking: `src/client/ModeSelectGui.luau` (five cards 1v1–5v5 with cat faces, counts/status, JOIN/LEAVE, BACK TO PLAZA; landscape/portrait layouts) wired to `Matchmaking.luau` queues, bot backfill with `[BOT]` names, FIFO ready queue, `stadium_busy`.
- Stadium and camera: `src/server/StadiumBuilder.luau` (160×96 pitch, goals/nets, stands/crowd, floodlights, banners, trees), `CameraController` + `CameraMath` third-person follow/orbit.
- Match: Kick remote + E key / KICK button, rebuilt `Hud` (cat-face scoreboard, timer, joystick, KICK/PASS, hints, result overlay), `Effects` zone offset, `WorldRenderer` match snapshots/animations, `InputController` camera-relative movement and camera drag.
- Studio Play Solo runs (PC, Studio 0.751): screenshots of menu, lobby, hall, 1v1 match HUD, and phone-emulation lobby; copied to `docs/media/stage3_9/`.
- Published sprite fallback: `SpriteFactory.luau` fallback now draws the pixel grid as pooled `Frame`s (`buildRects`/`getRects`/`drawPixelArt`/`hidePixelArt`, attribute `SpriteRenderMode`); forced-fallback Studio run passed (see `TESTING.md` T-010 and `docs/media/fallback_pixels_studio.png`).

**Checks:** Lune 110/110; Rojo build OK (450,548 bytes before the 12-26 edit); Studio screenshots inspected.

**Errors:** published-place sprite fallback (D-16, T-010); hall header overlap and "YOU" tag over cards (D-17, T-011, fixed 2026-12-26).

## 2026-12-26 — Stage 9 fixes and documentation

**Actions**
- `src/client/ModeSelectGui.luau`: header row moved below the Roblox top bar (landscape title y=70, Back y=74, subtitle y=128; portrait Back y=76, title y=152, subtitle y=214, cards from y=272).
- `src/client/WorldRenderer.luau`: new `setNameTagsEnabled`; floating name tags hidden while in the hall so the "YOU" tag does not cover a mode card.
- Copied Studio evidence into `docs/media/stage3_9/`; rewrote `PROJECT_PROGRESS.md`; updated `ARCHITECTURE_AND_CONTROLS.md`, `TESTING.md` (T-009…T-011), `DECISIONS.md` (D-16, D-17), `PROJECT_STATUS.md`.

**Checks:** `./tools/bin/lune.exe run tests/run` → 110 passed, 0 failed; `rojo build` → OK, 451,313 bytes, SHA-256 `cad82b39…ad11a5`.

**Not verified at that time:** hall after header fix in Studio; touch match; Local Server multi-client; live published place.

## 2026-12-26 (later) — Studio re-check of the hall header fix

**Actions**
- Opened `build/BALL_HUNT.rbxlx` (451,313 bytes) in Studio 0.751 Play Solo (desktop, "Current device"): F5 → menu → click Play → lobby → hold W into the PLAY portal → hall. Log `0.751.0.7511605_20261226T114435Z_Studio_9F65E_last.log`.
- Saved the screenshot as `docs/media/stage3_9/stage5_hall_after_header_fix.png`.
- Updated `PROJECT_PROGRESS.md`, `TESTING.md` (T-009 table, T-011), `DECISIONS.md` (D-17), `ARCHITECTURE_AND_CONTROLS.md`, `PROJECT_STATUS.md`.

**Result:** PASS. Back button, title "MATCHMAKING HALL" and subtitle are below the Roblox top-bar buttons; no floating "YOU" tag in the hall; blue cat sits on the hall floor without covering a mode card; all five cards and JOIN QUEUE buttons readable. Log: `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`; no game script errors.

**Minor / not verified:** subtitle line crosses the 3D wall sign text behind it (a little noisy, still readable); portrait/list layout of the hall not re-checked; touch match, Local Server multi-client, live published place still NOT RUN.

## 2026-12-26 (later) — UPDATED PDF §15 Goal Celebration & Kickoff Reset

- Audited the new 16-page PDF; found the old `GoalPause` (2 s, ball parked) did not meet §15. Backup: commit `b6d0808`, tag `backup-pre-goal-reset`, file `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx`.
- Created the requested plan docs: `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`; updated `PROJECT_STATUS.md`, `PROJECT_PROGRESS.md`, `DECISIONS.md` (D-18), `TESTING.md` (T-012), `ARCHITECTURE_AND_CONTROLS.md`.
- Changed: `src/shared/Config.luau` (GoalCelebrationSeconds 1.2, KickoffResetSeconds 3.0, KickoffProtectRadius 7.0, FormationReset, validate checks), `src/shared/MatchSim.luau` (new phases, `startKickoffReset`, `updateKickoffReset`, snapshot `goalReset`, `goal_reset` event), `src/client/Hud.luau` (goal overlay), `src/client/WorldRenderer.luau` (goal shield), `src/client/Effects.luau` (countdown ticks, `goal_reset` sound), `src/client/init.client.luau` (banner from snapshot).
- Tests: added `tests/spec_goal_reset.luau`; updated `spec_rules`, `spec_kick`, `spec_bots`, `spec_config`, `tests/run.luau`. Result: **115 passed, 0 failed**.
- Build: 463,265 bytes, SHA-256 `280d13de…0148d94`.
- Studio Play Solo (PC, 1280×697): 1v1 match from the hall queue; captured Red goal: GOAL! + RED SCORED!, 3s → 2s → 1s + "No one can reach the ball!", cyan shield, score 0–1, resume at 1:54. First capture showed the local cat hiding the centre ball; moved reset spot slot 1 to z=6 so the ball stays visible, reran tests and Studio. Preview saved as `docs/media/stage3_9/stage10_goal_reset_preview.png` (reset frame) and `stage10_goal_celebration.png`.
- Not run: Local Server multi-client, phone match, performance profile, published place.
