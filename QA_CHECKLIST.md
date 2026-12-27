# BALL HUNT — QA Checklist

> Result words: **PASS / FAIL / PARTIAL / NOT RUN / BLOCKED**. Only checks actually run are marked PASS. Add a row for every check performed; cite the evidence file.
> Date of this sheet: **2026-12-27 (Session 4)**. Sheet owner: development session.
> Verified build: `build/BALL_HUNT.rbxlx` rebuilt from working tree by `scripts/build.ps1` = **511,597 bytes**, SHA-256 `77388DAF2478DAC686BC4BE44AEBBDAF0A3250D2AE17E1BE9DCC31767012552B` (branch `3d-redesign`). Earlier 502,890 / 463,265 / 463,188 / 543,270 builds are superseded (kept in `backups/` or Session 3 logs).

## 1. Automated checks — run 2026-12-27 (Session 4 final tree)

| # | Check | Command | Result | Evidence |
|---|---|---|---|---|
| A1 | Luau syntax compile of all `src` files | Lune `@lune/luau` compile loop | PASS | 27 files checked, 0 bad |
| A2 | Config invariants incl. goal reset values and reset spots outside the circle | `spec_config` | PASS | test output |
| A3 | Full goal reset sequence, duplicate-goal lock, clock freeze | `spec_goal_reset` (case 1) | PASS | test output |
| A4 | Both teams score, repeated goals, restart team alternates correctly | `spec_goal_reset` (case 2) | PASS | test output |
| A5 | 1v1–5v5 reset spacing and resume | `spec_goal_reset` (case 3) | PASS | test output |
| A6 | Teleported cat pushed out; pass/kick rejected during reset | `spec_goal_reset` + `spec_rules` | PASS | test output |
| A7 | Roster replace + late join during reset; no frozen/duplicated ball | `spec_goal_reset` (case 4) | PASS | test output |
| A8 | Match-ending goal skips reset | `spec_goal_reset` (case 5) | PASS | test output |
| A9 | Existing rules, kick, bots, matchmaking, sprites, animator, world | all specs | PASS | **115 passed, 0 failed** |
| A10 | Rojo place build from working tree | `scripts/build.ps1` | PASS | 511,597 bytes, SHA-256 `77388DAF2478DAC686BC4BE44AEBBDAF0A3250D2AE17E1BE9DCC31767012552B` |
| A11 | Backups kept | files in `backups/` | PASS | 3 `.rbxlx` (531,318 / 463,265 / 543,270 B) |

## 2. Visual fidelity vs the six references + §15 preview (Studio Play Solo, 2026-12-27 Session 4 build)

Previews archived in `docs/previews/` (see `docs/previews/README.md`).

| # | Screen / asset | Reference | Result | Evidence / remaining gap |
|---|---|---|---|---|
| V1 | Main menu | Ref 5 top-left, Ref 6 | PASS (close) | `p1_main_menu.png`: blue "BALL" + yellow→orange "HUNT" pixel logo + paws, tagline, big cats, orange Play, orange-accent Settings/Profile, bright stadium backdrop; watermark and PlayerList gone; backdrop foreground still sparser than Ref 6 |
| V1b | Settings / Profile panels | Ref 5/6 UI style | PASS layout | `p1b_settings.png` (Sound = On, Camera speed = Medium rows, Back), `p1c_profile.png` (faces, 3mk_Infinity, stats, note, Back no overlap); panels hide menu wash cleanly; toggle clicks not tested |
| V2 | Waiting lobby | Ref 5 top-right | PASS (close) | `p2_lobby.png`: richer pastel plaza, blossoms, paw banners, billboard, glowing PLAY portal, waiting pill 1/10 + caption, local cat |
| V3 | Mode select / hall | Ref 5 bottom-left | PASS overlay / PARTIAL backdrop | `p3_hall.png`: navy trophy header, 5 brighter bordered cards, counts, JOIN/LEAVE, red Back, no overlapping signage; 3D hall background is minimal navy stripes (no windows/neon architecture); queued state preview `p3_hall_queued.png` from Session 3 build (not recaptured) |
| V4 | Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | PARTIAL (improved) | `p4_match_hud.png`: saturated checker pitch, goals/nets, six-tier blue stands with crowd, trees, blue paw banners on white poles, tall floodlights, clouds/sky, closer camera; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| V5 | Cats & ball sprites | Ref 1, Ref 4 | PARTIAL (improved) | larger billboards (~4.6×5.5 stud cat, ~4.0×3.4 ball); cat faces/paw/ball/rugby icons visible in menu/cards/HUD; full animation-row evidence and red palette polish pending |
| V6 | Effects | Ref 1, Ref 4, §15 | PARTIAL | confetti, floating labels, star burst (`Effects:starBurst`), countdown ticks, sounds in code; carrier swirl trails not seen; audio audibility unverified |
| V7 | In-match scoreboard / timer | Ref 5, §15 | PASS | `p4_match_hud.png`: split blue/red pill, cat faces, Blue/Red names (TextScaled), centred 0 - 0 in navy score pill, possession pips, centred navy timer capsule `mm:ss` (128×36, mode hidden, 27 px). Observed `01:57` |
| V8 | PASS / KICK buttons & joystick | Ref 5, §15 | PASS desktop / UNVERIFIED touch | darker teal circular paw Pass (left) + larger rugby-ball Kick (right) with inner rim, SPACE/E captions; joystick code not runtime-exercised |
| V9 | Goal celebration & kickoff reset visuals | Page 16 §15 preview | PASS (close) — shield colour gap | `p6_goal_overlay.png`: yellow/orange GOAL! + blue streak fan, flanking navy paw chips, top-right navy "Goal! / Red Scored!" toast, cyan "3s" clock capsule + "No one can reach the ball!" caption, cyan ring/shield around centre ball (renders bright white dashed outer segments; dome skin not visibly cyan), confetti, score updates 0–1; toast/chip/caption clear of cat |
| V10 | Result screen | Ref 4/5 style, §4 step 6 | PASS (Replay click verified; Back click unverified) | result overlay observed on Session 4 build: "RED TEAM WINS!", faces, 0 : 3, "1v1 - First to 3 goals", auto-countdown (6 s), green REPLAY + blue BACK TO LOBBY; `p7_result.png` remains a Session 3 capture |
| V11 | BALL HUNT logo | Ref 6 | PASS (close) | blue "BALL" + yellow→orange "HUNT" pixel wordmark with ball and blue/red paws; backdrop foreground optional refinement |
| V12 | Brand/style coherence | all refs | PASS (close) | bright blue-sky/stadium menu, pastel lobby, navy hall overlay, vivid green stadium, teal/navy HUD |

## 3. Functional gap checks

| # | Check | Result | Evidence |
|---|---|---|---|
| F1 | Result screen offers Replay / Play Again | **PASS** (Replay click verified Session 4) | `Replay` button + remote + server handler (`MatchService.luau`); repeated Studio clicks produced successive `match started mode=1v1 players=1` lines (14:14:02 / 14:14:33 / 14:15:01 UTC) after `match ended mode=1v1` |
| F2 | Visible loading feedback while remotes/state load | PASS (code + seen earlier) | `BallHuntLoading` navy screen with animated "Loading…" until first State |
| F3 | All five modes selectable and playable end-to-end in Studio | PARTIAL | cards visible; 1v1 bot matches run; 2v2–5v5 unit-tested only |
| F4 | Mode selection on mobile portrait | NOT RUN | — |
| F5 | Player leaving / rejoining / respawn during match and reset (runtime) | NOT RUN (unit A7 PASS only) | — |
| F6 | No duplicate scoring / early ball interaction in live multi-client | NOT RUN (unit A3/A6 PASS only) | — |
| F7 | Settings / Profile panels functional on rebuilt menu | PARTIAL — panels open/close + layout PASS (`p1b`, `p1c`); toggle clicks NOT RUN | — |
| F8 | Audio audible on PC/mobile | NOT VERIFIED | code creates built-in sounds; not listened to |
| F9 | Back to Lobby button click returns to lobby | NOT RUN (auto-return observed) | — |

## 4. Studio Play Solo — PC (2026-12-27 Session 4, build 511,597 B)

Log: `0.751.0.7511605_20261227T141902Z_Studio_288B2_last.log` (and follow-up Studio launches same session) — `[BallHunt] server ready (v0.2.0) - 3241 world instances`, `client ready`, `match started mode=1v1 players=1` / `match ended mode=1v1`, no game script errors (only Roblox built-in HttpTrace/DAP noise).

| # | Check | Result | Evidence |
|---|---|---|---|
| S1 | Place opens, server and client ready, no game script errors | PASS | log above |
| S2 | Main menu → Play → lobby → PLAY portal → hall | PASS | `p1_main_menu.png`, `p2_lobby.png`, `p3_hall.png` |
| S3 | Hall cards + queued state (1v1 highlights, bots fill 8s, LEAVE QUEUE) | PASS (Session 4 queue join observed; queued screenshot from Session 3) | `p3_hall_queued.png` |
| S4 | Match starts from queue, stadium + third-person camera + split scoreboard + timer capsule + Pass/Kick buttons | PASS | `p4_match_hud.png` |
| S5 | Goal celebration overlay (GOAL!, streaks, paw chips, toast, 3s clock chip, caption, shield, confetti, score update) | PASS (shield colour gap) | `p6_goal_overlay.png` |
| S6 | Result overlay renders correctly incl. button padding (Replay / Back to Lobby) | PASS | result overlay observed; `p7_result.png` Session 3 capture |
| S7 | Result auto-return to lobby | PASS (Session 3; 6 s countdown now set) | earlier lobby capture |
| S8 | Replay button click starts a fresh rematch | **PASS (2026-12-27 Session 4)** | server log `match started mode=1v1 players=1` ×3 after Replay clicks (14:14:02, 14:14:33, 14:15:01 UTC) |
| S9 | Back to Lobby button click returns to lobby | NOT RUN | auto-return only |
| S10 | Settings / Profile panels on rebuilt menu | PASS open/close + layout (`p1b_settings.png`, `p1c_profile.png`); toggle clicks NOT RUN | — |
| S11 | Right-drag camera orbit, Space pass, E kick, WASD exercised individually | PARTIAL — W movement + camera framing seen; drag/Space/E not asserted | — |
| S12 | Forced pixel fallback (published-place condition) | PASS earlier (2026-12-25, older build) | `docs/media/fallback_pixels_studio.png`; re-check after republish |
| S13 | Timer capsule legibility at 1366×768 | PASS (Session 4) | `p4_match_hud.png`: 128×36 capsule, 27 px digits `01:57`, centred |
| S14 | Name tags only shown in lobby, hidden in match | PASS (code + captures) | `p4_match_hud.png`, `p6_goal_overlay.png` show no floating player tags |

## 5. Multi-client (Studio Test → Local Server) — NOT RUN

| # | Check | Result |
|---|---|---|
| M1 | 2 clients see each other in lobby and hall | NOT RUN |
| M2 | Both queue 1v1 → match starts, both in match, teams balanced | NOT RUN |
| M3 | Goal by Blue: both clients see GOAL!, same `3s→2s→1s` countdown, shield, score 1, teams reset, resume at the same time | NOT RUN |
| M4 | Both teams score in turn; repeated goals; score limit ends match; 2v2–5v5 queues | NOT RUN |
| M5 | Disconnect during KickoffReset: remaining player keeps playing, bot takes the cat, reset finishes | NOT RUN |
| M6 | Late join during reset stays outside the shield | NOT RUN |
| M7 | Replay / result: both return to lobby or replay cleanly | NOT RUN |

## 6. Device / mobile — NOT RUN (except one earlier lobby screenshot)

| # | Check | Result |
|---|---|---|
| D1 | Phone landscape lobby (iPhone 17 Pro emulation) | PASS earlier build — `docs/media/stage3_9/stage9_iphone17pro_lobby.png` |
| D2 | Phone landscape match: joystick drag, KICK/PASS taps, camera drag, HUD not overlapping | NOT RUN |
| D3 | Phone portrait hall list layout and match HUD | NOT RUN |
| D4 | Tablet / 4:3 layouts | NOT RUN |
| D5 | Real phone via published private build | BLOCKED — after U1 |

## 7. Performance — NOT RUN (no claim made)

| # | Check | Result |
|---|---|---|
| P1 | Full-match profiling in Studio (frame time, memory, network) PC + emulated phone | NOT RUN |
| P2 | Parts/effects budget reviewed in code | PASS (code review: shield = non-colliding parts; confetti pooled; 20 Hz sync; 3241 world instances now built at startup) |
| P3 | No per-frame server world searches | PASS (code review) |
| P4 | Profile after visual rebuild (Phase 8) | NOT RUN |

## 8. Publishing

| # | Check | Result |
|---|---|---|
| U1 | Publish a private/test version | BLOCKED — owner account only (O-18) |
| U2 | Join live place via Roblox client; pixel cat under "YOU" (no "B" square) | BLOCKED — after U1 |
| U3 | Live match: movement, pass, kick, steal, goal celebration + kickoff reset | BLOCKED — after U1 |
| U4 | Rollback / backups kept | PASS — `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B); tags `backup-pre-reference-upgrade-20261226`, `backup-pre-goal-reset` |

## 9. Release decision

**Not ready for public release.** Core flow, visuals (second fidelity pass), tests and Replay click pass single-client Play Solo (2026-12-27 Session 4), but Back to Lobby click, Settings toggles, multi-client (M1–M7), mobile (D2–D5), profiling (P1) and published checks (U1–U3) are NOT RUN / BLOCKED; visual refinements remain (shield ring colour, hall backdrop, stadium perimeter, backdrop foreground). Do not mark complete until these pass or the owner explicitly accepts them. Keep `backups/`.
