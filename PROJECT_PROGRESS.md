# BALL HUNT — Project Progress (Master Prompt v2 / 3D redesign)

> **Purpose:** tracker required by `BALL_HUNT_Master_Development_Prompt(1).pdf` — completed work, pending tasks, known bugs, modified files, test evidence and exact next steps, so another agent can continue without guessing.
>
> **Rule:** nothing is marked done without an executed test/observation recorded here. Statuses: `NOT STARTED` · `IN PROGRESS` · `DONE (Auto)` · `DONE (Studio)` · `DONE (PC)` · `PARTIAL` · `BLOCKED` · `NOT RUN`.
>
> **Last updated:** 2026-12-24 (Stage 1 complete; Stage 2 in progress)
> **Current gate:** **Stage 2 owner visual-approval checkpoint** — preview art exists (`docs/media/stage2_art/`), in-game sprite viewer + Studio screenshots pending before asking the owner: *"Is this visual design suitable, or would you like me to change it?"*
> Related docs: [PROJECT_PLAN.md](PROJECT_PLAN.md) (Part II §9–§21), [ARCHITECTURE_AND_CONTROLS.md](ARCHITECTURE_AND_CONTROLS.md), [PROJECT_STATUS.md](PROJECT_STATUS.md) (Part I delivery), [TESTING.md](TESTING.md), [DECISIONS.md](DECISIONS.md), [WORK_LOG.md](WORK_LOG.md), [HANDOFF.md](HANDOFF.md).

## 1. Stage overview

| Stage | Scope | Status | Evidence |
| --- | --- | --- | --- |
| 0 | Read PDF v2 + references, audit repo, write plan + this tracker | **DONE (analysis/plan)** | `PROJECT_PLAN.md` Part II, `docs/reference/master_prompt_v2_*.png` |
| 1 | Branch `3d-redesign`, sprite-API spike, new pure rules/config modules + tests | **DONE (Auto)** (EditableImage API probed in Studio) | 94/94 Lune tests; Studio probe log `0.751.0.7511598_20261224T160353Z_Studio_82666_last.log` |
| 2 | Cat & rugby-ball pixel-art prototype + sprite pipeline (**owner visual gate**) | **IN PROGRESS** — `tools/art/gen_sprites.py` emits `src/shared/SpriteData.luau`; previews in `docs/media/stage2_art/`; client `SpriteFactory`/`SpriteAnimator` + Studio screenshots + owner question pending | `docs/media/stage2_art/preview_*.png` |
| 3 | Main menu (Play / Settings / Profile, logo, hero cats) | NOT STARTED | — |
| 4 | 3D lobby/victory plaza + PLAY portal + matchmaking hall + walking cat | NOT STARTED | — |
| 5 | Mode selection (1v1–5v5) + queue/matchmaking with labelled bots | NOT STARTED (pure `Matchmaking.luau` done in Stage 1) | `tests/spec_matchmaking.luau` |
| 6 | Large 3D stadium + third-person match camera + retune | NOT STARTED (Config 160×96 + `CameraMath.luau` done in Stage 1) | `tests/spec_world.luau` |
| 7 | Core 3D match loop: kick, camera-relative controls, HUD, result → lobby | NOT STARTED (`MatchSim:requestKick` done in Stage 1) | `tests/spec_kick.luau` |
| 8 | Animations (Idle/Run/Kick/Pass/Celebrate, front/back) + polish | NOT STARTED (32 cat frames + 3 ball frames generated) | `SpriteData.luau` |
| 9 | Mobile/PC QA, multi-client tests, docs, handoff | NOT STARTED | — |

## 2. Current repository state (2026-12-24, verified)

- **Branch:** `3d-redesign` (created off `visual-redesign` @ `cbd7c9b`); `visual-redesign` pushed to `origin/visual-redesign`; **`main` untouched at `4b7e7e6`**.
- **Automated tests (re-run 2026-12-24):** `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` → **94 passed, 0 failed** (syntax compile of all 12 `.luau` files + 8 specs).
- **Config:** `Config.Version = "0.2.0"`.
- **Studio probe (Stage 1 spike, Play Solo in Studio 0.751):**
  - `AssetService.CreateEditableImage` exists; `AssetService:CreateEditableImage({ Size = Vector2.new(4, 4) })` returns an `EditableImage`.
  - **`WritePixels` / `ReadPixels` are NOT valid members** of `EditableImage` in this Studio build (old API removed).
  - **`WritePixelsBuffer` / `ReadPixelsBuffer` exist and are functions** → use `WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), buffer)`.
  - `Content.fromObject(img)` works; `ImageLabel.ImageContent = Content.fromObject(img)` works (`Content{SourceType=Object, Object=EditableImage}`).
  - `Enum.ResamplerMode.Pixelated` exists; `ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated` works.
  - `GuiService:GetGuiInset()` returns `0, 0` in Studio Play Solo (must still be used for mobile safe areas).
  - Probe log: `%LOCALAPPDATA%\Roblox\logs\0.751.0.7511598_20261224T160353Z_Studio_82666_last.log` (`[Probe]` lines).
- **Studio automation note:** close ALL `RobloxStudioBeta` processes before running `studio_launch.ps1`; if two Studio windows with the same place title exist, the F5 Play key can go to the wrong window and no Play session starts. Also avoids BOM (`EF BB BF`) in generated Luau files.

## 3. Completed work (Stage 1)

- **Branch & docs:** created `3d-redesign`; wrote `ARCHITECTURE_AND_CONTROLS.md` skeleton; created `tools/art/gen_sprites.py`.
- **Config.luau v0.2.0** (pure, validated):
  - Arena: 160×96 pitch, 8-stud tiles (20×12), `ScoreLineInset=1.2`, `BoundsInsetX=1.0`, `BoundsInsetZ=1.2`, `Origin={0,0,1600}`.
  - `Camera`: third-person orbit configs for Match/Lobby/Hall/Menu + `YawSensitivity`/`PitchSensitivity` (replaces old fixed top-down camera config).
  - Ball: `KickSpeed=62`, `KickCooldownSeconds=1.2`, `KickFlightSeconds=2.2`, `KickDrag=0.9`, `KickPickupBlockSeconds=0.4`.
  - Match: `MinTeamSize=1`, `MaxTeamSize=5` (modes 1v1–5v5).
  - New sections `Lobby` (speed, bounds, spawn, backSpawn, portal), `Hall` (origin z=220, bounds, spawn), `Matchmaking` (modes 1..5, bot backfill delay 8 s, bot names, `" [BOT]"` suffix, result timer, sync rates).
  - `validate()` updated for 1..5 team sizes, kick values, matchmaking modes, third-person camera orbit bounds.
- **MatchSim.luau** (pure rules engine):
  - New `requestKick(id)`: carrier-only, live-play-only, cooldown-gated (`kickReadyAt`), aims along input (normalised) or facing, light `KickDrag` while attributed, short self-pickup block, `kick` event.
  - Kick attribution `ball.kick = {fromId, team, time}` with `KickFlightSeconds` expiry; cleared on pickup/catch/pass/steal/bounce/countdown/goal; restarted at countdown and on `clearEntities`.
  - Kick goals: a kicked ball crossing the opponent score line while attributed scores once for the kicker's team (`goal` event gains `viaKick = true`, `playerId = kicker`). Fixed edge case where the ball hits the back wall in the same tick as crossing the line (attribution kept for the immediate `checkKickGoal`).
  - Snapshot `ball` adds `kicked`, `kickerTeam`, `kickerId`, `arc`.
- **New pure modules:**
  - `CameraMath.luau` — orbit offset/pose, camera-relative `moveVector`, pitch clamp, follow smoothing alpha, `aimPoint` ball bias, `defaultMatchYawDeg(team)` (Blue −90, Red +90).
  - `LobbyLogic.luau` — bounds clamp, normalised zone step, portal trigger test, hall-local ↔ world conversion (config passed in; no Roblox APIs).
  - `Matchmaking.luau` — per-mode queues (capacity 2×mode), join/leave, duplicate/bad-mode/queue_full errors, bot backfill after delay with `" [BOT]"` names, real-player replaces waiting bot, ready queue FIFO across modes, `stadium_busy` handling, `getInfo`/`getAllInfo`, `clear`.
  - `SpriteData.luau` (generated by `tools/art/gen_sprites.py`) — 32 cat frames (Idle 3/Run 4/Kick 3/Pass 3/Celebrate 3 × front/back, 48×58), 3 ball frames (Tilt/TiltAlt/Spin, 40×34), 17 UI/effect icons, Blue/Red palettes (17 keys each), ball + icon palettes, animation metadata.
- **Tests (94 total, 0 failed):** new `spec_world.luau` (camera math + lobby logic), `spec_sprites.luau` (grid sizes, all 32 frames rectangular, palette completeness, distinct team colours, icons), `spec_matchmaking.luau` (10 cases: capacities, join/leave, queue_full, bot backfill/labelling, backfill off, stadium busy, FIFO, bot swap, clear), `spec_kick.luau` (9 cases: guards/cooldown, aim, expiry, kick goal once, back-wall goal, own-end no-goal, pickups clear attribution, kicker self-block); updated `spec_config.luau` for new arena/modes/camera/lobby values; updated `spec_simulation`, `spec_rules` movement durations for the larger pitch; registered all specs in `tests/run.luau`.
- **Art generator:** `tools/art/gen_sprites.py` now emits `src/shared/SpriteData.luau` + `docs/media/stage2_art/preview_icons.png` (plus earlier previews). Fixed palette key omissions (`S` scarf-dark, `W` white-shade).

## 4. Completed work (Stage 2)

- **Pixel art:** `tools/art/gen_sprites.py` emits `src/shared/SpriteData.luau` ? 32 cat frames (Idle 3 / Run 4 / Kick 3 / Pass 3 / Celebrate 3 ? front + back, 48?58), 3 ball frames (Tilt / TiltAlt / Spin, 40?34), 17 icons, Blue/Red/ball/icon palettes. Offline previews: `docs/media/stage2_art/preview_hero.png`, `preview_back.png`, `preview_blue_frames.png`, `preview_red_frames.png`, `preview_icons.png`.
- **`src/shared/SpriteAnimator.luau`** (pure, Lune-tested in `tests/spec_animator.luau`): Idle/Run loops, one-shot Kick/Pass/Celebrate with hold then revert to base; front/back hysteresis (?0.12) from facing dot; ignores NaN and unknown actions.
- **`src/spritekit/SpriteFactory.luau`:** rasterises `SpriteData` grids into an RGBA `buffer` ? `AssetService:CreateEditableImage({Size})` ? `WritePixelsBuffer` ? `Content.fromObject(img)` ? `ImageLabel.ImageContent` with `Enum.ResamplerMode.Pixelated`; caches one EditableImage per frame (`getFrame`, `applyToLabel`, `newImageLabel`, `isAvailable`, `clearCache`). Graceful fallback = team-coloured card (ImageLabel has no `Text` member ? fixed after the first viewer run failed on that line).
- **`src/spritekit/SpriteEntity.luau`:** upright billboard quad Part + SurfaceGui/ImageLabel (cats 0.085 studs/px, ball 0.075) + ground shadow disc; `setPosition`, `faceCamera`, `setTeam`, `setFacingDot`, `setMoving`, `play`, `setStaticFrame`, `setBallFrame`, `update`, `setVisible`, `destroy`.
- **Stage-2 viewer (not shipped gameplay):** `viewer/default.project.json`, `viewer/src/server/init.server.luau`, `viewer/src/client/init.client.luau` ? 4-phase viewer (hero / blue sheet / red sheet / icons), built with `rojo build viewer -o %TEMP%\opencode\SpriteViewer.rbxlx`.
- **Studio in-engine evidence (Play Solo, Studio 0.751, log `0.751.0.7511598_20261224T163055Z_Studio_4843D_last.log`):** `[BallHunt] viewer READY`, `sprites=true` for all phases; screenshots `docs/media/stage2_art/studio_viewer_hero.png`, `studio_viewer_blue_sheet.png`, `studio_viewer_red_sheet.png`, `studio_viewer_icons.png` show crisp pixel-art blue/red cats (front + back, all action rows) and the cream/navy/orange rugby ball rendered as real 3D billboards through EditableImage. Icons sheet screenshot is slightly cropped at the top of the frame grid (viewer framing only, not an asset defect ? offline `preview_icons.png` shows all 17 icons).
- **Tests:** 105 passed, 0 failed (includes `spec_animator` + compile of `viewer/src`).
- **Notes:** `SpriteFactory.luau` requires `Script.Parent.SpriteData` (Rojo maps `src/spritekit` ? `StarterPlayerScripts.SpriteKit`, with `SpriteData`/`SpriteAnimator` placed next to it ? see `default.project.json`).

## 5. Pending tasks (high level — see plan §15)

- Stages 3–9: Main Menu GUI; 3D Lobby/Victory Plaza + PLAY portal + neon Matchmaking Hall with walking cat; Mode Select GUI (1v1–5v5) + server queues/remotes; large 3D StadiumBuilder (pitch 160×96, goals + checkered nets, stands/crowd, floodlights, banners, cherry/green trees, bushes, flowers, fences); third-person CameraController + camera-relative InputController (PC + mobile) + Kick; rebuilt Reference-B HUD (cat-face scoreboard, timer, joystick, Pass/Kick buttons, result overlay → lobby); animations/effects polish; mobile/PC QA, Local Server multi-client attempt, docs & handoff.

## 6. Known bugs / limitations at this point

- **No Part II gameplay feature is wired into Roblox yet** — menu, lobby, portal, mode selection, queue, 3D world, third-person camera, Kick UI, modes 1v1/2v2/4v4 are unimplemented in the running game. Stage 1 delivered pure modules + tests only.
- Existing `Theme.CatRows`/`CatFactory`/`BallFactory`/`ArenaBuilder`/`MatchService`/`Hud` still run the old top-down 90×55 game; the arena Config change to 160×96 means the existing `ArenaBuilder` and old camera (if still using old config keys) are **temporarily out of sync** until Stages 4/6/7 replace them.
- `spec_config` still checks legacy `Theme.CatRows` (21×23) because the old `CatFactory` fallback still uses it; remove when the fallback is finalised in Stage 2.
- Real physical mobile device testing unavailable (owner-side, `NOT RUN`); Local Server multi-client automation not yet verified (`NOT RUN`).
- Studio automation is slow (Studio needs ~1–4 min to load) and needs a single Studio process; probe succeeds only after killing stray Studio processes.

## 7. Test results log (append per stage)

| Date | Stage | Check | Result | Evidence |
| --- | --- | --- | --- | --- |
| 2026-12-24 | 0 | `scripts/test.ps1` baseline (pre-Plan v2 code) | **59 passed, 0 failed** | terminal output; details in `TESTING.md` |
| 2026-12-24 | 0 | PDF v2 extraction | 4 pages, 2 embedded images extracted & inspected | `docs/reference/master_prompt_v2_*.png` |
| 2026-12-24 | 1 | Studio API probe (Play Solo, Studio 0.751) | `CreateEditableImage` OK; `WritePixelsBuffer`/`ReadPixelsBuffer` OK; `WritePixels`/`ReadPixels` missing; `Content.fromObject` + `ImageLabel.ImageContent` OK; `ResamplerMode.Pixelated` OK | `0.751.0.7511598_20261224T160353Z_Studio_82666_last.log` `[Probe]` lines |
| 2026-12-24 | 1 | `scripts/test.ps1` after Stage 1 modules | **94 passed, 0 failed** | terminal output; `TESTING.md` |
| 2026-12-24 | 2 | `python tools/art/gen_sprites.py` | 32 cat frames + 3 ball frames + 17 icons emitted; previews rendered | `src/shared/SpriteData.luau`, `docs/media/stage2_art/` |
| — | 2–9 | (to be filled after each stage) | — | — |

## 8. Exact next steps

1. **Finish Stage 2:** write `src/client/SpriteFactory.luau` (EditableImage rasteriser using `WritePixelsBuffer`, pixelated ImageLabel, fallback), `SpriteAnimator.luau` / `SpriteEntity.luau`, a minimal Stage-2 viewer hook for Studio screenshots, capture genuine Studio screenshots into `docs/media/stage2_art/`, update `PROJECT_PROGRESS.md`/`TESTING.md`/`WORK_LOG.md`.
2. **Owner visual checkpoint:** show cats + rugby ball preview/screenshots and ask exactly: *"Is this visual design suitable, or would you like me to change it?"* If no reply within 10 minutes, record approval as *assumed-by-timeout* (not explicit) in `DECISIONS.md` and continue.
3. **Stage 3:** `MenuGui.luau` (BALL HUNT logo, rugby ball, blue/red cats, Play/Settings/Profile, tagline), client flow enum Menu → Lobby → Hall → Match; server `Players.CharacterAutoLoads=false` world state.
4. **Stage 4–7** per `PROJECT_PLAN.md` §15; update this file and other docs after every stage, commit at each milestone on `3d-redesign`.
