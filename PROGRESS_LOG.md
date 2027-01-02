# BALL HUNT — Progress Log

> Chronological record for the UPDATED specification work (2026-12-26 onward). Older history: `WORK_LOG.md`, `PROJECT_PROGRESS.md`.
> Rule: record only what was actually done and observed. Newest session first.

## 2027-01-02 Session 6 — multi-client Local Server run (M1–M5, M7 verified; 2v2 runtime), device emulation (phone landscape + 4:3 lobby), PC right-drag/movement verified, hall toast overlap fixed

### Source change (final Session 6 tree — only file changed)
- `src/client/Hud.luau`:
  - Transient notices (`self.toast`) moved to a dedicated top-most ScreenGui **`BallHuntHudToast`** (`DisplayOrder = 30`, destroyed in `Hud:destroy`). Before this, notices lived in `BallHuntHud` (DisplayOrder 15) and were drawn **under** the Matchmaking Hall overlay (`ModeSelectGui`, DisplayOrder 16): in the hall, "Searching for 1v1..." was clipped by the header/cards (observed on desktop local-server client `k3_queued.png` and emulated phone `d2_q1.png`).
  - `Hud:relayout()` in `hall` phase places the toast below the "Select Match Mode" header (same safe-area/canvas math as `ModeSelectGui`: portrait canvas 720×1280 header y 74; landscape 1280×720 header y 42; height 76, scaled); `Hud:setZone()` now calls `relayout()` so the placement switches with the phase.
  - Verified on the rebuilt build in Studio Play Solo iPhone 17 Pro landscape: "Searching for 1v1..." now renders as a readable navy/gold pill below the header pill over the hall cards — `docs/media/session6_phone_hall_toast.png` (crop `session6_phone_hall_toast_crop.png`). Desktop hall queued toast was not re-captured after the change (same code path).

### Checks run (2027-01-01 23:06 → 2027-01-02 01:36 local, local-server run; plus 14:04–14:25 Play Solo device emulation)
- `scripts/test.ps1` → 29/29 compile + 29/29 enum + logic = **144 passed, 0 failed** (before and after the Hud change).
- `scripts/build.ps1` → final `build/BALL_HUNT.rbxlx` **517,666 bytes**, SHA-256 `137F7E4E0F4816441ACF12CBA638F3B8BE86D2B9033FB5E3573492155D82992A` (earlier Session 6 test build without the toast fix: 517,139 B `4A6E91E4…9255`, superseded; Session 5 build 516,415 B `8A30EED5…D9BB4` was what the local-server run used).
- **Local Server multi-client** (Studio 0.751.0.7511608, Server + 2 Client processes; server log `0.751.0.7511608_20270101T230608Z_Studio_A578F_last.log`; evidence `docs/media/session6_*.png`):
  - **M1 PASS:** both clients in lobby showed "Waiting for players... 2/10" and each other's tagged cat (`session6_m1_lobby_client1.png`, `session6_m1_lobby_client2.png`); both logged `[BallHunt] client ready`.
  - **Solo queue / bot fill / busy queue PASS (design):** single queued player was bot-filled after 8 s (`match started mode=1v1 players=1`); second player queueing while that match was live saw "Stadium busy — this match is next!" and started their own match when the stadium freed (`session6_busy_queue.png`).
  - **M2 PASS:** both clicked 1v1 JOIN QUEUE ~0.9 s apart → `[BallHunt] match started mode=1v1 players=2` at 2027-01-02T00:42:52.232Z; both entered the same match, Client1 Blue / Client2 Red (`session6_m2_blue_client.png`, `session6_m2_red_client.png`).
  - **M3 PASS:** in a Red goal, both clients showed GOAL! banner + navy paw chips + "Goal! Red Scored!" toast + cyan clock chip (3s / 2s) + "No one can reach the ball!" + cyan outer ring + flattened cyan dome, score 0–1, then reset resumed (`session6_m3_goal_blue.png` = Blue client 3s, `session6_m3_goal_red.png` = Red client 2s; screenshots ~0.5–0.9 s apart by helper overhead).
  - **M4 PASS:** full 1v1 with both humans scoring (r6: Red 3 – Blue 2; defender strafed off the lane, scorer held W ~8.3 s from the kickoff slot); repeated goals; score limit 3 ended the match (00:21:08.793Z → 00:22:27.459Z, 78.7 s wall); result overlay "RED TEAM WINS!" 2 : 3 "1v1 - First to 3 goals" / "auto in 2s" shown on both clients (`session6_m4_result_blue.png`, `session6_m4_result_red.png`).
  - **M5 PASS (disconnect during KickoffReset):** killed Client2 ~3.4 s after the Red goal (inside reset); server log no errors; Blue client kept playing — Red cat became an orange bot at centre, reset completed, play resumed 0–1 and match ran to its natural end (`session6_m5_disconnect_bot.png`). No explicit "player left" toast is sent by `MatchService.detachFromMatch` (silent bot swap) — not required by the checklist; noted.
  - **M6 PARTIAL:** joining a live match is impossible by design (single match room); a second player queueing during a live match gets "Stadium busy" (`session6_busy_queue.png`). Not separately re-captured during a KickoffReset frame, but no join-in-progress path exists.
  - **M7 PASS (auto-return):** after the result both clients returned to lobby 2/10 (`session6_m7_auto_return.png`; Blue client equivalent also captured). Multi-client Replay click not captured; single-client Replay click verified Session 4.
  - **Round-3 "no goal" explained (not a bug):** kickoff alternates (`AlternateKickoff`), so after earlier Red kickoffs the round-3 kickoff belonged to Red; idle Client2 (Red) held the ball while Blue ran. Confirmed by r6 where Red's kickoff run produced 0–1.
  - **F3 2v2 runtime PASS (first time):** solo 2v2 queue (`2/4`, "bots fill in 7s [BOT]", `session6_2v2_queued.png`) → `match started mode=2v2 players=1` at 00:34:55.695Z; 4 cats kicked off (`session6_2v2_kickoff.png`), Red bots scored (`session6_2v2_goal.png`, 0–1), match ended 00:35:40.251Z (44.6 s; idle human, Red won 0–3). 3v3/4v4/5v5 remain unit-tested only.
  - Match length under 3-Studio-process load: 120 s clock took ~145 s wall in 1v1 idle matches (server sim `dt` capped at 0.1 under CPU contention); not re-measured after the load was removed.
- **PC controls (K-16 — partial progress):**
  - W movement works (lobby → PLAY portal → hall, match runs); D moved the cat sideways in lobby (`session6_pc_D_move.png`); A/S key holds were sent but not individually reviewed.
  - **Right-drag camera orbit VERIFIED** on Client1 in lobby: RMB drag 640→900 px rotated yaw (`session6_pc_rmb_orbit.png`), vertical drag changed pitch (`session6_pc_rmb_pitch.png`). Earlier "no observed change" was the old helper's mouse injection, not the game.
  - **E kick / Space pass on PC still NOT isolated:** in the 2v2 test the E press landed after the Red bot had already stolen the ball (human ran into the Red kickoff cat; 0–1 at 01:55). `InitialStealGrace` is 0.9 s — automation needs tighter timing or a defender-free lane. K-16 stays OPEN.
- **Device emulation (Studio Play Solo, `iPhone 17 Pro` landscape then `VGA 640×480`; evidence `session6_phone_*.png`, `session6_tablet_lobby.png`):**
  - **D2 PARTIAL:** phone landscape main menu, lobby, hall, queued state, match HUD and result overlay all fit the phone canvas with no overlap/notch clipping in captures (`session6_phone_menu/lobby/hall/hud/result.png`). Touch joystick drag moved the player (lobby → portal → hall; and in match) (`session6_phone_joystick_move.png`); left-drag on the right half rotated the match camera (`session6_phone_camera_drag.png`); tapping the **KICK** button during the "GO!" flash made the ball leave the carrier (`session6_phone_kick_go.png` → `session6_phone_kick_after.png`; the resulting goal was not captured before the match ended). **PASS button tap not tested.** PC keyboard W did not move the cat while device emulation was active (emulated device input mode).
  - **D3 NOT RUN:** portrait phone layout not captured (Studio device list only exposed desktop presets in this session; device manager not reopened).
  - **D4 PARTIAL:** 640×480 (4:3) lobby laid out cleanly, pill/caption/tag readable (`session6_tablet_lobby.png`); hall/match at 4:3 not captured.
- **NOT run this session:** forced sprite fallback S12 recheck on the new build (code path unchanged since earlier PASS), audio audibility K-09, multi-client Replay click, profiling P1/P4 (numbers not recorded), D5 real phone, U1–U3 live publish.
- Session processes closed: local-server server/client processes ended; Play Solo Studio process 10732 closed. Untracked `docs/media/pixel_cat_custom_skins.png` and `docs/previews/p4_match.png` left untouched.

### Docs / evidence
- 29 evidence PNG copied to `docs/media/session6_*.png` (28 main captures + toast crop).
- Updated `PROJECT_STATUS.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`, `QA_CHECKLIST.md`, `IMPLEMENTATION_PLAN.md`, `MASTER_PLAN.md`, `TECHNICAL_DOCUMENTATION.md`, `DECISIONS.md` (D-20), `README.md`, `docs/previews/README.md`.

## 2026-12-28 edits / 2027-01-01 Session 5 — §15 preview fidelity pass (cyan shield/dome, reset-shot camera, goal overlay spacing, menu cats, brighter hall), enum check, Studio re-verification + Back to Lobby & Settings toggles verified

### Starting state (found, not created this session)
- HEAD `877a305` (Session 4) on branch `3d-redesign`. The working tree carried **uncommitted, undocumented** visual edits made 2026-12-28 (Config reset shot/radius, CameraController reset framing, WorldRenderer cyan shield, Hud goal overlay layout, MenuGui cats, ModeSelectGui cards, StadiumBuilder centre circle, tests enum check). Tests on that tree were 144 passed / 0 failed; build on disk was a Studio-saved copy (593,302 B, 12/28 15:43) that was not trustworthy for testing.
- Session 5 (2027-01-01) finished those edits (goal overlay overlap fix, menu cats layout, lobby spawn/camera, ambient plaza cats, hall palette), rebuilt cleanly, re-ran Studio Play Solo, refreshed all previews and did a focused verification pass.

### Source changes (final Session 5 tree)
- `src/shared/Config.luau`: added `Camera.ResetShot = { Distance = 44.0, PitchDegrees = 16.5, TargetY = -2.4, FieldOfView = 68 }`; `Camera.Lobby` 18 / 8 / 23°; `Match.KickoffProtectRadius` 7.0 → **23.7** and `Match.ShieldVisualRadius = 23.7`; `FormationReset` moved to `{28.7, 0}, {16, -26}, {29, 18}, {-26, 22}, {20, -20}` (all > radius + 1 from centre); `Lobby.Spawn.z` 16 → 6.
- `src/client/CameraController.luau`: `setResetShot(active)` locks the §15 p.16 set-piece framing on the centre ball/dome during `GoalCelebration` / `KickoffReset` (yaw behind the restart taker, ResetShot pitch/distance/TargetY/FOV, snap on enter).
- `src/client/init.client.luau`: calls `camCtrl:setResetShot(snap.phase == "GoalCelebration" or snap.phase == "KickoffReset")` on each StateSync in a match.
- `src/client/WorldRenderer.luau`: shield recoloured cyan — outer ring (96,230,255), inner ring (165,240,255), paw pads (120,225,255), centre pad (150,236,255), ForceField wall (70,190,255), `DomeGlass` skin (150,236,255) now `Enum.Material.SmoothPlastic`; dome flattened (wall d×0.464, skin d×0.472), wall transparency 0.22 (pulse 0.20+0.05), skin 0.58 (pulse 0.54+0.06), inner ring 0.05; ring thickness/height scales raised. Added 5 client-only ambient plaza cats (`AMBIENT_CATS`, no name tags, drift in lobby, hidden/cleared in hall/match).
- `src/client/Hud.luau`: score pill `barTop = 8` (no safeTop offset); timer capsule `128×28` at bottom `-6s`, timer TextSize 24; GOAL banner `min(vw-24, 760*gk*s) × 150*gk*s` at `barY = barTop + barH + capH + 4s` (was overlapping the timer); flanking paw chips at `banW*0.22 + 8s`; reset chip `chipY = banY + banH + 8*gk*s`.
- `src/client/MenuGui.luau`: `logoBox` y 26 → 18; `catsBox` (62, 322) 680×336 with Blue cat at (0,0) 330×336 and Red cat at (320,0) 330×336 so paws are fully visible; `buttonsBox` (852, 156) 376×344; Play 376×112, Settings/Profile 376×94, fonts 56/46/46.
- `src/client/ModeSelectGui.luau`: royal-blue glass cards with cyan border — CARD_TOP (58,128,255), CARD_MID (30,84,214), CARD_BOTTOM (14,42,142); NEON_FRAME (104,220,255); DIM_TEXT (216,232,255).
- `src/server/LobbyBuilder.luau`: brighter hall palette (floorGrout 44,50,112; tileA 122,130,210; tileB 104,112,194; wall 20,40,104; wainscot 30,62,150; frame 52,112,248; frameDeep 30,70,196; pane 10,22,64); SpawnInlay now follows `Config.Lobby.Spawn.z`.
- `src/server/StadiumBuilder.luau`: centre circle replaced by a smooth 48-segment ring radius 7.35; 8 tick marks removed.
- `tests/run.luau`: new Roblox `Enum.<Type>.<Item>` allow-list check over every source file (+29 checks; caught invalid `Enum.Material.Smooth`, fixed to `SmoothPlastic` before Session 5).
- `tests/spec_rules.luau`: reset-position assertions read `Config.FormationReset[1]` instead of hard-coded 8.5 / 6.

### Checks run (2026-01-01, final tree)
- `scripts/test.ps1` → 29/29 compile + 29/29 enum checks + logic specs = **144 passed, 0 failed**.
- `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **516,415 bytes**, SHA-256 `8A30EED54FD44F2EABA43579EB12CC26F5C63F006CFE4E978A28550E5ECD9BB4` (clean rebuild after closing Studio).
- Studio 0.751.0.7511608 (`version-0f7d2691d8c34f57`), Play Solo, PC, viewport 896×463, log `0.751.0.7511608_20270101T194342Z_Studio_D0601_last.log`:
  - `[BallHunt] server ready (v0.2.0) - 3249 world instances`, `client ready`, `match started mode=1v1 players=1` / `match ended mode=1v1` ×4, no game script errors.
  - Main menu: blue BALL / yellow→orange HUNT, tagline, both cats fully visible (paws included), green Play + blue Settings/Profile — `docs/previews/p1_main_menu.png`.
  - Settings panel fresh capture (`p1b_settings.png`); clicked Sound → label changed **On → Off** (`docs/media/session5_settings_sound_off.png`); clicked Camera speed → **Medium → High** (`docs/media/session5_settings_camera_high.png`); Back returned to menu.
  - Profile panel fresh capture: faces, "3mk_Infinity", Matches 0 / Wins 0 / Losses 0 / Goals 0, note, Back (`p1c_profile.png`); Back returned to menu.
  - Lobby: spawn z=6, closer camera, 5 ambient blue/red cats drifting, inlaid spawn ring, pastel plaza, PLAY portal — `p2_lobby.png`. Hold W → portal → hall.
  - Hall: brighter hall frames/windows, 5 royal-blue cyan-bordered cards, header, red Back — `p3_hall.png`; JOIN QUEUE 1v1 queued state fresh — `p3_hall_queued.png` (1/2, "Waiting for players - bots fill in 4s [BOT]", red LEAVE QUEUE, other cards IN ANOTHER QUEUE).
  - Match HUD: split Blue 0 - 0 Red score pill, cat faces, timer capsule `01:57` fully visible below bar, Pass/Kick buttons, hint bar — `p4_match_hud.png`.
  - Goal celebration: GOAL! banner no longer covers the timer (`01:55` visible), blue streaks, navy paw chips, toast "Goal! Red Scored!", **cyan outer ring + flattening cyan dome** around centre, "No one can reach the ball!" caption, cyan "1s" reset chip, confetti, score 0–1 — `p6_goal_overlay.png`.
  - Result overlay: "RED TEAM WINS!", faces, 0 : 3, "1v1 - First to 3 goals", countdown, green REPLAY + blue BACK TO LOBBY — `p7_result.png`.
  - **BACK TO LOBBY click VERIFIED:** result frame ("auto in 6s") captured, click on BACK TO LOBBY → lobby within 1.4 s (`docs/media/session5_back_to_lobby_before.png` / `session5_back_to_lobby_after.png`).
  - PC controls: W movement observed again (menu→lobby walk to portal; chasing in match). E and Space key presses were sent during a match with no isolated visual assertion; right-drag attempt in lobby produced no observed camera change (automation mouse_event may not feed Roblox mouse delta) → K-16 stays OPEN.
- **NOT re-run this session:** Replay click (verified Session 4), audio audibility, Local Server multi-client M1–M7, Device/mobile D2–D5, profiling P1, owner publish U1–U3.
- Previews refreshed on the final build: `p1_main_menu`, `p1b_settings`, `p1c_profile`, `p2_lobby`, `p3_hall`, `p3_hall_queued`, `p4_match_hud`, `p6_goal_overlay`, `p7_result` (all 9 PNG in `docs/previews/`). `docs/previews/README.md` updated.
- Note: `docs/media/pixel_cat_custom_skins.png` (added 2026-12-29, untracked custom-skin concept sheet — Zombie Ninja, Cyber Neon, Lava Fire, Frost Ice, Golden Champion, Pirate Cat) is **not** part of this session's work and was left untouched; no code references custom skins.

### Visual previews & approval record (10-minute rule)
- Updated preview set in `docs/previews/` presented to owner in the Session 5 report (2027-01-01); no owner reply received during the session; per the rule the reference-locked build is kept and any revision request is logged here and applied in a follow-up commit. Visual target remains the UPDATED PDF refs (Ref 3/4/5/6 + §15 p.16), no new art direction.

### Documentation & backup
- Updated: `PROGRESS_LOG.md` (this entry), `PROJECT_STATUS.md`, `IMPLEMENTATION_PLAN.md`, `QA_CHECKLIST.md`, `TECHNICAL_DOCUMENTATION.md`, `AI_HANDOVER.md`, `MASTER_PLAN.md`, `KNOWN_ISSUES.md`, `DECISIONS.md`, `README.md`, `docs/previews/README.md`. New evidence: `docs/media/session5_*.png` (4 files).
- Backups unchanged (no destructive changes this session): `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B).

### Next task
- Studio Play Solo quick pass for PC controls still unasserted (right-drag orbit, Space pass, E kick — preferably keyboard/mouse manual or better input injection) and Replay click re-check if desired; then Local Server multi-client M1–M7 (2 clients), Device D2–D4 (phone landscape/portrait/tablet), profiling P1 with numbers, owner private publish U1–U3. Owner review of refreshed `docs/previews/` pending.

---

## 2026-12-27 — Session 4: §15/second fidelity pass (HUD, goal overlay, shield rebuild, logo, panels), Studio re-verification + Replay click verified

### Starting state (found, not created this session)
- HEAD `71e66ef` (Session 3) on branch `3d-redesign`. Session 3 build `502,890` B verified single-client only; Replay/Back clicks, Settings/Profile panels unverified.
- This session began from the owner's "continue to match the PDF as closely as technically possible" directive: compared `docs/previews/` against `docs/reference/updated_pdf/` (Ref 3, 4, 5, 6, §15 p.16), then implemented a second visual fidelity pass in the working tree, rebuilt, and re-ran Studio Play Solo.

### Source changes (11 modules + previews)
- `src/server/init.server.luau`: lighting retuned for the bright reference look — `ClockTime 12.6`, `Brightness 2.0`, `Ambient (96,104,122)`, `OutdoorAmbient (136,148,170)`, `ShadowSoftness 0.35`, `EnvDiffuse 0.55`, `EnvSpecular 0.35`, `ExposureCompensation 0`; `Terrain.Clouds` Enabled, Density 0.55, Cover 0.62, white (in pcall).
- `src/shared/Config.luau`: `Camera.Match.Distance` 20 → 15.5; `ResultSeconds` 6 (auto-return countdown now 6 s).
- `src/spritekit/SpriteEntity.luau`: cat billboard 0.095 studs/px (~4.6×5.5 studs); ball 0.10 studs/px (~4.0×3.4 studs).
- `src/server/StadiumBuilder.luau`: saturated palette — pitch grassA (74,196,54), grassB (46,158,46), apron (38,132,46); stands standA (78,104,214), standB (58,80,186), standC (112,142,240), pinkBloom (255,124,204); six tiers (`tierDepth=3.0`, `tierCount=6`, `h=1.6+tier*1.55`, `standHalfX=76`, 34 fans/tier, `wallH=12.4`); banners y=9.3 size 34×3.8; blue paw banners on white poles at x {-60,-20,20,60} (pole 15.5, flag 6.2×9.0 at y=10.2, ball-built paw dots); floodlights `towerH=31`, head 8.6×3.8.
- `src/server/LobbyBuilder.luau`: enriched palette — tileA (188,168,238), tileB (170,148,226), grout (104,88,158), grass (86,196,76), leaf (62,190,74), pinkBloom (255,124,204), pinkBloomLight (255,178,228), pinkBloomDeep (236,84,174).
- `src/client/WorldRenderer.luau`: shield rebuilt larger — outer ring 36 Neon segments (0,132,214), 1.24× arc length, thickness `r*0.105`, transparency 0; inner ring 24 Neon segments (74,204,255), 1.26×, transparency 0.22; four paw pads Neon (0,150,222) at 45/135/225/315°; centre pad Neon (112,228,255); ForceField wall (50,190,255) base transparency 0.68; new `DomeGlass` skin (Part Ball, Smooth, (92,214,255), Size d*1.03 × d*1.09 × d*1.03, base transparency 0.6, hidden when inactive); render pulse pad 0.45+0.12p, wall 0.64+0.10p, skin 0.56+0.08p. Name tags now only in lobby: `setNameTagsEnabled(phase == "lobby")`, `applyMatchSnapshot` calls `setNameTagsEnabled(false)`.
- `src/client/Hud.luau`: darker teal action buttons (TEAL_TOP (48,134,146), TEAL_MID (22,86,98), TEAL_BOT (8,46,58), TEAL_STROKE (130,214,224), rim 0.9, stroke 3.5, inner rim (190,240,246)); top bar gradient blue→navy→red with navy score pill (9,20,52) radius 18, scores TextSize 40s, names TextScaled 25s; timer capsule `capW=128s`, `capH=36s` at (0.5,0,1,-3s), `modeLabel.Visible=false`, timer centred TextSize 27s; goal overlay: 4 blue streak ImageLabels behind GOAL!, banner `banW=min(vw-40,620*gk*s)`, `banH=110*gk*s`, TextScaled, `banY=barTop+barH+capH+6s`; flanking navy paw chips 54×54; reset chip `150*gk*s × 54*gk*s` at `banY+banH+6*gk*s` with clock 34*gk*s + label width `chipW-66*gk*s`; sub-caption `min(vw-40,430*gk*s) × 30*gk*s` TextSize 22*gk*s; `setSnapshot` formats `%02d:%02d`; `updateGoalReset` shows banner/toast/paws/streaks whenever goalGroup visible, reset chip/label/clock/sub only while resetting.
- `src/client/MenuGui.luau`: `HUNT` gradient changed yellow→orange (255,240,120)/(255,200,56)/(255,128,24); panelFrame 470 tall; panelClose 240×62 at (0.5,0,1,-88); Profile layout compacted (faces y0 100 px, name y100, stats y150, note y198); `showPanel` hides `wash`/`root` and shows overlay + panelFrame; closing restores only if `self.visible`.
- `src/client/ModeSelectGui.luau`: NEON_FRAME (96,196,255); cards CARD_TOP (30,72,172), mid (16,42,108), CARD_BOTTOM (8,20,62); inner line (140,220,255) thickness 2 transparency 0.62.
- `docs/previews/`: replaced `p1_main_menu.png`, `p2_lobby.png`, `p3_hall.png`, `p4_match_hud.png`, `p6_goal_overlay.png`; added `p1b_settings.png`, `p1c_profile.png`. `p3_hall_queued.png` and `p7_result.png` remain from Session 3 build (not recaptured).

### Checks run (this session)
- `scripts/test.ps1` → **115 passed, 0 failed** (final tree).
- `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` = **511,597 bytes**, SHA-256 `77388DAF2478DAC686BC4BE44AEBBDAF0A3250D2AE17E1BE9DCC31767012552B`.
- Studio 0.751 Play Solo on the final build (PC, 902×454 viewport):
  - Menu: yellow→orange HUNT wordmark, brighter pitch/sky, orange Play/Settings/Profile — `p1_main_menu.png`.
  - Settings panel opens clean (no menu bleed-through), Sound = On and Camera speed = Medium rows visible, Back clear — `p1b_settings.png`. Profile panel opens clean: faces, "3mk_Infinity", stats, note, Back no overlap — `p1c_profile.png`. Back returns to menu; Play enters lobby.
  - Lobby: pastel tiles, paw banners, blossom trees, PLAY portal, BALL HUNT billboard, waiting pill "Waiting for players... 1/10", caption, local cat — `p2_lobby.png`.
  - Hall: brighter mode cards, 5 cards + JOIN QUEUE + Back — `p3_hall.png`; joined 1v1 queue.
  - Match: scoreboard "Blue 0 - 0 Red" with faces + navy score box + timer capsule `01:57`; paw Pass / rugby Kick buttons; shield ring visible as bright white dashed outer segments (gap: dome skin not visibly cyan in captures).
  - GOAL! overlay: yellow/orange GOAL!, blue streak fan, flanking navy paw chips, navy toast "Goal! Red Scored!", cyan "3s" capsule with clock icon, caption "No one can reach the ball!", gold score update 0–1 — `p6_goal_overlay.png`.
  - Result overlay: "RED TEAM WINS!", faces + 0 : 3, "1v1 - First to 3 goals", auto-countdown, green REPLAY + blue BACK TO LOBBY.
  - **Replay click VERIFIED:** repeated clicks on the result REPLAY button produced successive server log lines `match started mode=1v1 players=1` at 14:14:02, 14:14:33, 14:15:01 UTC after `match ended mode=1v1` → button + `Replay` remote + server handler work end-to-end.
  - Startup log: `[BallHunt] server ready (v0.2.0) - 3241 world instances`.
- **NOT verified this session:** Back to Lobby click; Settings toggles / Sound click re-clicked; right-drag orbit, Space/E individually; audio audibility; Local Server multi-client M1–M7; Device/mobile D2–D4; profiling P1; owner publish U1–U3. Dome/shield still renders brighter/whiter than the §15 cyan dome.

### Visual previews & approval record (10-minute rule)
- Updated previews presented to owner in this session's report (2026-12-27); no owner reply recorded at write time → per the rule the reference-locked build stays and any revision request is logged here and applied in a follow-up commit. No new visual direction was invented; only the closest faithful reading of Ref 3/4/5/6 + p.16.

### Documentation & backup
- Updated: `PROGRESS_LOG.md` (this entry), `PROJECT_STATUS.md`, `IMPLEMENTATION_PLAN.md`, `QA_CHECKLIST.md`, `TECHNICAL_DOCUMENTATION.md`, `AI_HANDOVER.md`, `MASTER_PLAN.md`, `KNOWN_ISSUES.md`, `README.md`, `docs/previews/README.md`.
- Backups unchanged: `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B).

### Next task
- Studio Play Solo quick pass for Back to Lobby click + Settings toggle clicks + right-drag/Space/E; optional shield dome fix (outer ring still renders white); then Local Server multi-client M1–M7, Device D2–D4, profiling P1, owner private publish U1–U3. Owner review of `docs/previews/` still pending.

---

## 2026-12-27 — Session 3: Reference-locked visual upgrade recorded, HUD §15 fixes, Replay, loading screen, Studio Play Solo re-verification

### Starting state (found, not created this session)
- HEAD `fb5835e`, branch `3d-redesign`. Working tree carried a large **uncommitted, previously undocumented visual upgrade** from the prior session: rebuilt menu (`MenuGui.luau`), mode-select cards (`ModeSelectGui.luau`), impact/star-burst FX (`Effects.luau`), bigger lobby/hall/stadium geometry (`LobbyBuilder.luau` 582 lines, `StadiumBuilder.luau` 530 lines, `init.server.luau` lighting), world sprites (`WorldRenderer.luau`), menu camera moved to stadium backdrop `{0,21,1662}` lookAt `{0,5,1590}`, match camera 20/11/30, new sprite icons + art generator (`SpriteData.luau` 2500 lines, `tools/art/gen_sprites.py`, `preview_icons.png`), `RemoteReplay` + handler (`MatchService.luau`), loading screen (`init.client.luau`), sprite shield tweaks.
- 14 modified files, 3 untracked reference crops (`p13_crop_hall.png`, `p13_crop_lobby.png`, `p16_view.png`).

### Fixes added this session
- `src/client/Hud.luau`:
  - Brighter teal action-button gradient/stroke; icons now sized/positioned above labels and captions.
  - Scoreboard rebuilt to §15/Ref 5 shape: blue-left / red-right split pill (`barW = clamp(vw*0.46, 430s, 640s)`, `barH = 64s`), centred "Blue 0 - 0 Red" with dash, names fill face→score gap, possession pips on top edge, separate timer capsule hanging below the pill (`capW = clamp(132s, 112s, 160s)`, `capH = 30s`, mode label + right-aligned timer).
  - Removed pixel-art `goalBurst` sprite from the goal overlay (hard blocks scaled into a dark artifact); gold "GOAL!" wordmark alone under the timer, top-right navy "Goal! <Team> Scored!" toast, "3s" cyan capsule + "No one can reach the ball!" caption laid out below the wordmark.
  - Action buttons swapped to Ref §15 order: PASS (paw icon) left, larger KICK (rugby ball) right.
  - Added `UIPadding` inside result `Back to Lobby` and `Replay` buttons (text no longer touches edges).
  - `setTouchVisible` blanks key captions ("SPACE"/"E") in touch mode and restores them on desktop.
  - `setQueue` hides the HUD queue card when `queuedMode == nil` or `phase == "hall"`.
- `src/client/init.client.luau`:
  - `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList / Backpack, false)` via `hideDefaultCoreGui()` at startup and each `State` (removes Roblox leaderboard overlay covering the goal toast).
  - Hall `setQueue(nil, nil)` — queue state only on the ModeSelect cards.
- `src/client/MenuGui.luau`: removed bottom-right "Version" watermark label (no `version` references remain; file saved UTF-8 no BOM, LF).
- Earlier same-day work included in this working tree (from the prior session, recorded here for completeness): loading screen (`BallHuntLoading`), `Replay` remote + server handler in `MatchService.luau` (only when `inMatch` and `m.overAt`; removes player, bot replaces, returns to hall and re-enters same mode queue with aged join so bots backfill immediately), `Effects:starBurst()`, larger world geometry (2729 world instances vs 2107), icon sprites ("paw", "ball", "burst", etc.).

### Checks run (this session)
- Syntax check all `src/**/*.luau` via `@lune/luau`: **27 files, 0 bad**.
- `scripts/test.ps1`: **115 passed, 0 failed**.
- `scripts/build.ps1`: `build/BALL_HUNT.rbxlx` = **502,890 bytes**, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E`.
- Roblox Studio 0.751 Play Solo, PC, new build, log `0.751.0.7511605_20261227T005244Z_Studio_7E0C8_last.log`:
  - `[BallHunt] server ready (v0.2.0) - 2729 world instances`, `[BallHunt] client ready`, four `match started mode=1v1 players=1` / `match ended mode=1v1`; no game script errors (only Roblox built-in HttpTrace/DAP noise).
  - Menu: watermark gone, PlayerList overlay gone, bright stadium backdrop, pixel logo, green Play, navy Settings/Profile.
  - Play → lobby clean; hold W → hall; JOIN QUEUE 1v1 → card shows "1/2" + "Waiting for players — bots fill in 8s [BOT]" + red LEAVE QUEUE, others "IN ANOTHER QUEUE", Back clear.
  - Match HUD: split "Blue 0 - 0 Red" scoreboard + separate "1v1 1:58" capsule, paw Pass / larger rugby-ball Kick with SPACE / E captions.
  - Goal overlay in burst frames (`q017`–`q027`, `q041`–`q051`, `q066+` of prior run; `q020`/`q044` archived as previews): gold "GOAL!" without blocky burst, "3s" chip + caption, top-right "Goal! / Red Scored!" fully visible, confetti, score 0–1 then 0–2.
  - Result overlay (`q067`–`q080`, archived `p7_result.png`): "RED TEAM WINS!", faces, 0 : 3, "1v1 - First to 3 goals", "Replay or return to lobby - auto in 5s", padded green REPLAY and blue BACK TO LOBBY.
  - Auto-return after result: observed returning to lobby (`Waiting for players... 1/10`, "Walk into the glowing PLAY portal!").
  - **NOT verified this session:** Replay button click (detection loop test was interrupted before click; only server code + UI existence verified), Back to Lobby click, Settings/Profile panels on the new menu, right-drag camera, audio, touch/mobile, Local Server multi-client, profiling, published place.
- **Interruption:** the owner interrupted long Studio automation around 14:18 and closed Studio; no replay-click evidence exists — do not claim it.

### Visual previews & approval record (10-minute rule)
- New `docs/previews/` created with 7 Studio-rendered PNGs captured from the 502,890-byte build on 2026-12-27:
  - `p1_main_menu.png` (Ref 5 top-left, Ref 6 logo)
  - `p2_lobby.png` (Ref 5 top-right)
  - `p3_hall.png`, `p3_hall_queued.png` (Ref 5 bottom-left)
  - `p4_match_hud.png` (Ref 5 bottom-right, §15 preview)
  - `p6_goal_overlay.png` (§15 preview p.16)
  - `p7_result.png` (Ref 4/5 style, spec §4 step 6)
- Mapping details in `docs/previews/README.md`. Reference crops already in `docs/reference/updated_pdf/` (`p13_crop_hall.png`, `p13_crop_lobby.png`, `p16_view.png`) committed with this set.
- **Approval request:** presented to owner in this session's report (2026-12-27). No owner reply recorded at write time; 10-minute rule window starts at send. If no reply arrives, the reference-locked build stays; any change request is logged here and applied in a follow-up commit. This session's HUD/layout fixes already implement the closest faithful reading of the supplied references; no new visual direction was invented.

### Documentation & backup
- Updated: `PROJECT_STATUS.md` (≈86% implemented / ≈64% verified, evidence table), `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md` (this entry), `QA_CHECKLIST.md`, `TECHNICAL_DOCUMENTATION.md`, `AI_HANDOVER.md`, `MASTER_PLAN.md`, `KNOWN_ISSUES.md`, `docs/previews/README.md`.
- Backups unchanged: `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B).
- Commit: includes all 14 modified source/art files + 3 reference crops + 7 previews + previews README + docs. Push only `3d-redesign`.

### Next task
- Owner approval/revisions on `docs/previews/`; verify Replay click + Back to Lobby click + Settings/Profile in Studio; then Local Server multi-client M1–M7, Device D2–D4, profiling P1, owner private publish U1–U3.

---

## 2026-12-26 (evening) — Session 2: Re-audit vs UPDATED PDF, backup, plan refresh

### Audit (what I actually did)
- Read the entire `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages): extracted text for pages 1–16 and viewed every embedded image — page 1/14 logo (Ref 6), p.9 Ref 1 asset sheet, p.10 Ref 2 concept, p.11 Ref 3 overview, p.12 Ref 4 sprite set/HUD, p.13 Ref 5 Roblox journey, p.16 §15 Goal Celebration preview. (`pypdf` + image extraction; no PyMuPDF needed.)
- Inspected repository: branch `3d-redesign`, clean tree, HEAD `bacaaf6` = `origin/3d-redesign`; 27 `.luau` source files (2,454-line `SpriteData.luau`, 1,258-line `MatchSim.luau`, 1,025-line `Hud.luau`, etc.); 10 specs + `helpers.luau` + `run.luau`; 14 existing docs; `docs/media/stage3_9/` (9 screenshots), `docs/media/stage2_art/` (9), `docs/media/` older evidence.
- Viewed current evidence screenshots: `stage3_menu.png`, `stage4_lobby.png`, `stage5_hall_after_header_fix.png`, `stage7_match.png`, `stage9_iphone17pro_lobby.png`, `stage10_goal_celebration.png`, `stage10_goal_reset_preview.png`, `stage10_reset_resumed.png`, `stage2_art/preview_blue_frames.png`, `stage2_art/studio_viewer_hero.png`.
- Read code for review: `Config.luau` (full), `Theme.luau` (full), `init.server.luau` (full), `MenuGui.luau` lines 1–360, `Hud.luau` lines 500–619 and 780–984, `init.client.luau` lines 150–419, plus targeted greps of `MatchSim`, `MatchService`, `WorldRenderer`, `InputController`, `StadiumBuilder`, `LobbyBuilder`, `tests/run.luau`.

### Checks run (results)
- `./tools/bin/lune.exe run tests/run` → **115 passed, 0 failed** (Goal reset spec shows 5 test cases: full sequence, both teams/repeated goals, all 5 modes spacing, roster changes during reset, match-ending goal skips reset).
- `./tools/bin/rojo.exe build default.project.json -o %TEMP%\opencode\audit_build.rbxlx` → OK, **463,265 bytes**, SHA-256 `280D13DE2FBB8A3EF3D5F41897EE2CBF6DF3B28CBC76C0923725C5A5A0148D94` (matches `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx`).
- Found: working `build/BALL_HUNT.rbxlx` is **543,270 bytes**, SHA-256 `E086DBD567390113BF74EE5C34FB4696BE9CFB656597250B68303740E1D9FC90`, 27 scripts including `startKickoffReset` — a Studio-saved copy, not the 463,188/463,265 bytes quoted in earlier docs. No Roblox Studio process was running.
- **NOT run this session:** Studio Play Solo / Local Server / Device / profiler / publish. Studio evidence is from earlier sessions and cited as such.

### Audit findings (gap report)
- **Working / tested:** server rules and all 5 modes, matchmaking + bot backfill, Goal Celebration & Kickoff Reset logic (phases, centre ball, 7-stud protect radius, reset formation, synced snapshot countdown, conceding-team restart, roster safety), full flow wiring, sprite pipeline + published-safe pixel fallback, menu/settings/profile panels, mode cards, HUD, queue/result overlays, PC + touch input code.
- **Visual gaps vs references (main remaining work):** main menu (dim dusk scene, plain text logo, blue Play, small cats — Ref 5/6 want bright scene, blue/yellow pixel logo + paws, green Play, big cats); lobby (sparse cyan/pink path + plain blue box portal — Ref 5 wants open pastel plaza, cherry blossoms, paw banners, glowing arched portal, waiting count); hall (3D neon signage overlaps overlay header/cards, cards crammed at bottom, no red Back — Ref 5 bottom-left); stadium (dark enclosed bowl, washed-out mint pitch, no sky/cherry-blossom border/fence — Ref 3/5); HUD (dark single pill vs blue/red split scoreboard + separate timer pill; huge glossy KICK/PASS circles vs icon+label buttons; joystick styled?); GOAL overlay (team-tinted "GOAL!" in dark pill, no top-right toast, flat cyan quad shield, countdown/caption overlap cat — vs page 16 preview); result (no Replay button; not re-captured in newest build); cats/ball close but faces/eyes/red palette differ, extra expressions/effects (swirl trails, star bursts) missing; logo not matching Ref 6.
- **Functional/verification gaps:** no Replay/Play Again; loading feedback minimal; multi-client M1–M7 NOT RUN; touch match/portrait/tablet D2–D5 NOT RUN (only a phone-landscape lobby screenshot, touch not exercised); performance P1 NOT RUN; audio audibility not verified; published place not verified (owner publish needed).
- **Docs corrected:** earlier "≈90% implemented / ≈78% verified" replaced by weighted accounting **≈79% implemented / ≈50% verified** in `PROJECT_STATUS.md` §1. Earlier statements of "reference-locked" visuals are superseded by the gap table above.

### Backup (new)
- git annotated tag `backup-pre-reference-upgrade-20261226` on `bacaaf6`.
- `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 bytes, SHA-256 `E086DBD5…F9FC90`).
- `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 bytes, SHA-256 `280D13DE…0148D94`).
- Kept: `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 bytes), tag `backup-pre-goal-reset`.
- Files changed this session: documentation only (see below). **No game source or tests changed.**

### Documentation updated (this session)
- Rewrote to the verified current state: `PROJECT_STATUS.md`, `IMPLEMENTATION_PLAN.md` (Phases 0–11 with tasks, priorities, dependencies, acceptance criteria, audit gap report), `MASTER_PLAN.md` (six references + §15 mapping, per-screen visual blueprint, approval protocol), `PROGRESS_LOG.md` (this entry), `QA_CHECKLIST.md`, `TECHNICAL_DOCUMENTATION.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`, `README.md` (previous README still described the Part-I top-down build).
- Historical docs left intact: `PROJECT_PLAN.md`, `PROJECT_PROGRESS.md`, `WORK_LOG.md`, `TESTING.md`, `DECISIONS.md`, `HANDOFF.md`, `ARCHITECTURE_AND_CONTROLS.md`, `VISUAL_REDESIGN_PLAN.md`.
- Added `docs/reference/updated_pdf/` — the 7 UPDATED PDF reference images extracted losslessly (p01/p14 logo, p09 Ref 1, p10 Ref 2, p11 Ref 3, p12 Ref 4, p13 Ref 5, p16 §15 preview) + `README.md` page/file map; referenced from `MASTER_PLAN.md` and `AI_HANDOVER.md` (commit after `7a22ce7`).

### Design preview / approval record (10-minute rule)
- This session's document presents the audit + plan and requests approval to start the Phase 3 preview series with **P1 main menu**. No visual design was changed in this session.
- To be recorded for each preview from the next session on: preview path, references, date/time sent, owner response or timeout, decision, status.

### Blockers
- None technical for Phase 3 previews. Phase 10 (publish/live verification) remains owner-only (O-18).

### Next task
- Produce the **P1 main-menu preview** against Ref 5 top-left + Ref 6, save it under `docs/previews/`, log the approval request in this file, and implement it only under the reference-locked approval rule. Then P2 lobby, P3 hall, P4 arena + HUD, P6 goal overlay, P7 result (with Replay), P5 mobile controls, P8 sprites/effects. After the visuals: Local Server multi-client M1–M7, Device D1–D5, profiling P1, owner publish U1–U3.

---

## 2026-12-26 — Session 1: UPDATED PDF (§15 Goal Celebration & Kickoff Reset)

### Audit
- Read `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages) and viewed reference pages 13 (player journey) and 16 (goal celebration preview).
- Inspected repository: `src/client` (8 files), `src/server` (6 files), `src/shared` (9 files), `src/spritekit` (3 files), `tests/` (10 specs + helpers), docs, `build/BALL_HUNT.rbxlx`.
- Gap found: the old goal flow was `GoalPause` (2 s) with the ball parked where it was; no centre reset, no protected circle, no countdown UI, no `GoalCelebration`/`KickoffReset` states. Everything else from the earlier work was present (menu, lobby, hall, 5 modes, stadium, HUD, pixel fallback, hall header fix).
- Existing Lune tests: 110 passed before changes.

### Backup
- `git commit b6d0808` "backup before goal celebration & kickoff reset: Stages 3-9 working tree…" and tag `backup-pre-goal-reset`.
- Copied working place build to `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx`.
- Pushed branch `3d-redesign` to `origin` on 2026-12-26 (backup commit `b6d0808`, feature commit `6912356`).

### Plan and documentation
- Created: `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`.
- Existing docs kept and cross-linked (`PROJECT_STATUS.md`, `PROJECT_PROGRESS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`, `ARCHITECTURE_AND_CONTROLS.md`, `README.md`).

### Implementation — Goal Celebration & Kickoff Reset
Files modified:
- `src/shared/Config.luau`: removed `Match.GoalPauseSeconds`; added `Match.GoalCelebrationSeconds = 1.2`, `Match.KickoffResetSeconds = 3.0`, `Match.KickoffProtectRadius = 7.0`; added `Config.FormationReset` (mirrored reset spots, all outside the circle); `validate()` checks the new values and that every reset spot is outside radius + 1.
- `src/shared/MatchSim.luau`: phases `Playing → GoalCelebration → KickoffReset → Playing`; `awardGoal` enters `GoalCelebration`; `startKickoffReset` moves the ball to (0,0), places both teams on `FormationReset`, starts the server timer, emits `goal_reset`; `updateKickoffReset` freezes inputs, clamps every cat to ≥ radius + 0.4 from centre, and at zero gives the ball to the conceding team's lowest-slot cat and emits `kickoff`; snapshot adds `goalReset { celebrating, active, remaining, seconds, radius, scorer, kickoffTeam }`.
- `src/client/Hud.luau`: new goal overlay (`GOAL!`, `<TEAM> SCORED!`, `3s` countdown, "No one can reach the ball!"), driven only by the server snapshot; hidden on result and outside matches; timer turns gold during the two phases.
- `src/client/WorldRenderer.luau`: client-only cyan shield at the centre during `KickoffReset` (ring, inner glow, ForceField wall; 3 parts, no collision/query/touch), pulsing in `render`; hidden otherwise.
- `src/client/Effects.luau`: synced 3-2-1 ticks from the snapshot during `KickoffReset`; `goal_reset` sound.
- `src/client/init.client.luau`: goal event no longer uses the 1.6 s flash announcement; the snapshot-driven overlay shows the banner for the full celebration + reset.
- Tests: `tests/spec_goal_reset.luau` (6 new tests: full sequence, both teams + repeated goals, 1v1–5v5 spacing/resume, roster changes during reset, match-ending goal); updated `spec_rules`, `spec_kick`, `spec_bots`, `spec_config`, `tests/run.luau`.

### Tests and build
- `./tools/bin/lune.exe run tests/run` → **115 passed, 0 failed**.
- `./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx` → OK, **463,188 bytes**, SHA-256 `9322bc24d34fa1619601e42a56bb55a5d3307a992b438b7b56af389c9b717393`.
- Studio Play Solo run of the new build: see "Studio verification" below.

### Design preview / approval record (§9, §15 approval rule)
- Preview: Studio Play Solo screenshot of a real goal in the new build — GOAL! banner, "BLUE/RED SCORED!", 3s countdown, "No one can reach the ball!", cyan shield with the ball at centre and both cats outside it. File: `docs/media/stage3_9/stage10_goal_reset_preview.png` (see below).
- Reference followed: PDF §15 visual preview (page 16) and References 3/4/5 for HUD/pitch/cat style.
- Requested from owner on 2026-12-26 in the final report: approve or request changes.
- 10-minute rule: no response arrived during this work session; per the rule the reference-locked version is kept. Any owner change request is recorded here in a later entry.
- Note: the goal overlay follows the PDF preview, not a new style. The only deliberate difference: after the countdown the conceding team receives the ball (existing BALL HUNT kickoff rule O-08) instead of a loose-ball scramble.

### Studio verification (PASS, 2026-12-26)
- Build under test: `build/BALL_HUNT.rbxlx`, 463,265 bytes, SHA-256 `280d13de2fbb8a3ef3d5f41897ee2cbf6df3b28cbc76c0923725c5a5a0148d94`. Studio 0.751.0.7511605, Play Solo, PC window 1280x697.
- Run: main menu -> Play -> lobby -> hold W into the PLAY portal -> hall -> JOIN QUEUE 1v1 -> bot fills after 8 s -> match starts -> Red bot scores.
- Seen in the capture frames: GOAL! (red tint) + "RED SCORED!", confetti, clock frozen at 1:55, score 0-1; then the cyan protected circle at centre with the ball glowing inside it, `3s` then `1s` with "No one can reach the ball!", local YOU cat and bot at reset spots outside the circle; then play resumes at 1:54 with the ball at the conceding side and KICK/PASS available. A later 0-3 goal went straight to the result overlay (no reset), as designed.
- Log `0.751.0.7511605_20261226T130938Z_Studio_0798D_last.log`: `[BallHunt] server ready (v0.2.0) - 2107 world instances`, `[BallHunt] client ready`, `[BallHunt] match started mode=1v1 players=1`, `[BallHunt] match ended mode=1v1`; no game script errors (only Roblox built-in HttpTraceError/telemetry lines).
- Evidence: `docs/media/stage3_9/stage10_goal_celebration.png` (GOAL! + RED SCORED!), `stage10_goal_reset_preview.png` (3s, shield, ball at centre), `stage10_goal_reset_countdown_1s.png` (1s), `stage10_reset_resumed.png` (resumed play at 1:54).
- Fix from the first capture: the local restart taker stood on the centre line and hid the ball in the third-person view; `FormationReset` slot 1 moved to z=6 (both teams mirrored), tests and Studio run repeated.
- Cosmetic notes (not changed): the GOAL! banner can overlap a floating bot name tag, and the countdown caption touches the local cat's head at 1v1 camera distance. The shield is a client visual; the first frames show it as a cyan glowing quad/dome.
- NOT RUN in Studio: Local Server with 2 clients, phone match/touch, portrait, performance tools; live published place blocked on owner publish.
- After this run the Studio process used for testing was closed; temp capture frames were removed.

### Next task
- Multi-client Local Server test (2 clients) for the goal reset and mode queues; then touch/phone match test; then owner private publish + live check.

### Feature commit
- `6912356` — goal celebration & kickoff reset (UPDATED spec §15), tests 115/115, plan and QA docs; pushed to `origin/3d-redesign`.
