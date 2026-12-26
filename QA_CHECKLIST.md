# BALL HUNT — QA Checklist

> Result words: PASS / FAIL / PARTIAL / NOT RUN / BLOCKED. Only checks that were actually run are marked PASS. Date of this sheet: 2026-12-26. Build: `build/BALL_HUNT.rbxlx`, 463,188 bytes, SHA-256 `9322bc24…c9b717393`.

## 1. Automated checks

| # | Check | Command | Result | Evidence |
| --- | --- | --- | --- | --- |
| A1 | Luau syntax compile of all `src` + `viewer/src` files | `./tools/bin/lune.exe run tests/run` | PASS | 26 compile lines in test output |
| A2 | Config invariants incl. goal reset values and reset spots outside the circle | `spec_config` | PASS | test log |
| A3 | Full goal reset sequence, duplicate-goal lock, clock freeze | `spec_goal_reset` | PASS | test log |
| A4 | Both teams score, repeated goals, restart team alternates correctly | `spec_goal_reset` | PASS | test log |
| A5 | 1v1, 2v2, 3v3, 4v4, 5v5 reset spacing (≥ shield + 0.4, pairwise ≥ 2 studs) and resume | `spec_goal_reset` | PASS | test log |
| A6 | Teleported cat is pushed out; pass/kick rejected during reset | `spec_goal_reset` | PASS | test log |
| A7 | Roster replace + late join during reset; no frozen/duplicated ball | `spec_goal_reset` | PASS | test log |
| A8 | Match-ending goal skips reset | `spec_goal_reset` | PASS | test log |
| A9 | Existing rules, kick, bots, matchmaking, sprites, animator, world | all specs | PASS | **115 passed, 0 failed** |
| A10 | Rojo place build | `./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx` | PASS | 463,188 bytes |

## 2. Studio Play Solo — PC window (1280×697)

| # | Check | Result | Evidence |
| --- | --- | --- | --- |
| S1 | Place opens, server and client ready, no game script errors | PASS (2026-12-26, earlier build; log checked) | `0.751.0.7511605_20261226T114435Z_Studio_9F65E_last.log` |
| S2 | Main menu → Play → lobby → PLAY portal → hall | PASS | `stage3_menu.png`, `stage4_lobby.png`, `stage6_lobby_pad.png`, `stage5_hall_after_header_fix.png` |
| S3 | Hall header below Roblox top bar; no "YOU" tag over cards | PASS | `stage5_hall_after_header_fix.png` |
| S4 | 1v1–5v5 mode cards and JOIN QUEUE visible | PASS | `stage5_hall_after_header_fix.png` |
| S5 | Match starts from queue (1v1 bots), stadium, third-person camera, scoreboard, KICK/PASS | PASS | `stage7_match.png` (earlier build) |
| S6 | Goal Celebration overlay (GOAL!, team text) and KickoffReset (3s→2s→1s, caption, cyan shield, ball at centre, cats outside circle) in the 463,265-byte build | PASS — log `0.751.0.7511605_20261226T130938Z_Studio_0798D_last.log`, no game script errors | `docs/media/stage3_9/stage10_goal_celebration.png`, `stage10_goal_reset_preview.png`, `stage10_goal_reset_countdown_1s.png`, `stage10_reset_resumed.png` |
| S7 | Result overlay → lobby return in the NEW build | PARTIAL — result overlay seen in the first run on the 463,188-byte build (score 0–3, returning countdown); lobby return was seen earlier in the session; not re-captured in the final 463,265-byte build | `docs/media/act_result*.png` (older run) |
| S8 | Forced pixel fallback (published-place condition) | PASS (2026-12-25, earlier build) | `docs/media/fallback_pixels_studio.png` |

## 3. Multi-client (Studio Test → Local Server)

| # | Check | Result |
| --- | --- | --- |
| M1 | 2 clients see each other in lobby and hall | NOT RUN |
| M2 | Both queue 1v1 → match starts, both in match, teams balanced | NOT RUN |
| M3 | Goal by Blue: both clients see GOAL!, same `3s→2s→1s` countdown, shield, score 1, teams reset, resume at the same time | NOT RUN |
| M4 | Both teams score in turn; repeated goals; score limit ends match | NOT RUN |
| M5 | Disconnect during KickoffReset: remaining player keeps playing, bot takes the cat, reset finishes | NOT RUN |
| M6 | Late join during reset stays outside the shield | NOT RUN |
| M7 | Replay/result: both return to lobby | NOT RUN |

## 4. Device / mobile

| # | Check | Result |
| --- | --- | --- |
| D1 | Phone landscape lobby (iPhone 17 Pro emulation) | PASS (earlier build) — `stage9_iphone17pro_lobby.png` |
| D2 | Phone landscape match: joystick drag, KICK/PASS taps, camera drag, HUD not overlapping | NOT RUN |
| D3 | Phone portrait hall list layout and match HUD | NOT RUN |
| D4 | Tablet / 4:3 layouts | NOT RUN |
| D5 | Real phone | NOT RUN |

## 5. Performance

| # | Check | Result |
| --- | --- | --- |
| P1 | Full-match profiling in Studio (frame time, memory, network) | NOT RUN — no claim made |
| P2 | Parts/effects budget reviewed in code | PASS (shield = 3 non-colliding parts; confetti ≤ 52 GUI frames; overlays plain GUI) |
| P3 | No per-frame server world searches | PASS (code review: loop only over entities/order) |

## 6. Publishing

| # | Check | Result |
| --- | --- | --- |
| U1 | Publish a private/test version | BLOCKED — owner account only (O-18) |
| U2 | Join live place via Roblox client; pixel cat under "YOU" (no "B" square) | BLOCKED — after U1 |
| U3 | Live match: movement, pass, kick, steal, goal celebration + kickoff reset | BLOCKED — after U1 |
| U4 | Rollback version kept | PASS — `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx`, tag `backup-pre-goal-reset` |

## 7. Release decision

Not ready for public release: multi-client (M1–M7), touch-match (D2–D5), performance (P1) and published checks (U1–U3) are not run. Do not mark the project complete until those pass.
