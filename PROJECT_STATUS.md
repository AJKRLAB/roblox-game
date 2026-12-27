# BALL HUNT — Project Status

**Last updated:** 2026-12-27 (Session 4 — second visual fidelity pass: yellow→orange HUNT logo, orange Play/Settings/Profile, brighter lighting/stadium/lobby palette, larger shield rebuild, darker teal action buttons, GOAL! streaks/paw chips, compact panels; Studio Play Solo re-verification incl. **Replay click verified**, Settings/Profile panels captured)
**Current phase:** Phase 3 — Visual previews & design approval (previews refreshed in `docs/previews/`, owner approval pending); Phases 0–1 done; Phase 2 mostly done (Replay click now verified; loading screen present); visual rebuild largely in the tree with remaining refinements.
**Overall progress (weighted, evidence-based, not feature counting):** **≈89% implemented** (code exists, compiles, builds, logic unit-tested) · **≈68% verified** against the full UPDATED brief (evidence = 115 Lune checks + Studio Play Solo single-client on the 2026-12-27 Session 4 build).

> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images on pages 9–14, §15 Goal Celebration & Kickoff Reset + preview on page 16).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and `IMPLEMENTATION_PLAN.md` before changing anything.

## 1. Weighted progress (verified, not estimated)

Levels: **Impl** = code exists and compiles; **Verified** = evidence recorded (Lune test / Studio Play Solo / multi-client / device / live). Weights total 100.

| # | Area | Weight | Impl | Verified | Evidence / what is missing |
|---|---|---|---|---|---|
| 1 | Server rules: movement, pass/catch/intercept, steal, kick, scoring, timer, phases, 5 modes, matchmaking, bot backfill, roster/leave/replace | 14 | 14 | 13 | 115/115 Lune checks; no multi-client run |
| 2 | Goal Celebration & Kickoff Reset logic (§15) | 10 | 10 | 9 | 5 test cases in `spec_goal_reset.luau`; Play Solo visual sequence on new build |
| 3 | Player-flow wiring: menu → lobby → hall → queue → match → result → replay / lobby + loading screen | 8 | 8 | 7 | Play Solo PC flow + auto-return; **Replay click verified** via server log; Back to Lobby click not clicked; Settings/Profile panels opened + captured |
| 4 | Cat/ball pixel sprites, animations, icons, effects vs References 1 & 4 | 10 | 9 | 7 | Cat faces/paw/ball icons/star burst/confetti seen in Studio; full animation row audit and swirl trails pending |
| 5 | 3D environment fidelity: lobby plaza, neon hall, stadium vs References 3 & 5 | 14 | 13 | 10 | Saturated pitch, 6 tier stands, blue paw banner poles, tall floodlights, brighter sky/clouds, richer lobby palette seen in Studio (3241 world instances); still short of full reference detail (hall windows/neon architecture, perimeter fence/blossom density, crowd styling) |
| 6 | UI/HUD/overlay fidelity: main menu, mode cards, scoreboard/timer, action buttons, goal overlay, result, mobile layouts | 16 | 15 | 12 | Yellow→orange HUNT logo, orange Play/Settings/Profile, darker teal action buttons, split scoreboard + centred timer capsule, Pass/Kick icons, gold GOAL! + streaks + navy paw chips + toast + clock capsule + caption, result with Replay + Back to Lobby all seen on new build; mobile layouts unverified |
| 7 | PC controls & camera | 5 | 5 | 4 | W movement + closer match camera (15.5) framing seen; right-drag orbit, Space pass, E kick not individually asserted this session |
| 8 | Mobile/touch & responsive (joystick, PASS/KICK, safe area, portrait, tablet) | 8 | 6 | 1 | Code compiled; phone-landscape lobby screenshot from earlier build only; no touch interaction exercised |
| 9 | Performance & reliability | 6 | 4 | 1 | Code review only (60 Hz sim / 20 Hz snapshots, pooled GUI effects, shield); no Studio profile |
| 10 | Publishing & live verification | 5 | 1 | 0 | Owner-only; fallback fix not republished/confirmed live |
| 11 | Docs, backups, handover, automated checks | 4 | 4 | 4 | This session: 115/115 tests, 27/27 syntax, Rojo build 511,597 B, previews + docs refreshed |
| **Total** | | **100** | **89** | **68** | |

## 2. What was done and verified in this session (2026-12-27, Session 4)

- **Second visual fidelity pass** against the six references + §15 preview (working tree edits on top of Session 3 commit `71e66ef`):
  - Lighting retuned (`src/server/init.server.luau`): ClockTime 12.6, Brightness 2.0, Ambient (96,104,122), OutdoorAmbient (136,148,170), ShadowSoftness 0.35, EnvDiffuse 0.55, EnvSpecular 0.35, ExposureCompensation 0; Terrain.Clouds Enabled/Density 0.55/Cover 0.62/white (pcall).
  - Main menu logo `HUNT` recoloured to yellow→orange gradient (255,240,120 / 255,200,56 / 255,128,24); Play/Settings/Profile accent recoloured orange; panels 470 tall; compact Profile layout; panel open/close hides the menu wash/root cleanly (`MenuGui.luau`).
  - Mode-select cards brighter blue frame/palette/neon inner line (`ModeSelectGui.luau`).
  - Stadium palette saturated (pitch grassA (74,196,54) / grassB (46,158,46), apron (38,132,46); stands (78,104,214)/(58,80,186)/(112,142,240); pink blossoms (255,124,204)); six tiers, `standHalfX=76`, 34 fans/tier, `wallH=12.4`; blue paw banners on white poles at x ±60/±20 (pole 15.5, flag 6.2×9.0); floodlights `towerH=31` (`StadiumBuilder.luau`).
  - Lobby palette enriched (tiles (188,168,238)/(170,148,226), grout (104,88,158), grass (86,196,76), leaf (62,190,74), blossoms (255,124,204)/(255,178,228)/(236,84,174)) (`LobbyBuilder.luau`).
  - Shield rebuilt larger in `WorldRenderer.luau`: outer ring 36 Neon segments (0,132,214), inner ring 24 Neon segments (74,204,255), 4 Neon paw pads (0,150,222), Neon centre pad (112,228,255), ForceField wall (50,190,255), new Smooth `DomeGlass` skin (92,214,255) d*1.03×1.09×1.03; name tags enabled only in `phase == "lobby"` and switched off during matches.
  - HUD (`Hud.luau`): darker teal action buttons with inner rim; top bar blue→navy→red gradient with navy score pill; scores TextSize 40, names TextScaled 25; timer capsule `128×36` centred under the bar, `modeLabel` hidden, timer TextSize 27 formatted `mm:ss`; goal overlay adds 4 blue streak labels behind GOAL!, flanking navy paw chips 54×54, larger GOAL! banner (min(vw-40, 620s) × 110s) TextScaled, cyan reset chip 150×54 with clock + label, sub-caption capped 430s × 30s; banner/toast/paws/streaks show for the whole celebration, chip/clock/caption only during reset.
  - Camera Match Distance 20 → 15.5, ResultSeconds 6 (`Config.luau`); cat billboards 0.095 studs/px (~4.6×5.5), ball 0.10 studs/px (~4.0×3.4) (`SpriteEntity.luau`).
- **Automated checks re-run (final tree):** syntax 27/27 clean; `scripts/test.ps1` → **115 passed, 0 failed**; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **511,597 bytes**, SHA-256 `77388DAF2478DAC686BC4BE44AEBBDAF0A3250D2AE17E1BE9DCC31767012552B`.
- **Studio Play Solo on the final build** (0.751, PC, 902×454 viewport, log `0.751.0.7511605_20261227T141902Z_Studio_288B2_last.log`): `server ready (v0.2.0) - 3241 world instances`, `client ready`, match start/end lines, no game script errors.
  - Menu with yellow→orange HUNT and orange Play/Settings/Profile; Settings panel opens clean; Profile panel opens clean (faces, 3mk_Infinity, stats, note, Back); Back returns to menu; Play → lobby.
  - Lobby (pastel tiles, paw banners, blossom trees, PLAY portal, BALL HUNT billboard, waiting pill 1/10, caption, local cat) → hold W → hall (5 brighter cards + JOIN QUEUE + Back) → join 1v1 queue.
  - Match: scoreboard "Blue 0 - 0 Red" + faces + navy score box + timer capsule `01:57`; paw Pass / rugby Kick buttons; shield ring visible (but rendered as bright white dashed segments — see gap below).
  - Goal overlay: yellow/orange GOAL!, blue streak fan, navy paw chips, navy toast "Goal! Red Scored!", cyan "3s" clock capsule, caption "No one can reach the ball!", gold score 0–1.
  - Result overlay: "RED TEAM WINS!", faces, 0 : 3, "1v1 - First to 3 goals", auto-countdown, green REPLAY + blue BACK TO LOBBY.
  - **Replay click VERIFIED:** repeated clicks on the result REPLAY button produced successive server log `match started mode=1v1 players=1` at 14:14:02, 14:14:33, 14:15:01 UTC after `match ended mode=1v1` — fresh rematches start cleanly.
- **NOT verified this session:** Back to Lobby click; Settings toggles/Sound click; right-drag orbit, Space/E individually; audio audibility; Local Server multi-client M1–M7; Device/mobile D2–D4; profiling P1; live published place.
- **Known visual gap:** in captured frames the shield outer ring reads as bright white dashed segments and the cyan `DomeGlass` skin is not visibly obvious against the bright pitch (K-05).
- **Previews refreshed:** `docs/previews/` `p1_main_menu.png`, new `p1b_settings.png`, new `p1c_profile.png`, `p2_lobby.png`, `p3_hall.png`, `p4_match_hud.png`, `p6_goal_overlay.png` captured on the new build; `p3_hall_queued.png` and `p7_result.png` remain from the Session 3 build (not recaptured). `README.md` updated with mapping and approval status. Approval request presented to owner 2026-12-27; no reply recorded yet.
- **Backups:** unchanged — `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B); tags `backup-pre-reference-upgrade-20261226`, `backup-pre-goal-reset`.

## 3. Audit — what works (verified or clearly evidenced)

- **Rules & modes (unit-tested):** movement, pass/catch/intercept, steal with grace and steal-back lockout, directional kick, out-of-bounds clamp/bounce, scoring, 120 s clock, first-to-3 / leader / Draw, Countdown → Playing → GoalCelebration → KickoffReset → Playing and MatchOver → newMatch; 1v1–5v5; matchmaking queues with 8 s bot backfill; bot AI; roster replace/removal; team balance rules.
- **Goal Celebration & Kickoff Reset logic:** 1.2 s `GoalCelebration`, 3.0 s `KickoffReset`, ball at centre `(0,0)` with zero velocity, possession cleared, 7-stud protected radius enforced per tick, pass/kick/steal/score rejected because phase is not `Playing`, mirrored `FormationReset`, synced countdown from snapshot, conceding team restarts, match-ending goal skips reset, roster changes during reset safe.
- **Flow (Play Solo PC, 2026-12-27 Session 4 build):** Main menu → Play → lobby → glowing PLAY portal → Matchmaking Hall → 1v1 queue → 8 s bot fill → match → goals → result overlay → **Replay click starts a fresh match** / auto-return to lobby. Loading screen `BallHuntLoading` exists until first State. Settings and Profile panels open cleanly and Back returns to menu.
- **Replay (verified by click + server log):** `Replay` remote from the result screen only; server checks `rec.inMatch` and `m.overAt`, removes the player from the finished match (bot replaces), returns to hall and re-enters the same mode queue with an aged join time so bots backfill immediately; next `State` re-enters matchmaking.
- **Sprite pipeline:** pixel cats/ball/icons generated by `tools/art/gen_sprites.py` into `SpriteData.luau` (2500 lines); live path uses pooled GUI `Frame` pixel fallback in `SpriteFactory.luau`; forced-fallback Studio check passed 2026-12-25.
- **Foundation:** Rojo 7.8.1 build reproducible; Lune 0.11.2 test suite green; no Datastores/uploaded assets; avatars disabled; server-authoritative remotes with phase guards.

## 4. Audit — gap report vs the six references (build 2026-12-27 Session 4, 511,597 B)

| Screen / asset | Reference | Current state (new build) | Status |
|---|---|---|---|
| Main menu | Ref 5 top-left, Ref 6 logo | Bright stadium/field backdrop under blue sky, blue "BALL" + yellow→orange "HUNT" pixel wordmark with ball + blue/red paw marks, tagline, big Blue/Red cats, orange Play pill, orange accent Settings/Profile, watermark and PlayerList removed. Backdrop is still a distant stadium with small trees rather than the lush blossom foreground of Ref 6 | **PASS (close)** |
| Settings / Profile panels | Ref 5/6 UI style | Clean navy panels over hidden menu, Back button clear; Settings rows (Sound, Camera speed) and compact Profile (faces, 3mk_Infinity, stats, note) visible | **PASS (layout); toggles not click-tested** |
| Waiting lobby | Ref 5 top-right | Open pastel plaza, richer cherry-blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, waiting-players pill 1/10 + caption, local cat with ring; top-right Roblox overlay removed | **PASS (close)** |
| Mode select / hall | Ref 5 bottom-left | Navy "Select Match Mode" trophy header, five brighter bordered cards with cat faces/counts/themed subtitles, JOIN/LEAVE states, red Back; no overlapping 3D signage. Hall background is minimal navy stripes rather than a windowed neon hall | **PASS (overlay) / PARTIAL (hall backdrop)** |
| Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | Saturated green checker pitch, white lines, goals/nets, six-tier blue stands with crowd, trees, blue paw banners on white poles, tall floodlights, clouds, blue sky; closer camera (15.5) showing local cat and goal-to-goal action; perimeter fence / blossom density still lighter than Ref 3 | **PARTIAL — improved** |
| Blue/Red cats, ball, animations | Ref 1, Ref 4 | Pixel-art cats with scarf/muzzle/outline, big eyes, open mouths; larger billboards (~4.6×5.5 studs cat, ~4.0×3.4 ball); front/back rows, Idle/Run/Kick/Pass/Celebrate, ball frames, icons (paw, ball, cat faces, trophy, gear, profile); now visible in menu, cards and HUD. Full animation-row evidence and reference-perfect palette remain open | **PARTIAL — improved** |
| Effects | Ref 1, Ref 4, §15 | Confetti, floating labels, star bursts (`Effects:starBurst`), built-in sounds, countdown ticks, synced celebrate; swirl trails behind carriers not seen; audio audibility unverified | **PARTIAL** |
| In-match scoreboard / timer | Ref 5, §15 | Split blue/red pill with faces + "Blue"/"Red", centred "0 - 0" dash in a navy score pill, possession pips, separate centred navy timer capsule below (`mm:ss`, mode label hidden, ~27 px text) | **PASS** |
| PASS / KICK / joystick | Ref 5, §15 | Darker teal circular buttons with inner rim, paw Pass left, larger rugby-ball Kick right, SPACE/E captions hidden in touch mode; joystick code exists but not runtime-observed | **PASS (desktop) / UNVERIFIED (touch)** |
| Goal celebration & kickoff reset (§15) | Page 16 preview | Yellow/orange "GOAL!" with blue streak fan, flanking navy paw chips, top-right navy "Goal! / Red Scored!" toast, cyan "3s" clock capsule + "No one can reach the ball!" caption, confetti, score update; shield ring around centre ball renders bright white dashed segments (dome skin not visibly cyan) — main remaining visual mismatch vs p.16 | **PASS (close) — shield colour gap** |
| Result screen | Ref 4/5 UI style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red faces, score, mode/reason, "Replay or return to lobby - auto in Ns", padded green REPLAY + blue BACK TO LOBBY; Replay click verified; auto-return observed; Back click not clicked; preview `p7` still Session 3 capture | **PASS (Replay verified; Back click unverified)** |
| Mobile layouts / portrait / tablet | Ref 5, §4–5 | Touch mode, joystick, PASS/KICK, safe-area logic, portrait branches exist in code; no runtime device test in new build | **PARTIAL / UNVERIFIED** |
| Hall 3D backdrop | Ref 5 bottom-left | Flat navy gradient/stripes behind the overlay; no window frames / neon strips architecture visible | **PARTIAL** |

## 5. Missing or weak items vs the brief

- **Back to Lobby click** not exercised in Studio yet (auto-return and Replay click are verified).
- **Settings toggles / Sound click** not individually clicked this session (panels opened + screenshotted).
- **Shield visual:** outer ring renders as bright white dashed segments; cyan glass dome not visibly obvious — refine or accept.
- **Visual fidelity close but refinable:** hall backdrop windows/neon, stadium perimeter fence/blossoms, catastrophe-free crowd styling, HUNT backdrop foreground, silhouette/effect swirl trails, cat expression set.
- **Mobile runtime proof:** joystick drag, PASS/KICK taps, camera drag, safe areas, portrait, tablet.
- **Multi-client proof:** Local Server M1–M7 not run.
- **Performance profiling** not run (3241 world instances now); audio audibility not verified.
- **Published build** not verified after the sprite fallback fix (owner republish needed).
- **Deferred by earlier decisions:** Shop button hidden, third Up touch button not built, session-only stats/settings (no DataStores), one match room at a time ("Stadium busy").

## 6. Bugs / known issues

See `KNOWN_ISSUES.md`: K-01 live place not verified; K-02 multi-client not run; K-03/K-04 mobile not run; K-05 visual gaps (shield ring/dome, hall backdrop, stadium perimeter, backdrop foreground, trails); K-06 Replay verified, Back to Lobby click not clicked; K-08 Settings/Profile panels opened/captured, toggles not clicked; K-09 audio; K-10 profiling (3241 instances); K-15 bot tuning (1v1 bot won 3–0 in ~33 s vs idle player); K-16 right-drag/E/Space not individually asserted; K-17 runtime edge cases; K-18 resolved (timer capsule widened to 128×36, TextSize 27); K-19 visual refinements; K-20 shield ring reads white / dome skin not visible.

## 7. Blockers

- **Publishing / live verification (Phase 10):** owner-only Roblox account (`DECISIONS.md` O-18). Cannot be done from the repo alone.
- **Runtime verification (Phases 5–9):** Local Server + Device emulation runs still pending.

## 8. Exact next steps (in order)

1. Owner response on `docs/previews/` (approve or list revisions); apply any revision, log in `PROGRESS_LOG.md`.
2. Studio Play Solo quick pass: click BACK TO LOBBY (confirm return to lobby), click Settings toggles / Sound, press Space/E and right-drag camera.
3. Optional: fix shield ring/dome colour (outer ring white dashed segments) and recapture `p4`/`p6`; recapture `p3_hall_queued.png` and `p7_result.png` on the current build.
4. Phase 5.5 / 9.1 Local Server multi-client M1–M7 (2 clients).
5. Phase 9.2 Device emulation D2–D4 (phone landscape match, portrait hall/HUD, tablet).
6. Phase 8 profiling P1 with numbers recorded.
7. Phase 10 owner private publish + live check U1–U3.
8. Optional Phase 4/6 refinement: hall backdrop, stadium perimeter, backdrop foreground, trails.

## 9. History (condensed)

- **2026-12-23:** Part I top-down delivery (59/59 checks, Play Solo evidence in `docs/media/`).
- **2026-12-24–26:** 3D redesign (Stages 1–9): 160×96 stadium, third-person camera, lobby/hall, EditableImage sprites + GUI pixel fallback (verified forced fallback 2026-12-25), hall header fix, touch input, 1v1–5v5 matchmaking.
- **2026-12-26 afternoon:** Goal Celebration & Kickoff Reset (§15) implemented, 115/115 Lune checks, Studio Play Solo goal sequence (`stage10_*.png`, commits `6912356`, `bacaaf6`).
- **2026-12-26 evening:** full UPDATED PDF re-read, independent verification of tests/build, visual gap audit, backups, docs rewritten (`7a22ce7`, `fb5835e`).
- **2026-12-27 Session 3:** visual upgrade + Replay + loading screen + HUD §15 rebuild committed (`71e66ef`); 115/115 tests, 502,890-byte build; Studio Play Solo flow verified; previews created.
- **2026-12-27 Session 4:** second fidelity pass (orange HUNT logo, orange buttons, brighter lighting/stadium/lobby, larger shield rebuild, darker teal buttons, GOAL! streaks/paw chips, compact panels), 115/115 tests, 511,597-byte build; Studio Play Solo: Replay click verified, Settings/Profile panels captured; previews refreshed; docs refreshed.
