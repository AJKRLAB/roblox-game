# BALL HUNT — QA Checklist

> Result words: **PASS / FAIL / PARTIAL / NOT RUN / BLOCKED**. Only checks actually run are marked PASS. Add a row for every check performed; cite the evidence file.
> Date of this sheet: **2027-01-01 (Session 5 — 2026-12-28 edits finished)**. Sheet owner: development session.
> Verified build: `build/BALL_HUNT.rbxlx` rebuilt from working tree by `scripts/build.ps1` = **516,415 bytes**, SHA-256 `8A30EED54FD44F2EABA43579EB12CC26F5C63F006CFE4E978A28550E5ECD9BB4` (branch `3d-redesign`). Earlier 511,597 / 502,890 / 463,265 / 463,188 / 543,270 builds are superseded (kept in `backups/` or earlier session records).

## 1. Automated checks — run 2027-01-01 (Session 5 final tree)

| # | Check | Command | Result | Evidence |
|---|---|---|---|---|
| A1 | Luau syntax compile of all source files (`src` + `viewer`) | Lune `@lune/luau` compile loop | PASS | 29/29 files checked, 0 bad |
| A2 | Config invariants incl. goal reset values and reset spots outside the circle | `spec_config` | PASS | test output |
| A3 | Full goal reset sequence, duplicate-goal lock, clock freeze | `spec_goal_reset` (case 1) | PASS | test output |
| A4 | Both teams score, repeated goals, restart team alternates correctly | `spec_goal_reset` (case 2) | PASS | test output |
| A5 | 1v1–5v5 reset spacing and resume | `spec_goal_reset` (case 3) | PASS | test output |
| A6 | Teleported cat pushed out; pass/kick rejected during reset | `spec_goal_reset` + `spec_rules` | PASS | test output |
| A7 | Roster replace + late join during reset; no frozen/duplicated ball | `spec_goal_reset` (case 4) | PASS | test output |
| A8 | Match-ending goal skips reset | `spec_goal_reset` (case 5) | PASS | test output |
| A9 | Existing rules, kick, bots, matchmaking, sprites, animator, world | all specs | PASS | **144 passed, 0 failed** |
| A10 | Roblox `Enum.<Type>.<Item>` allow-list check over all source files | `tests/run.luau` enum check | PASS | 29/29 files clean (caught invalid `Enum.Material.Smooth`, fixed to `SmoothPlastic`) |
| A11 | Rojo place build from working tree | `scripts/build.ps1` | PASS | 516,415 bytes, SHA-256 `8A30EED54FD44F2EABA43579EB12CC26F5C63F006CFE4E978A28550E5ECD9BB4` |
| A12 | Backups kept | files in `backups/` | PASS | 3 `.rbxlx` (531,318 / 463,265 / 543,270 B) |

## 2. Visual fidelity vs the six references + §15 preview (Studio Play Solo, Session 5 final build)

Previews archived in `docs/previews/` (see `docs/previews/README.md`) — all 9 refreshed on the Session 5 final build (2027-01-01).

| # | Screen / asset | Reference | Result | Evidence / remaining gap |
|---|---|---|---|---|
| V1 | Main menu | Ref 5 top-left, Ref 6 | PASS (close) | `p1_main_menu.png`: blue "BALL" + yellow→orange "HUNT" pixel logo + paws, tagline, big cats **fully visible (paws included)**, green Play, blue Settings/Profile, bright stadium backdrop; watermark and PlayerList gone; backdrop foreground still sparser than Ref 6 |
| V1b | Settings / Profile panels | Ref 5/6 UI style | PASS | `p1b_settings.png` (Sound On, Camera speed Medium, Back), `p1c_profile.png` (faces, 3mk_Infinity, stats, note, Back no overlap); Sound and Camera toggles clicked and labels changed (see S10) |
| V2 | Waiting lobby | Ref 5 top-right | PASS (close) | `p2_lobby.png`: richer pastel plaza, blossoms, paw banners, billboard, glowing PLAY portal, waiting pill 1/10 + caption, local cat with inlay ring, **5 ambient blue/red cats** |
| V3 | Mode select / hall | Ref 5 bottom-left | PASS overlay / PARTIAL backdrop | `p3_hall.png`: navy trophy header, 5 **royal-blue cyan-edged** cards, counts, JOIN/LEAVE, red Back, no overlapping signage; brighter hall frames/windows behind; 3D hall still flatter than Ref 5; queued state `p3_hall_queued.png` fresh |
| V4 | Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | PARTIAL (improved) | `p4_match_hud.png`: saturated checker pitch, smooth centre circle, goals/nets, six-tier blue stands with crowd, trees, blue paw banners on white poles, tall floodlights, clouds/sky, closer camera; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| V5 | Cats & ball sprites | Ref 1, Ref 4 | PARTIAL (improved) | larger billboards (~4.6×5.5 stud cat, ~4.0×3.4 ball); cat faces/paw/ball/rugby icons visible in menu/cards/HUD/lobby; full animation-row evidence and palette polish pending; custom skins sheet not implemented |
| V6 | Effects | Ref 1, Ref 4, §15 | PARTIAL | confetti, floating labels, star burst (`Effects:starBurst`), countdown ticks, sounds in code; carrier swirl trails not seen; audio audibility unverified |
| V7 | In-match scoreboard / timer | Ref 5, §15 | PASS | `p4_match_hud.png`: split blue/red pill, cat faces, Blue/Red names, centred 0 - 0 in navy score pill, possession pips, centred navy timer capsule `mm:ss` (128×28, mode hidden, TextSize 24), fully visible; observed `01:57` |
| V8 | PASS / KICK buttons & joystick | Ref 5, §15 | PASS desktop visuals / UNVERIFIED input + touch | darker teal circular paw Pass (left) + larger rugby-ball Kick (right) with inner rim, SPACE/E captions; input not individually asserted; joystick code not runtime-exercised |
| V9 | Goal celebration & kickoff reset visuals | Page 16 §15 preview | PASS (close) | `p6_goal_overlay.png`: yellow/orange GOAL! + blue streak fan, flanking navy paw chips, top-right navy "Goal! / Red Scored!" toast, timer `01:55` no longer covered, **cyan outer ring + flattened translucent cyan dome** around centre ball, cyan "1s" clock chip + "No one can reach the ball!" caption, confetti, score updates 0–1; glass dome still subtle against bright pitch |
| V10 | Result screen | Ref 4/5 style, §4 step 6 | PASS | `p7_result.png`: "RED TEAM WINS!", faces, 0 : 3, "1v1 - First to 3 goals", countdown, green REPLAY + blue BACK TO LOBBY; **Back to Lobby click verified** (S9); Replay click verified Session 4 |
| V11 | BALL HUNT logo | Ref 6 | PASS (close) | blue "BALL" + yellow→orange "HUNT" pixel wordmark with ball and blue/red paws; backdrop foreground optional refinement |
| V12 | Brand/style coherence | all refs | PASS (close) | bright blue-sky/stadium menu, pastel lobby with ambient cats, brighter navy/blue hall + royal-blue cards, vivid green stadium, teal/navy HUD, cyan shield |

## 3. Functional gap checks

| # | Check | Result | Evidence |
|---|---|---|---|
| F1 | Result screen offers Replay / Play Again | **PASS** (Replay click verified Session 4) | `Replay` button + remote + server handler (`MatchService.luau`); repeated Studio clicks produced successive `match started mode=1v1 players=1` lines (14:14:02 / 14:14:33 / 14:15:01 UTC) after `match ended mode=1v1` |
| F2 | Visible loading feedback while remotes/state load | PASS (code + seen earlier) | `BallHuntLoading` navy screen with animated "Loading…" until first State |
| F3 | All five modes selectable and playable end-to-end in Studio | PARTIAL | cards visible; 1v1 bot matches run; 2v2–5v5 unit-tested only |
| F4 | Mode selection on mobile portrait | NOT RUN | — |
| F5 | Player leaving / rejoining / respawn during match and reset (runtime) | NOT RUN (unit A7 PASS only) | — |
| F6 | No duplicate scoring / early ball interaction in live multi-client | NOT RUN (unit A3/A6 PASS only) | — |
| F7 | Settings / Profile panels functional on rebuilt menu | **PASS** (Session 5) | panels open/close + Back; Sound toggle On→Off (`docs/media/session5_settings_sound_off.png`); Camera speed Medium→High (`docs/media/session5_settings_camera_high.png`) |
| F8 | Audio audible on PC/mobile | NOT VERIFIED | code creates built-in sounds; not listened to |
| F9 | Back to Lobby button click returns to lobby | **PASS** (Session 5) | result frame "auto in 6s" → click BACK TO LOBBY → lobby in 1.4 s (`docs/media/session5_back_to_lobby_before.png`, `session5_back_to_lobby_after.png`) |

## 4. Studio Play Solo — PC (Session 5 final build 516,415 B; 2027-01-01)

Log: `0.751.0.7511608_20270101T194342Z_Studio_D0601_last.log` (Studio 0.751.0.7511608, PC, 896×463 viewport) — `[BallHunt] server ready (v0.2.0) - 3249 world instances`, `client ready`, `match started mode=1v1 players=1` / `match ended mode=1v1` ×4, no game script errors (only Roblox Studio startup/HttpTrace noise).

| # | Check | Result | Evidence |
|---|---|---|---|
| S1 | Place opens, server and client ready, no game script errors | PASS | log above |
| S2 | Main menu → Play → lobby → PLAY portal → hall | PASS | `p1_main_menu.png`, `p2_lobby.png`, `p3_hall.png` |
| S3 | Hall cards + queued state (1v1 highlights, bots fill, LEAVE QUEUE) | PASS (Session 5 fresh capture) | `p3_hall_queued.png` (1/2, "bots fill in 4s [BOT]", red LEAVE QUEUE) |
| S4 | Match starts from queue, stadium + third-person camera + split scoreboard + timer capsule + Pass/Kick buttons | PASS | `p4_match_hud.png` (Blue 0 - 0 Red, `01:57`) |
| S5 | Goal celebration overlay (GOAL!, streaks, paw chips, toast, clock chip, caption, cyan shield ring/dome, confetti, score update) | PASS (Session 5) | `p6_goal_overlay.png` (`01:55`, 0–1, 1s chip) |
| S6 | Result overlay renders correctly incl. button padding (Replay / Back to Lobby) | PASS (Session 5 fresh capture) | `p7_result.png`; `session5_back_to_lobby_before.png` |
| S7 | Result auto-return to lobby | PASS (observed Session 5; also Session 3/4) | auto-return observed in burst frames and live runs |
| S8 | Replay button click starts a fresh rematch | PASS (Session 4; not re-clicked Session 5) | server log `match started mode=1v1 players=1` ×3 after Replay clicks (14:14:02, 14:14:33, 14:15:01 UTC, 2026-12-27) |
| S9 | Back to Lobby button click returns to lobby | **PASS (Session 5)** | `docs/media/session5_back_to_lobby_before.png` → `_after.png` |
| S10 | Settings / Profile panels + toggle clicks | **PASS (Session 5)** | `p1b_settings.png`, `p1c_profile.png`; Sound On→Off, Camera speed Medium→High; Back returns to menu |
| S11 | Right-drag camera orbit, Space pass, E kick, WASD exercised individually | **PARTIAL** — W movement observed (lobby walk + match chase); E/Space key presses sent without isolated visual assertion; right-drag attempt in lobby produced no observed camera change | — (K-16 OPEN) |
| S12 | Forced pixel fallback (published-place condition) | PASS earlier (2026-12-25, older build) | `docs/media/fallback_pixels_studio.png`; re-check after republish |
| S13 | Timer capsule legibility + not covered by GOAL! banner | PASS (Session 5) | `p4_match_hud.png` `01:57`; `p6_goal_overlay.png` `01:55` visible above banner |
| S14 | Name tags only shown in lobby, hidden in match | PASS (code + captures) | `p4_match_hud.png`, `p6_goal_overlay.png` show no floating player tags; `p2_lobby.png` shows YOU tag |
| S15 | Reset-shot camera frames centre ball/dome during celebration/reset | PASS (observed in `p6_goal_overlay.png` vs `p4_match_hud.png`) | p.16-style wide framing on centre during goal |
| S16 | Ambient lobby cats drift only in lobby | PASS (seen in `p2_lobby.png`; none in hall/match captures) | `p2_lobby.png` |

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
| P2 | Parts/effects budget reviewed in code | PASS (code review: shield = non-colliding parts; confetti pooled; 20 Hz sync; 3249 world instances now built at startup) |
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

**Not ready for public release.** Core flow, visuals (Session 5 §15/menu/hall/lobby pass), tests (144), Back to Lobby click, Settings toggles and Replay click pass single-client Play Solo (2027-01-01 Session 5), but individual PC camera/pass/kick inputs, multi-client (M1–M7), mobile (D2–D5), profiling (P1) and published checks (U1–U3) are NOT RUN / BLOCKED; visual refinements remain (stadium perimeter, hall backdrop, menu backdrop foreground, trails). Do not mark complete until these pass or the owner explicitly accepts them. Keep `backups/`.
