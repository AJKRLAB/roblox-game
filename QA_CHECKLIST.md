# BALL HUNT — QA Checklist

> Result words: **PASS / FAIL / PARTIAL / NOT RUN / BLOCKED**. Only checks actually run are marked PASS. Add a row for every check performed; cite the evidence file.
> Date of this sheet: **2026-12-27 (Session 3)**. Sheet owner: development session.
> Verified build: `build/BALL_HUNT.rbxlx` rebuilt from working tree by `scripts/build.ps1` = **502,890 bytes**, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E` (branch `3d-redesign`). Earlier 463,265 / 463,188 / 543,270 builds are superseded (kept in `backups/`).

## 1. Automated checks — run 2026-12-27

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
| A10 | Rojo place build from working tree | `scripts/build.ps1` | PASS | 502,890 bytes, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E` |
| A11 | Backups kept | files in `backups/` | PASS | 3 `.rbxlx` (531,318 / 463,265 / 543,270 B) |

## 2. Visual fidelity vs the six references + §15 preview (Studio Play Solo, 2026-12-27 build)

Previews archived in `docs/previews/` (see `docs/previews/README.md`).

| # | Screen / asset | Reference | Result | Evidence / remaining gap |
|---|---|---|---|---|
| V1 | Main menu | Ref 5 top-left, Ref 6 | PASS (close) | `p1_main_menu.png`: pixel logo + paws, tagline, big cats, green Play, navy Settings/Profile, bright stadium backdrop; watermark and PlayerList gone. HUNT is cream rather than orange/yellow; backdrop trees smaller than Ref 6 |
| V2 | Waiting lobby | Ref 5 top-right | PASS (close) | `p2_lobby.png`: pastel plaza, blossoms, paw banners, billboard, glowing PLAY portal, waiting pill 1/10 + caption, local cat |
| V3 | Mode select / hall | Ref 5 bottom-left | PASS overlay / PARTIAL backdrop | `p3_hall.png`, `p3_hall_queued.png`: navy trophy header, 5 bordered cards, counts, JOIN/LEAVE, red Back, no overlapping signage; 3D hall background is minimal navy stripes (no windows/neon architecture) |
| V4 | Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | PARTIAL (improved) | `p4_match_hud.png`, `p6_goal_overlay.png`: bright checker pitch, goals/nets, stands, trees, sky, closer camera; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| V5 | Cats & ball sprites | Ref 1, Ref 4 | PARTIAL (improved) | cat faces/paw/ball/rugby icons visible in menu/cards/HUD; full animation-row evidence and red palette polish pending |
| V6 | Effects | Ref 1, Ref 4, §15 | PARTIAL | confetti, floating labels, star burst (`Effects:starBurst`), countdown ticks, sounds in code; carrier swirl trails not seen; audio audibility unverified |
| V7 | In-match scoreboard / timer | Ref 5, §15 | PASS | `p4_match_hud.png`: split blue/red pill, cat faces, Blue/Red names, centred 0 - 0, possession pips on top edge, separate navy timer capsule "1v1 2:00" under the pill. Timer text small but legible at 1366×768 |
| V8 | PASS / KICK buttons & joystick | Ref 5, §15 | PASS desktop / UNVERIFIED touch | teal circular paw Pass (left) + larger rugby-ball Kick (right), SPACE/E captions; joystick code not runtime-exercised |
| V9 | Goal celebration & kickoff reset visuals | Page 16 §15 preview | PASS (close) | `p6_goal_overlay.png`: gold GOAL! (blocky burst removed), top-right navy "Goal! / Red Scored!" toast fully visible, cyan "3s" capsule + "No one can reach the ball!" clear of cat, cyan ring/shield around centre ball, confetti, score updates 0–1 / 0–2 |
| V10 | Result screen | Ref 4/5 style, §4 step 6 | PASS (Replay click unverified) | `p7_result.png`: "RED TEAM WINS!", faces, 0 : 3, mode/reason, padded green REPLAY + blue BACK TO LOBBY, auto-countdown; auto-return to lobby observed |
| V11 | BALL HUNT logo | Ref 6 | PASS (close) | blue "BALL" + cream "HUNT" pixel wordmark with ball and blue/red paws; orange/yellow HUNT tone optional refinement |
| V12 | Brand/style coherence | all refs | PASS (close) | bright blue-sky/stadium menu, pastel lobby, navy hall overlay, bright green stadium, teal/navy HUD |

## 3. Functional gap checks

| # | Check | Result | Evidence |
|---|---|---|---|
| F1 | Result screen offers Replay / Play Again | PASS UI / PARTIAL runtime | Replay button + `Replay` remote + server handler implemented (`MatchService.luau` ~665, validates `inMatch` and `m.overAt`); button seen in `p7_result.png`; click not yet exercised in Studio (automation interrupted) |
| F2 | Visible loading feedback while remotes/state load | PASS (code + seen earlier) | `BallHuntLoading` navy screen with animated "Loading…" until first State |
| F3 | All five modes selectable and playable end-to-end in Studio | PARTIAL | cards visible in `p3_hall.png`; 1v1 bot matches run (4 in latest log); 2v2–5v5 unit-tested only |
| F4 | Mode selection on mobile portrait | NOT RUN | — |
| F5 | Player leaving / rejoining / respawn during match and reset (runtime) | NOT RUN (unit A7 PASS only) | — |
| F6 | No duplicate scoring / early ball interaction in live multi-client | NOT RUN (unit A3/A6 PASS only) | — |
| F7 | Settings / Profile panels functional on rebuilt menu | NOT RUN (code present, not re-opened this session) | — |
| F8 | Audio audible on PC/mobile | NOT VERIFIED | code creates built-in sounds; not listened to |

## 4. Studio Play Solo — PC (2026-12-27, build 502,890 B)

Log: `0.751.0.7511605_20261227T005244Z_Studio_7E0C8_last.log` — `[BallHunt] server ready (v0.2.0) - 2729 world instances`, `client ready`, 4× `match started mode=1v1 players=1` / `match ended mode=1v1`, no game script errors (only Roblox built-in HttpTrace/DAP noise).

| # | Check | Result | Evidence |
|---|---|---|---|
| S1 | Place opens, server and client ready, no game script errors | PASS | log above |
| S2 | Main menu → Play → lobby → PLAY portal → hall | PASS | `p1_main_menu.png`, `p2_lobby.png`, `p3_hall.png` |
| S3 | Hall cards + queued state (1v1 highlights, bots fill 8s, LEAVE QUEUE, others IN ANOTHER QUEUE) | PASS | `p3_hall_queued.png` |
| S4 | Match starts from queue, stadium + third-person camera + split scoreboard + separate timer + Pass/Kick icons | PASS | `p4_match_hud.png`, q006–q016 frames |
| S5 | Goal celebration overlay (GOAL!, toast, 3s chip, caption, shield, confetti, score update) | PASS | `p6_goal_overlay.png` (q020), q044 (0–2) |
| S6 | Result overlay renders correctly incl. button padding (Replay / Back to Lobby) | PASS | `p7_result.png` (q070) |
| S7 | Result auto-return to lobby | PASS | lobby re-observed (`r5.png`) |
| S8 | Replay button click starts a fresh rematch | NOT RUN — automation interrupted | handler + button only |
| S9 | Back to Lobby button click returns to lobby | NOT RUN | auto-return only |
| S10 | Settings / Profile panels on rebuilt menu | NOT RUN | — |
| S11 | Right-drag camera orbit, Space pass, E kick, WASD exercised individually | PARTIAL — W movement + camera follow seen; drag/Space/E not asserted | — |
| S12 | Forced pixel fallback (published-place condition) | PASS earlier (2026-12-25, older build) | `docs/media/fallback_pixels_studio.png`; re-check after republish |
| S13 | Timer capsule legibility at 1366×768 | OBSERVED OK (small) | `p4_match_hud.png` |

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
| P2 | Parts/effects budget reviewed in code | PASS (code review: shield = 3 non-colliding parts; confetti pooled; 20 Hz sync; 2729 world instances now built at startup) |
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

**Not ready for public release.** Core flow, visuals and tests pass single-client Play Solo (2026-12-27), but Replay/Back clicks, Settings/Profile, multi-client (M1–M7), mobile (D2–D5), profiling (P1) and published checks (U1–U3) are NOT RUN / BLOCKED; visual refinements remain. Do not mark complete until these pass or the owner explicitly accepts them. Keep `backups/`.
