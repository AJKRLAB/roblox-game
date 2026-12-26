# BALL HUNT — Project Progress (Master Prompt v2 / 3D redesign)

> **Purpose:** tracker required by `BALL_HUNT_Master_Development_Prompt(1).pdf` — completed work, pending tasks, known bugs, modified files, test evidence and exact next steps.
>
> **Status words:** `NOT STARTED` · `IN PROGRESS` · `DONE (Auto)` · `DONE (Studio)` · `PARTIAL` · `BLOCKED` · `NOT RUN`. Nothing is marked done without a recorded test or observation.
>
> **Last updated:** 2026-12-26 (Stages 3–8 implemented and seen in Studio; hall header fix confirmed in Studio; Stage 9 partly done)
> **Current gate:** Stage 9 — mobile/touch match check, Local Server multi-client check, live published-place check. Publishing is owner-only.
> Related docs: [PROJECT_PLAN.md](PROJECT_PLAN.md) (Part II §9–§21), [ARCHITECTURE_AND_CONTROLS.md](ARCHITECTURE_AND_CONTROLS.md), [PROJECT_STATUS.md](PROJECT_STATUS.md), [TESTING.md](TESTING.md), [DECISIONS.md](DECISIONS.md), [WORK_LOG.md](WORK_LOG.md), [HANDOFF.md](HANDOFF.md).

## 1. Stage overview

| Stage | Scope | Status | Evidence |
| --- | --- | --- | --- |
| 0 | Read PDF v2 + references, audit repo, write plan + tracker | **DONE** | `PROJECT_PLAN.md` Part II, `docs/reference/` |
| 1 | Branch `3d-redesign`, sprite-API spike, pure rules/config modules + tests | **DONE (Auto)** | 94/94 Lune tests at that time; Studio probe log |
| 2 | Cat and rugby-ball pixel-art pipeline + Studio sprite viewer | **DONE (Studio)**; owner approved the art explicitly (see `DECISIONS.md` D-15) | `docs/media/stage2_art/` (`studio_viewer_*.png`) |
| 3 | Main menu (Play / Settings / Profile, logo, hero cats, tagline) | **DONE (Studio)** — Settings and Profile panels are built in `MenuGui`; Shop is deferred (D-10) | `docs/media/stage3_9/stage3_menu.png` |
| 4 | 3D lobby/victory plaza, PLAY portal, matchmaking hall, walking cat | **DONE (Studio)** | `docs/media/stage3_9/stage4_lobby.png`, `stage6_lobby_pad.png` |
| 5 | Mode selection (1v1–5v5) + queue/matchmaking with labelled bots | **PARTIAL** — hall + 5 mode cards seen in Studio, header layout fix confirmed 2026-12-26; queue/match start verified in logs (`match started mode=1v1 players=1`); bot labels in queue UI not screenshotted | `docs/media/stage3_9/stage5_hall_after_header_fix.png`, `stage5_hall_before_header_fix.png`, `tests/spec_matchmaking.luau` |
| 6 | Large 3D stadium + third-person match camera + retune | **DONE (Studio, PC window only)** | `docs/media/stage3_9/stage7_match.png`, `tests/spec_world.luau` |
| 7 | Core 3D match loop: kick, camera-relative controls, HUD, result → lobby | **DONE (Studio, PC Play Solo)** for match view + kick/pass buttons + result; full single-run log not re-captured | see §4 and `TESTING.md` T-009 |
| 8 | Animations (Idle/Run/Kick/Pass/Celebrate, front/back) + polish | **PARTIAL** — frames + selector tested; sprite billboards seen in Studio; every action animation not screenshotted one by one | `tests/spec_animator.luau`, `stage2_art/` |
| 9 | Mobile/PC QA, multi-client tests, docs, handoff | **IN PROGRESS** — PC Play Solo and one phone device-emulation view done; touch match, Local Server and real device NOT RUN; docs updated | this file, `TESTING.md` |

## 2. Repository state (2026-12-26, verified)

- **Branch:** `3d-redesign`. Last commit: `0c2f3bf` (Stage 2). Stages 3–8 code, the published-sprite fix and docs are **uncommitted** in the working tree.
- **Automated tests:** `./tools/bin/lune.exe run tests/run` → **110 passed, 0 failed** (re-run 2026-12-26).
- **Build:** `./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx` → OK, **451,313 bytes**, SHA-256 `cad82b39c87086010b73d1325d8e440f95a6b4cf7cba58837e4cd9a6d8ad11a5`.
- **Config:** `Config.Version = "0.2.0"`.
- **Studio:** 0.751.0.7511605 (`version-f5b76192db064e09`). Old version folder `version-f4c79f07a7ec40d0` no longer exists.

## 3. Completed work by stage

### Stage 1 (committed `3cd58f6`)
- `Config.luau` v0.2.0: arena 160×96 at z=1600, third-person camera sections, Kick tunables, team sizes 1..5, `Lobby`, `Hall`, `Matchmaking`.
- `MatchSim:requestKick` + kick-goal attribution; pure `CameraMath`, `LobbyLogic`, `Matchmaking`, generated `SpriteData`.
- Tests `spec_world`, `spec_sprites`, `spec_matchmaking`, `spec_kick`.

### Stage 2 (committed `0c2f3bf`)
- `SpriteData.luau` from `tools/art/gen_sprites.py`: 32 cat frames (Idle 3 / Run 4 / Kick 3 / Pass 3 / Celebrate 3 × front/back, 48×58), 3 ball frames (40×34), 17 icons.
- `SpriteAnimator.luau` (pure, tested), `src/spritekit/SpriteFactory.luau`, `SpriteEntity.luau`, Studio sprite viewer, `docs/media/stage2_art/studio_viewer_*.png`.
- Owner approved the art explicitly (2026-12-24).

### Stage 3 — Main menu
- `src/client/MenuGui.luau`: BALL HUNT wordmark with rugby-ball sprite, blue + red hero cats, green **Play**, navy **Settings** (sound on/off, camera sensitivity, invert Y) and **Profile** (name, matches/wins/losses/goals) panels, tagline "Team up • Play • Score!". Shop is deferred (D-10).
- `init.client.luau` boots into the `menu` phase; Play fires the `Play` remote; server moves the player to `lobby`.

### Stage 4 — 3D lobby, portal, hall
- `src/server/LobbyBuilder.luau`: lavender tiled plaza, glowing PLAY portal doorway, victory-plaza signs, paw banners, cherry and green trees, fences, hedges, "BALL HUNT" signboard, glowing circular spawn pad, neon matchmaking hall at z=220.
- Server-authoritative lobby/hall walking in `MatchService` using `LobbyLogic`; portal trigger switches to the hall; Back returns to the plaza.
- `WorldRenderer` shows lobby/hall cats (local "YOU" + other players) as pixel-art billboards; `CameraController` follows in third person with orbit.

### Stage 5 — Mode selection and matchmaking
- `src/client/ModeSelectGui.luau`: neon hall overlay with title, subtitle, five cards **1v1 / 2v2 / 3v3 / 4v4 / 5v5** with blue/red cat-face icons, live queue counts/status, JOIN/LEAVE queue button, BACK TO PLAZA button; landscape row or portrait list layout scaled with `UIScale`.
- `Matchmaking.luau` (pure, tested): per-mode queues, bot backfill after 8 s with `" [BOT]"` names, real player replaces a waiting bot, FIFO ready queue, `stadium_busy`.
- `MatchService` wires queue join/leave, bot backfill, room start and State payloads with `queues`.

### Stage 6 — Stadium and camera
- `src/server/StadiumBuilder.luau`: 160×96 checkerboard pitch (20×12 tiles of 8), white markings, centre circle, big goals with checkered nets, stands with crowd blocks, floodlight towers, banners, trees and dressing; stadium at world z=1600.
- `CameraController` + `CameraMath`: third-person orbit follow, pitch clamp, smoothing, ball bias, right-mouse / touch-drag look, camera-relative movement in `InputController`.

### Stage 7 — Match loop, kick, HUD
- Kick: `MatchSim:requestKick` (Stage 1) wired through the `Kick` remote, `InputController` (E key / Kick button) and `Hud`.
- `Hud.luau`: top scoreboard with cat-face icons + scores + timer, announcements, touch joystick + KICK / PASS buttons, PC key hints, queue pill, toast, result overlay.
- `Effects.luau`: built-in sounds, confetti, floating labels, markers, zone offset for the stadium.
- `MatchService`: one active match room, per-player phases `menu → lobby → hall → queue → match → result → lobby`, labelled bots, disconnect takeover, stats to client.

### Stage 8 — Animations and polish
- `SpriteAnimator` drives Idle/Run/Kick/Pass/Celebrate and front/back frames; `SpriteEntity` is the upright billboard; `WorldRenderer` switches frames from snapshots and events; celebrate + confetti on goals.

### Stage 9 — QA, fixes, docs (in progress)
- **Published-place sprite fix (`src/spritekit/SpriteFactory.luau`, 2026-12-25):** EditableImage is blocked in published places unless the owner enables *Allow Mesh / Image APIs*. The old fallback drew a colour card with the letter "B" (the blue square seen in the published game). The fallback now draws the real pixel art as pooled `Frame`s; the colour card remains only when grid data is missing. Details in `PROJECT_STATUS.md`.
- **Forced-fallback Studio test (2026-12-25, PASS):** temp place with `Workspace:SetAttribute("ForceSpriteFallback", true)` ran Play Solo: blue cat under "YOU", red bot cat, HUD faces and KICK/PASS buttons all showed as pixel art, no "B" card; log: `[FallbackTest] ForceSpriteFallback set`, `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`, `[BallHunt] match started mode=1v1 players=1`; no game script errors. Screenshot `docs/media/fallback_pixels_studio.png`.
- **Hall header layout fix (2026-12-26):** the Studio screenshot `stage5_hall_before_header_fix.png` showed the Roblox top-bar buttons covering the BACK TO PLAZA button, the title and the subtitle, and the "YOU" tag sitting over the middle mode card. `ModeSelectGui:relayout()` now starts the header below the top bar (landscape y=70/74, portrait y=76/152/214, portrait cards from y=272); `WorldRenderer:setNameTagsEnabled(false)` hides floating name tags in the hall. **Re-checked in Studio Play Solo on 2026-12-26 (PASS):** the current `build/BALL_HUNT.rbxlx` (451,313 bytes) ran menu → Play → lobby → portal → hall; the Back button, title "MATCHMAKING HALL" and subtitle sit below the Roblox top-bar buttons, the floating "YOU" tag is gone, and the blue cat on the hall floor no longer covers the mode cards. Screenshot `docs/media/stage3_9/stage5_hall_after_header_fix.png`; log `0.751.0.7511605_20261226T114435Z_Studio_9F65E_last.log` (`[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`; no game script errors). Small cosmetic note: the subtitle line crosses the 3D hall wall signage text behind it, so contrast there is a little noisy, but the UI text stays on top and readable. Portrait/list layout was not re-checked.

## 4. Studio evidence (screenshots, 2026-12-25, Studio 0.751 Play Solo, PC window 1280×697)

| File | What it shows |
| --- | --- |
| `docs/media/stage2_art/studio_viewer_*.png` | Pixel-art cats (front + back, all frames), rugby ball Tilt/TiltAlt/Spin, icons |
| `docs/media/stage3_9/stage3_menu.png` | Main menu: BALL HUNT wordmark + ball, blue and red hero cats, Play / Settings / Profile, tagline |
| `docs/media/stage3_9/stage4_lobby.png` | 3D plaza: "YOU" blue cat facing PLAY portal, VICTORY PLAZA / TEAM UP • SCORE! / MATCHMAKING HALL signs, spawn pad, walk hint |
| `docs/media/stage3_9/stage6_lobby_pad.png` | Lobby with glowing spawn pad, yes same view with ring |
| `docs/media/stage3_9/stage5_hall_before_header_fix.png` | Matchmaking hall overlay BEFORE the fix: title, subtitle, five mode cards (1v1 "0/2" … 5v5 "0/10"), JOIN QUEUE buttons; top bar covers the header and "YOU" tag over a card (2026-12-25) |
| `docs/media/stage3_9/stage5_hall_after_header_fix.png` | Matchmaking hall overlay AFTER the fix (2026-12-26, same build 451,313 bytes): Roblox top-bar buttons in a clear strip at the top, Back button + "MATCHMAKING HALL" title + subtitle below them, no "YOU" tag, blue cat on the hall floor between the wall signs and the five mode cards, all JOIN QUEUE buttons visible |
| `docs/media/stage3_9/stage7_match.png` | Stadium match third-person view: scoreboard (blue cat 0, timer 1:50, red cat 1), YOUR blue cat at centre, stands/crowd/banners/trees, KICK (E) and PASS (SPACE) buttons, control hint |
| `docs/media/stage3_9/stage9_iphone17pro_lobby.png` | Studio device emulation "iPhone 17 Pro" landscape: lobby renders inside the phone frame with touch/UI present |
| `docs/media/fallback_pixels_studio.png` | Forced pixel fallback (published-place condition): cats, HUD faces, buttons as pixel art |

## 5. Pending tasks / not verified

- **Touch controls in a match** (joystick drag, KICK/PASS taps, touch camera drag on a phone viewport): NOT RUN. Only the lobby was seen in phone device emulation.
- **Other viewports** (portrait phone, tablet, 4:3): ModeSelectGui portrait/list layout and Hud relayout are written and scaled by code, but not observed in Studio.
- **Local Server multi-client** (2+ players seeing each other in lobby, same queue combining, bot replacement on disconnect, spectator overflow): NOT RUN — manual checklist in `HANDOFF.md`.
- **Hall portrait/list layout** after the header fix: not re-checked in Studio (only the desktop/landscape row layout was seen on 2026-12-26).
- **Result overlay → lobby return** in the current Stage 7 code: seen in earlier round screenshots (`act_result*`, `act_lobby` in the earlier capture round) but not re-captured after the last Hud edits; treated as PARTIAL.
- **Audio audibility:** built-in sounds, not audibly verified.
- **Published experience:** not tested from here (owner-only publishing). The owner must republish to put the pixel fallback fix in the live game.
- **Real phone/tablet:** not available; owner action.

## 6. Known bugs / limitations

- Published game used to show a blue square with "B" instead of the blue cat — **fixed in code** (`SpriteFactory` pixel fallback), verified in Studio under forced fallback; live game pending owner republish.
- Shop button and the reference's third arrow-up touch button are deferred (D-10).
- One match room / one stadium at a time; other ready queues wait with "Stadium busy" (D-07).
- No DataStore persistence: stats/settings are session-only (D-10).
- Bot pacing and rule values are provisional (see `DECISIONS.md` O-xx / D-xx).
- Old Part I modules (`ArenaBuilder`, `CatFactory`, `BallFactory`) remain in the tree but are not used by the Part II server (`init.server.luau` builds lobby/hall/stadium only).

## 7. Test results log

| Date | Stage | Check | Result | Evidence |
| --- | --- | --- | --- | --- |
| 2026-12-24 | 0 | `scripts/test.ps1` baseline (Part I code) | 59 passed, 0 failed | `TESTING.md` |
| 2026-12-24 | 1 | Studio API probe (Play Solo, Studio 0.751) | `CreateEditableImage`, `WritePixelsBuffer`, `Content.fromObject`, `ImageContent`, `ResamplerMode.Pixelated` OK; `WritePixels`/`ReadPixels` missing | `TESTING.md` T-008b |
| 2026-12-24 | 1 | Lune tests after Stage 1 modules | 94 passed, 0 failed | `TESTING.md` T-008 |
| 2026-12-24 | 2 | Sprite generator + Studio sprite viewer | 32 cat frames, 3 ball frames, 17 icons; viewer READY with `sprites=true`; screenshots inspected | `docs/media/stage2_art/` |
| 2026-12-24 | 2 | Lune tests after Stage 2 (animator, viewer compile) | 105 passed, 0 failed | `TESTING.md` T-009 |
| 2026-12-25 | 3–8 | Studio Play Solo runs (PC, Studio 0.751): menu, lobby, portal, hall/mode select, 1v1 match with HUD and kick/pass, device emulation lobby (iPhone 17 Pro) | Screens seen and inspected; matches started with labelled bots; no game script errors in the session logs checked | `docs/media/stage3_9/*.png` |
| 2026-12-25 | 9 | Forced pixel-fallback Studio run (`ForceSpriteFallback = true`) | Pixel-art cats/HUD/buttons, no "B" card; `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`, `match started mode=1v1 players=1` | `docs/media/fallback_pixels_studio.png`; log `0.751.0.7511605_20261225T231029Z_Studio_8F1FB_last.log` |
| 2026-12-26 | 9 | `./tools/bin/lune.exe run tests/run` after hall layout fix | **110 passed, 0 failed** | terminal output |
| 2026-12-26 | 9 | Rojo build after hall layout fix | OK, 451,313 bytes, SHA-256 `cad82b39…ad11a5` | `build/BALL_HUNT.rbxlx` |
| 2026-12-26 | 9 | Studio Play Solo re-check of the hall after the header fix (menu → Play → walk to portal → hall, desktop "Current device") | **PASS** — Back button, title and subtitle below the top bar; no "YOU" tag; mode cards clear; `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`; no game script errors | `docs/media/stage3_9/stage5_hall_after_header_fix.png`; log `0.751.0.7511605_20261226T114435Z_Studio_9F65E_last.log` |

## 8. Exact next steps

1. Owner republishes the place (`File → Publish to Roblox` in Studio) so players get the pixel-art fallback fix; check the live game shows the blue cat under "YOU" (no "B" square).
2. Studio Test → Device: phone landscape and portrait in a match — joystick drag, KICK/PASS taps, touch camera drag, scoreboard and button placement; also the hall in phone portrait (list layout).
3. Studio Test → Local Server with 2 clients: both see each other in the lobby, same mode queue combines, disconnect hands the cat to a bot, match ends → both return to the lobby.
4. Optional polish from Reference B: richer BALL HUNT logo outline, bot badges on the scoreboard, dust puffs under running feet; optional subtitle backdrop in the hall for contrast against the wall signs.

## 9. UPDATED specification §15 — Goal Celebration & Kickoff Reset (2026-12-26)

- Backup commit `b6d0808` + tag `backup-pre-goal-reset`; file backup `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx`.
- New docs: `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`.
- Implemented `Playing → GoalCelebration (1.2 s) → KickoffReset (3.0 s, ball at centre, 7-stud server-protected circle, synced countdown) → Playing`; match-ending goal skips the reset; conceding team restarts (O-08). Files: `Config.luau`, `MatchSim.luau`, `Hud.luau`, `WorldRenderer.luau`, `Effects.luau`, `init.client.luau`; tests `tests/spec_goal_reset.luau` + updated specs.
- Checks: Lune **115 passed, 0 failed**; Rojo build **463,265 bytes**, SHA-256 `280d13de2fbb8a3ef3d5f41897ee2cbf6df3b28cbc76c0923725c5a5a0148d94`.
- Studio Play Solo (PC, 2026-12-26, log `0.751.0.7511605_20261226T123541Z_Studio_34286_last.log` for the first run, new build re-run log `0.751.0.7511605_20261226T130938Z_Studio_0798D_last.log`): goal sequence seen — GOAL! + RED SCORED!, 3s→2s→1s, "No one can reach the ball!", cyan shield, score 0–1, resume at 1:54. Evidence: `docs/media/stage3_9/stage10_goal_reset_preview.png`, `stage10_goal_celebration.png`.
- Design preview requested from owner; 10-minute rule → reference-locked version kept (see `PROGRESS_LOG.md`).
- Still NOT RUN: Local Server multi-client, phone match/portrait, performance profile, result→lobby re-capture, live published place.
