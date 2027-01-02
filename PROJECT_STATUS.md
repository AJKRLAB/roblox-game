# BALL HUNT — Project Status

**Last updated:** 2027-01-02 (Session 6 — multi-client Local Server run: M1–M5 + M7 verified, 2v2 runtime verified, hall toast overlap fixed; device emulation phone landscape D2 partial + 4:3 lobby D4 partial; PC movement + right-drag camera orbit verified; 144 tests, build 517,666 B)
**Current phase:** Phase 3 — Visual previews & design approval (previews in `docs/previews/` captured on the Session 5 build; owner approval pending); Phases 0–1 done; Phase 2 mostly done; multi-client core flow verified Session 6; mobile portrait/tablet, profiling, live publish pending.
**Overall progress (weighted, evidence-based, not feature counting):** **≈91% implemented** (code exists, compiles, builds, logic unit-tested) · **≈76% verified** against the full UPDATED brief (evidence = 144 Lune checks + Play Solo + local-server 2-client run + emulated iPhone landscape/4:3 + multi-client evidence on Session 6 build).

> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images on pages 9–14, §15 Goal Celebration & Kickoff Reset + preview on page 16).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and `IMPLEMENTATION_PLAN.md` before changing anything.

## 1. Weighted progress (verified, not estimated)

Levels: **Impl** = code exists and compiles; **Verified** = evidence recorded (Lune test / Studio Play Solo / multi-client / device / live). Weights total 100.

| # | Area | Weight | Impl | Verified | Evidence / what is missing |
|---|---|---|---|---|---|
| 1 | Server rules: movement, pass/catch/intercept, steal, kick, scoring, timer, phases, 5 modes, matchmaking, bot backfill, roster/leave/replace | 14 | 14 | 13 | 144/144 Lune checks incl. enum allow-list; multi-client Local Server verified 2-player 1v1 queue/match, bot backfill, score limit, 2v2 bots; live pass/kick still not isolated by a human |
| 2 | Goal Celebration & Kickoff Reset logic (§15) | 10 | 10 | 10 | 5 test cases in `spec_goal_reset.luau`; Play Solo visual sequence (Session 5) + **two-client synced GOAL!/countdown/shield + disconnect during reset** (Session 6) |
| 3 | Player-flow wiring: menu → lobby → hall → queue → match → result → replay / lobby + loading screen + panels | 8 | 8 | 8 | Play Solo PC flow; Replay click (S4), Back to Lobby click (S5); Settings toggles clicked; **multi-client auto-return to lobby verified** (S6) |
| 4 | Cat/ball pixel sprites, animations, icons, effects vs References 1 & 4 | 10 | 9 | 7 | Cat faces/paw/ball icons/star burst/confetti/ambient lobby cats seen in Studio; full animation row audit and swirl trails pending; custom skins sheet not implemented |
| 5 | 3D environment fidelity: lobby plaza, neon hall, stadium vs References 3 & 5 | 14 | 14 | 11 | Saturated pitch, 6 tier stands, banner poles, floodlights, brighter sky/clouds, richer lobby palette + ambient cats + spawn inlay, brighter hall frames/cards seen in Studio (3249 world instances); still short of full reference detail (stadium perimeter fence/blossom density, crowd styling, hall backdrop depth) |
| 6 | UI/HUD/overlay fidelity: main menu, mode cards, scoreboard/timer, action buttons, goal overlay, result, mobile layouts | 16 | 16 | 14 | Menu cats fully visible; royal-blue cyan-edged cards; split scoreboard + timer capsule; cyan ring/dome shield; Pass/Kick buttons; GOAL! + streaks + paw chips + toast + clock chip + caption; result with Replay + Back to Lobby; **hall toast overlap fixed and verified in emulated phone**; phone landscape menu/lobby/hall/HUD/result fit checked (S6); portrait + tablet hall/match still unverified |
| 7 | PC controls & camera | 5 | 5 | 4 | W/D movement + right-drag yaw/pitch orbit verified (S6); Space pass, E kick not individually verified (K-16) |
| 8 | Mobile/touch & responsive (joystick, PASS/KICK, safe area, portrait, tablet) | 8 | 6 | 3 | Emulated iPhone 17 Pro landscape (S6): layout, joystick drag (lobby + match), right-half camera drag, KICK tap, result all observed; 4:3 lobby layout; PASS tap, portrait phone, 4:3 hall/match not run |
| 9 | Performance & reliability | 6 | 4 | 2 | Code review (60 Hz sim / 20 Hz snapshots, pooled GUI effects, shield); 3-process multi-client match run without script errors; no Studio profile (3249 world instances) |
| 10 | Publishing & live verification | 5 | 1 | 0 | Owner-only; fallback fix not republished/confirmed live |
| 11 | Docs, backups, handover, automated checks | 4 | 4 | 4 | Session 6: 144/144 tests, 29/29 compile + 29/29 enum, Rojo build 517,666 B (SHA-256 `137F7E4E…992A`), docs + 29 evidence PNG updated |
| **Total** | | **100** | **91** | **76** | |

## 2. What was done and verified in this session (Session 6 — 2027-01-02)

- **Source change:** `src/client/Hud.luau` — notice toast moved to dedicated top-most ScreenGui `BallHuntHudToast` (`DisplayOrder = 30`; destroyed with the HUD) and placed below the hall header in `hall` phase (`relayout` + `setZone` calls `relayout`). Fixes the "Searching for 1v1..." pill being clipped under `ModeSelectGui` (DisplayOrder 16). Verified on rebuilt build in emulated iPhone landscape (`docs/media/session6_phone_hall_toast.png`, crop `session6_phone_hall_toast_crop.png`).
- **Automated/build:** `scripts/test.ps1` → 144 passed, 0 failed; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **517,666 bytes**, SHA-256 `137F7E4E0F4816441ACF12CBA638F3B8BE86D2B9033FB5E3573492155D82992A`.
- **Local Server multi-client (2 Studio clients + server):**
  - M1 PASS — both in lobby 2/10, see each other's tagged cat (`session6_m1_lobby_client1/2.png`).
  - Solo queue bot-fill 8 s + "Stadium busy — this match is next!" (`session6_busy_queue.png`).
  - M2 PASS — both queue 1v1 → `players=2`, Blue/Red assignment (`session6_m2_blue_client.png`, `session6_m2_red_client.png`).
  - M3 PASS — synced GOAL!, 3s→2s clock chip, caption, cyan ring/dome, score 0–1 on both clients (`session6_m3_goal_blue.png`, `session6_m3_goal_red.png`).
  - M4 PASS — both teams score, repeated goals, score limit 3 ends match (Red 3–2 Blue), result overlay on both clients (`session6_m4_result_blue.png`, `session6_m4_result_red.png`).
  - M5 PASS — killing Client2 ~3.4 s after a goal (in KickoffReset) swaps Red to an orange bot; remaining client keeps playing, reset completes, match ends normally (`session6_m5_disconnect_bot.png`). No leave toast is sent (silent swap).
  - M6 PARTIAL — no join-in-progress path exists (single match room; late queue shows "Stadium busy"); not separately captured during a reset frame.
  - M7 PASS — auto-return to lobby on both clients (`session6_m7_auto_return.png`); multi-client Replay click not captured (single-client Replay click verified S4).
  - 2v2 runtime first exercised — `match started mode=2v2 players=1`, 4 cats on pitch, Red bots scored and won 0–3 in 44.6 s (`session6_2v2_queued.png`, `session6_2v2_kickoff.png`, `session6_2v2_goal.png`). 3v3–5v5 remain unit-tested only.
  - Round-3 "no goal" explained: kickoff alternates, so Red (idle Client2) had the ball; not a bug.
- **PC controls (K-16 partial):** W movement and D strafe observed (`session6_pc_D_move.png`); RMB right-drag orbit yaw + pitch verified (`session6_pc_rmb_orbit.png`, `session6_pc_rmb_pitch.png`); E kick / Space pass on PC still not individually verified (tight 0.9 s `InitialStealGrace` at kickoff, automation mistimed).
- **Device emulation (Play Solo):** D2 PARTIAL (iPhone 17 Pro landscape: menu/lobby/hall/queued/HUD/result fit, joystick drag, right-half camera drag, KICK tap, `session6_phone_*.png`; PASS tap not tested); D3 NOT RUN (portrait); D4 PARTIAL (640×480 4:3 lobby clean, `session6_tablet_lobby.png`; hall/match not captured).
- **NOT run:** S12 forced sprite fallback recheck on this build, audio audibility, profiling P1/P4, real phone D5, live publish U1–U3.
- **Visual gaps (K-05) unchanged:** stadium perimeter/blossom density, hall backdrop depth, menu backdrop foreground, carrier swirl trails, cat expression/palette polish remain refinements; no new art direction added.

## 2b. Session 5 summary (2026-12-28 edits finished & verified 2027-01-01)

- **Visual fidelity pass (§15 preview + Ref 5/6)** on top of Session 4 commit `877a305`:
  - `src/shared/Config.luau`: `Camera.ResetShot = { Distance = 44.0, PitchDegrees = 16.5, TargetY = -2.4, FieldOfView = 68 }`; `Camera.Lobby` 18/8/23°; `Match.KickoffProtectRadius` 7.0 → **23.7** + `Match.ShieldVisualRadius = 23.7`; `FormationReset` = `{28.7, 0}, {16, -26}, {29, 18}, {-26, 22}, {20, -20}` (all > radius + 1 from centre); `Lobby.Spawn.z` 16 → 6.
  - `src/client/CameraController.luau` + `init.client.luau`: `setResetShot(active)` locks the p.16 set-piece framing on the centre ball/dome during `GoalCelebration` / `KickoffReset` (behind restart taker, ResetShot pitch/distance/TargetY/FOV, snap on enter).
  - `src/client/WorldRenderer.luau`: shield recoloured cyan (outer ring 96,230,255; inner 165,240,255; paws 120,225,255; pad 150,236,255; ForceField wall 70,190,255; `DomeGlass` SmoothPlastic 150,236,255), flattened dome (wall d×0.464, skin d×0.472), lower transparency (wall 0.22, pulse 0.20+0.05; skin 0.58, pulse 0.54+0.06), inner ring 0.05; 5 client-only ambient plaza cats (lobby only, no name tags, cleared in hall/match).
  - `src/client/Hud.luau`: score pill `barTop = 8`; timer capsule `128×28`, bottom `-6s`, TextSize 24; GOAL banner `min(vw-24, 760*gk*s) × 150*gk*s` at `barTop+barH+capH+4s` (fixes timer hidden behind banner); flanking paw chips at `banW*0.22+8s`; reset chip `banY+banH+8*gk*s`.
  - `src/client/MenuGui.luau`: `logoBox` y 18; `catsBox` (62,322) 680×336; Blue cat (0,0) 330×336, Red cat (320,0) 330×336 — paws fully visible; `buttonsBox` (852,156) 376×344; Play 376×112, Settings/Profile 376×94; fonts 56/46/46.
  - `src/client/ModeSelectGui.luau`: royal-blue glass cards — CARD_TOP (58,128,255), CARD_MID (30,84,214), CARD_BOTTOM (14,42,142); NEON_FRAME (104,220,255); DIM_TEXT (216,232,255).
  - `src/server/LobbyBuilder.luau`: brighter hall palette (grout 44,50,112; tileA 122,130,210; tileB 104,112,194; wall 20,40,104; wainscot 30,62,150; frame 52,112,248; frameDeep 30,70,196; pane 10,22,64); spawn inlay follows `Config.Lobby.Spawn.z`.
  - `src/server/StadiumBuilder.luau`: centre circle smooth 48-segment ring radius 7.35; 8 tick marks removed.
  - `tests/run.luau`: Roblox `Enum.<Type>.<Item>` allow-list check (+29 checks; caught invalid `Enum.Material.Smooth`, corrected to `SmoothPlastic`); `tests/spec_rules.luau`: reset spot assertions use `Config.FormationReset[1]`.
- **Automated checks (final tree):** syntax 29/29 clean; enum check 29/29 clean; `scripts/test.ps1` → **144 passed, 0 failed**; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **516,415 bytes**, SHA-256 `8A30EED54FD44F2EABA43579EB12CC26F5C63F006CFE4E978A28550E5ECD9BB4`.
- **Studio Play Solo on the final build** (0.751.0.7511608, PC, 896×463 viewport, log `0.751.0.7511608_20270101T194342Z_Studio_D0601_last.log`): `server ready (v0.2.0) - 3249 world instances`, `client ready`, 4× `match started mode=1v1 players=1` / `match ended mode=1v1`, no game script errors.
  - Main menu: both cats fully visible (paws included), tagline, blue BALL / yellow→orange HUNT logo, green Play + blue Settings/Profile — `p1_main_menu.png`.
  - Settings panel fresh capture `p1b_settings.png`; clicked **Sound → label On → Off** (`docs/media/session5_settings_sound_off.png`); clicked **Camera speed → Medium → High** (`docs/media/session5_settings_camera_high.png`); Back returned to menu.
  - Profile panel fresh capture `p1c_profile.png` (faces, 3mk_Infinity, Matches/Wins/Losses/Goals 0, note, Back); Back returned to menu.
  - Lobby: spawn z=6, closer camera, 5 ambient cats, inlay ring, pastel plaza, PLAY portal, waiting pill 1/10, caption — `p2_lobby.png`. Hold W → portal → hall.
  - Hall: brighter hall frames/windows, 5 royal-blue cyan-edged cards, navy trophy header "Select Match Mode", red Back — `p3_hall.png`; 1v1 queued state fresh — `p3_hall_queued.png` (1/2, "Waiting for players - bots fill in 4s [BOT]", red LEAVE QUEUE, others IN ANOTHER QUEUE).
  - Match HUD: Blue 0 - 0 Red split pill with faces, timer capsule `01:57` fully visible below bar, Pass/Kick buttons, hint bar — `p4_match_hud.png`.
  - Goal celebration: GOAL! banner no longer covers the timer (`01:55` visible), blue streaks, navy paw chips, toast "Goal! Red Scored!", cyan outer ring + flattened cyan dome around the centre, "No one can reach the ball!" caption, cyan "1s" clock chip, confetti, score 0–1 — `p6_goal_overlay.png`.
  - Result: "RED TEAM WINS!", cat faces, 0 : 3, "1v1 - First to 3 goals", countdown, green REPLAY + blue BACK TO LOBBY — `p7_result.png`.
  - **BACK TO LOBBY click VERIFIED:** result frame "auto in 6s" captured, clicked BACK TO LOBBY, lobby shown 1.4 s later — `docs/media/session5_back_to_lobby_before.png` / `_after.png`.
  - PC controls: W movement observed again; E and Space key presses sent in a match with no isolated visual assertion; right-drag attempt in lobby showed no observed camera change → K-16 remains OPEN.
- **NOT verified this session:** individual Space/E/right-drag (K-16), audio audibility, Local Server multi-client M1–M7, Device/mobile D2–D5, profiling P1, live published place U1–U3. Replay click not re-clicked this session (verified Session 4).
- **Previews refreshed:** all 9 PNG in `docs/previews/` recaptured on the Session 5 final build; `docs/previews/README.md` updated. Approval request presented 2027-01-01; no reply logged yet.
- **Untracked artifact left untouched:** `docs/media/pixel_cat_custom_skins.png` (2026-12-29 6-skin concept sheet) — not referenced by code, not committed.
- **Backups:** unchanged — `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B); tags `backup-pre-reference-upgrade-20261226`, `backup-pre-goal-reset`.

## 3. Audit — what works (verified or clearly evidenced)

- **Rules & modes (unit-tested):** movement, pass/catch/intercept, steal with grace and steal-back lockout, directional kick, out-of-bounds clamp/bounce, scoring, 120 s clock, first-to-3 / leader / Draw, Countdown → Playing → GoalCelebration → KickoffReset → Playing and MatchOver → newMatch; 1v1–5v5; matchmaking queues with 8 s bot backfill; bot AI; roster replace/removal; team balance rules.
- **Goal Celebration & Kickoff Reset logic:** 1.2 s `GoalCelebration`, 3.0 s `KickoffReset`, ball at centre `(0,0)` with zero velocity, possession cleared, **23.7-stud** protected radius enforced per tick, pass/kick/steal/score rejected because phase is not `Playing`, mirrored `FormationReset` (new spots), synced countdown from snapshot, conceding team restarts, match-ending goal skips reset, roster changes during reset safe.
- **Flow (Play Solo PC, Session 5 final build):** Main menu → Settings panel + toggle clicks + Back → Profile panel + Back → Play → lobby → glowing PLAY portal → Matchmaking Hall → 1v1 queue → bot fill → match → goals → result overlay → **Back to Lobby click returns to lobby** (also auto-return observed). Replay click verified Session 4.
- **Replay (Session 4 evidence):** `Replay` remote from the result screen only; server checks `rec.inMatch` and `m.overAt`, removes the player from the finished match (bot replaces), returns to hall and re-enters the same mode queue with an aged join time so bots backfill immediately; next `State` re-enters matchmaking.
- **Sprite pipeline:** pixel cats/ball/icons generated by `tools/art/gen_sprites.py` into `SpriteData.luau`; live path uses pooled GUI `Frame` pixel fallback in `SpriteFactory.luau`; forced-fallback Studio check passed 2026-12-25.
- **Foundation:** Rojo 7.8.1 build reproducible; Lune 0.11.2 test suite green (144); no Datastores/uploaded assets; avatars disabled; server-authoritative remotes with phase guards.

## 4. Audit — gap report vs the six references (Session 5 final build, 516,415 B)

| Screen / asset | Reference | Current state (Session 5 build) | Status |
|---|---|---|---|
| Main menu | Ref 5 top-left, Ref 6 logo | Bright stadium/field backdrop under blue sky, blue "BALL" + yellow→orange "HUNT" pixel wordmark with ball + blue/red paw marks, tagline, big Blue/Red cats **fully visible with paws**, green Play pill + blue Settings/Profile, watermark and PlayerList removed. Backdrop is still a distant stadium with small trees rather than the lush blossom foreground of Ref 6 | **PASS (close)** |
| Settings / Profile panels | Ref 5/6 UI style | Clean navy panels over hidden menu, Back button clear; Settings rows (Sound On/Off, Camera speed Medium/High) **click toggles + label changes verified**; Profile panel (faces, 3mk_Infinity, stats, note) captured | **PASS** |
| Waiting lobby | Ref 5 top-right | Open pastel plaza, blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, waiting-players pill 1/10 + caption, local cat with ring, **5 ambient blue/red cats**; spawn closer to portal | **PASS (close)** |
| Mode select / hall | Ref 5 bottom-left | Navy "Select Match Mode" trophy header, five **royal-blue cyan-edged** cards with cat faces/counts/themed subtitles, JOIN/LEAVE states, red Back; brighter hall frame/pane architecture behind. Hall backdrop still flatter than Ref 5 bottom-left | **PASS (overlay) / PARTIAL (hall backdrop)** |
| Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | Saturated green checker pitch, white lines, smooth 48-seg centre circle, goals/nets, six-tier blue stands with crowd, trees, blue paw banners on white poles, tall floodlights, clouds, blue sky; closer camera (15.5) showing local cat and goal-to-goal action; perimeter fence / blossom density still lighter than Ref 3 | **PARTIAL — improved** |
| Blue/Red cats, ball, animations | Ref 1, Ref 4 | Pixel-art cats with scarf/muzzle/outline, big eyes, open mouths; larger billboards (~4.6×5.5 studs cat, ~4.0×3.4 ball); front/back rows, Idle/Run/Kick/Pass/Celebrate, ball frames, icons; visible in menu, cards, HUD and as ambient lobby cats. Full animation-row evidence and reference-perfect palette remain open; custom skins sheet not implemented | **PARTIAL — improved** |
| Effects | Ref 1, Ref 4, §15 | Confetti, floating labels, star bursts (`Effects:starBurst`), built-in sounds, countdown ticks, synced celebrate; swirl trails behind carriers not seen; audio audibility unverified | **PARTIAL** |
| In-match scoreboard / timer | Ref 5, §15 | Split blue/red pill with faces + "Blue"/"Red", centred "0 - 0" dash in a navy score pill, possession pips, separate centred navy timer capsule below (`mm:ss`, 128×28, mode hidden) — fully readable in normal play and during GOAL! | **PASS** |
| PASS / KICK / joystick | Ref 5, §15 | Darker teal circular buttons with inner rim, paw Pass left, larger rugby-ball Kick right, SPACE/E captions hidden in touch mode; joystick code exists but not runtime-observed; Space/E not individually asserted | **PASS (desktop visuals) / UNVERIFIED (input + touch)** |
| Goal celebration & kickoff reset (§15) | Page 16 preview | Yellow/orange "GOAL!" with blue streak fan, flanking navy paw chips, top-right navy "Goal! / Red Scored!" toast, cyan "1s/3s" clock capsule + "No one can reach the ball!" caption, confetti, score update; **cyan outer ring + flattened cyan dome** around centre ball; set-piece camera framing on centre ball; timer visible above banner | **PASS (close)** |
| Result screen | Ref 4/5 UI style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red faces, score, mode/reason, "Replay or return to lobby - auto in Ns", padded green REPLAY + blue BACK TO LOBBY; **Back to Lobby click verified Session 5**; Replay click verified Session 4; auto-return observed | **PASS** |
| Mobile layouts / portrait / tablet | Ref 5, §4–5 | Touch mode, joystick, PASS/KICK, safe-area logic, portrait branches exist in code; no runtime device test in Session 5 build | **PARTIAL / UNVERIFIED** |
| Hall 3D backdrop | Ref 5 bottom-left | Brighter blue window frames/panes behind overlay; still less architectural depth than Ref 5 | **PARTIAL — improved** |

## 5. Missing or weak items vs the brief

- **PC controls individually:** right-drag orbit, Space pass, E kick not individually evidenced (K-16).
- **Visual fidelity close but refinable:** stadium perimeter fence/blossoms, crowd styling, hall backdrop depth, menu backdrop foreground, carrier swirl trails, cat expression set; custom-skin concept sheet not part of scope.
- **Mobile runtime proof:** joystick drag, PASS/KICK taps, camera drag, safe areas, portrait, tablet (D2–D4).
- **Multi-client proof:** Local Server M1–M7 not run.
- **Performance profiling** not run (3249 world instances now); audio audibility not verified.
- **Published build** not verified after the sprite fallback fix (owner republish needed).
- **Deferred by earlier decisions:** Shop button hidden, third Up touch button not built, session-only stats/settings (no DataStores), one match room at a time ("Stadium busy").
- **Balance note:** 23.7-stud kickoff protect radius and new reset formation chosen for §15 preview scale; not human-playtested (K-21).

## 6. Bugs / known issues

See `KNOWN_ISSUES.md`: K-01 live place not verified; K-02 multi-client not run; K-03/K-04 mobile not run; K-05 remaining visual gaps (stadium perimeter, hall backdrop depth, backdrop foreground, trails, cat expressions); K-06 Replay + Back to Lobby clicks verified (FIXED); K-08 Settings toggles + panels verified (FIXED); K-09 audio; K-10 profiling (3249 instances); K-15 bot tuning (1v1 idle player lost 0–3); K-16 right-drag/E/Space not individually asserted; K-17 runtime edge cases; K-18 timer capsule fixed (re-laid out 128×28, TextSize 24 in Session 5); K-19 all previews refreshed (FIXED); K-20 shield ring/dome now cyan (FIXED Session 5); K-21 larger protected circle/reset formation not human-playtested.

## 7. Blockers

- **Publishing / live verification (Phase 10):** owner-only Roblox account (`DECISIONS.md` O-18). Cannot be done from the repo alone.
- **Runtime verification (Phases 5–9):** Local Server + Device emulation runs still pending.

## 8. Exact next steps (in order)

1. Owner response on refreshed `docs/previews/` (approve or list revisions); apply any revision, log in `PROGRESS_LOG.md`.
2. Studio Play Solo quick pass: individually verify right-drag camera orbit, Space pass, E kick (K-16); optionally re-check Replay click on this build.
3. Phase 5.5 / 9.1 Local Server multi-client M1–M7 (2 clients).
4. Phase 9.2 Device emulation D2–D4 (phone landscape match, portrait hall/HUD, tablet).
5. Phase 8 profiling P1 with numbers recorded.
6. Phase 10 owner private publish + live check U1–U3.
7. Optional Phase 4/6 refinement: stadium perimeter/blossoms, hall backdrop depth, backdrop foreground, trails.

## 9. History (condensed)

- **2026-12-23:** Part I top-down delivery (59/59 checks, Play Solo evidence in `docs/media/`).
- **2026-12-24–26:** 3D redesign (Stages 1–9): 160×96 stadium, third-person camera, lobby/hall, EditableImage sprites + GUI pixel fallback (verified forced fallback 2026-12-25), hall header fix, touch input, 1v1–5v5 matchmaking.
- **2026-12-26 afternoon:** Goal Celebration & Kickoff Reset (§15) implemented, 115/115 Lune checks, Studio Play Solo goal sequence (`stage10_*.png`, commits `6912356`, `bacaaf6`).
- **2026-12-26 evening:** full UPDATED PDF re-read, independent verification of tests/build, visual gap audit, backups, docs rewritten (`7a22ce7`, `fb5835e`).
- **2026-12-27 Session 3:** visual upgrade + Replay + loading screen + HUD §15 rebuild committed (`71e66ef`); 115/115 tests, 502,890-byte build; Studio Play Solo flow verified; previews created.
- **2026-12-27 Session 4:** second fidelity pass (orange HUNT logo, orange buttons, brighter lighting/stadium/lobby, larger shield rebuild, darker teal buttons, GOAL! streaks/paw chips, compact panels), 115/115 tests, 511,597-byte build; Studio Play Solo: Replay click verified, Settings/Profile panels captured; previews refreshed; docs refreshed (`877a305`).
- **2026-12-28 edits / 2027-01-01 Session 5:** §15 preview fidelity pass (cyan shield/dome, reset-shot camera, 23.7-stud circle + reset formation, goal overlay timer gap, menu cats visible, royal-blue hall cards, lobby spawn/camera/ambient cats, smooth centre circle), enum allow-list check (144/144), 516,415-byte build; Studio Play Solo: Back to Lobby click + Settings toggles verified, all 9 previews refreshed; docs refreshed.
