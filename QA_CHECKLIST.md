# BALL HUNT — QA Checklist

> Result words: **PASS / FAIL / PARTIAL / NOT RUN / BLOCKED**. Only checks actually run are marked PASS. Add a row for every check performed; cite the evidence file.
> Date of this sheet: **2026-12-26 evening (re-audit)**. Sheet owner: development session.
> Verified build of source HEAD `bacaaf6`: freshly Rojo-built (temp) **463,265 bytes**, SHA-256 `280D13DE2FBB8A3EF3D5F41897EE2CBF6DF3B28CBC76C0923725C5A5A0148D94`. Working `build/BALL_HUNT.rbxlx` on disk: Studio-saved **543,270 bytes**, SHA-256 `E086DBD5…F9FC90` (same 27 scripts). Earlier docs quoting 463,188 bytes are superseded for this sheet.

## 1. Automated checks — re-run 2026-12-26 evening

| # | Check | Command | Result | Evidence |
|---|---|---|---|---|
| A1 | Luau syntax compile of all `src` + `viewer/src` files | `./tools/bin/lune.exe run tests/run` | PASS | compile lines in test output; 115 checks executed |
| A2 | Config invariants incl. goal reset values and reset spots outside the circle | `spec_config` | PASS | test output |
| A3 | Full goal reset sequence, duplicate-goal lock, clock freeze | `spec_goal_reset` (case 1) | PASS | test output |
| A4 | Both teams score, repeated goals, restart team alternates correctly | `spec_goal_reset` (case 2) | PASS | test output |
| A5 | 1v1, 2v2, 3v3, 4v4, 5v5 reset spacing (≥ shield + 0.4, pairwise ≥ 2 studs) and resume | `spec_goal_reset` (case 3) | PASS | test output |
| A6 | Teleported cat is pushed out; pass/kick rejected during reset | `spec_goal_reset` + `spec_rules` | PASS | test output |
| A7 | Roster replace + late join during reset; no frozen/duplicated ball | `spec_goal_reset` (case 4) | PASS | test output |
| A8 | Match-ending goal skips reset | `spec_goal_reset` (case 5) | PASS | test output |
| A9 | Existing rules, kick, bots, matchmaking, sprites, animator, world | all specs | PASS | **115 passed, 0 failed** |
| A10 | Rojo place build from HEAD | `./tools/bin/rojo.exe build default.project.json -o <temp>` | PASS | 463,265 bytes, SHA-256 `280D13DE…0148D94` |
| A11 | Backup before changes | tag + copies | PASS | tag `backup-pre-reference-upgrade-20261226`; 3 files in `backups/` (see §6 U4) |
| A12 | Goal-reset spec test-case count | `tests/spec_goal_reset.luau` | PASS | 5 `test(...)` blocks (earlier docs said "6 tests") |

## 2. Visual fidelity vs the six references + §15 preview (audit of existing screenshots, 2026-12-26 evening; NOT fresh runtime tests)

| # | Screen / asset | Reference | Result | Evidence / gap |
|---|---|---|---|---|
| V1 | Main menu | Ref 5 top-left, Ref 6 | FAIL — needs rebuild (design was never approved; earlier docs' "reference-locked" claims superseded) | `docs/media/stage3_9/stage3_menu.png`: dim dusk wash, plain text logo, blue Play, small cats; no pixel logo/paws, no bright backdrop, no green Play |
| V2 | Waiting lobby | Ref 5 top-right | FAIL — needs rebuild | `stage4_lobby.png`, `stage9_iphone17pro_lobby.png`: narrow cyan/pink path, plain blue box portal, floating 3D signs, no cherry blossoms/paw banners/countdown/players pill |
| V3 | Mode select / hall | Ref 5 bottom-left | FAIL — needs rebuild | `stage5_hall_after_header_fix.png`: 3D signage overlaps overlay ("BACK", "CHOOSE A MODE…"), cards crammed at bottom, no red Back, card styling differs |
| V4 | Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | FAIL — needs rework | `stage7_match.png`, `stage10_goal_celebration.png`: dark enclosed bowl, washed-out mint pitch, no sky/cherry-blossom border/fence, camera too high/far |
| V5 | Cats & ball sprites | Ref 1, Ref 4 | PARTIAL | `docs/media/stage2_art/studio_viewer_hero.png`, `preview_blue_frames.png`: recognisable pixel cats/ball, animations exist; eyes narrower, red palette less orange, expressions fewer than references |
| V6 | Effects | Ref 1, Ref 4, §15 | PARTIAL | confetti + floating labels + sounds exist in code/evidence; no swirl trails, star bursts, dust puffs; audio audibility unverified |
| V7 | In-match scoreboard / timer | Ref 5, §15 | FAIL — needs rebuild | `stage7_match.png`: single dark pill with 1v1+1:50 inside; no Blue/Red labels or split halves, no separate timer pill |
| V8 | PASS / KICK buttons & joystick | Ref 5, §15 | FAIL — needs rebuild | huge glossy red/blue text circles; no paw/ball icons; joystick code not visually exercised |
| V9 | Goal celebration & kickoff reset visuals | Page 16 §15 preview | PARTIAL / FAIL | `stage10_goal_celebration.png`, `stage10_goal_reset_preview.png`: logic works; GOAL! is team-tinted in dark pill, no top-right toast, shield is a flat cyan quad, countdown/caption overlap local cat |
| V10 | Result screen | Ref 4/5 UI style, §4 step 6 | PARTIAL | earlier `docs/media/act_result*.png`: navy panel + Back to Lobby + auto-return; no Replay button; not re-captured in newest build |
| V11 | BALL HUNT logo | Ref 6 | FAIL — needs rebuild | `stage3_menu.png`: plain white/yellow text + ball icon, no blue/yellow pixel lettering or paw marks |
| V12 | Brand/style coherence | all refs | FAIL | current scene reads dark/dim vs bright blue-sky + saturated green references |

Action: every FAIL row above becomes a Phase 3 preview (P1–P8) before implementation (`IMPLEMENTATION_PLAN.md`). Re-check each after implementation with new Studio screenshots in `docs/media/` + `PROGRESS_LOG.md`.

## 3. Functional gap checks (against the master prompt)

| # | Check | Result | Evidence |
|---|---|---|---|
| F1 | Result screen offers Replay / Play Again | FAIL — not implemented | `Hud.luau` result panel has only Back to Lobby + 6 s auto-return; no replay remote |
| F2 | Visible loading feedback while remotes/state load | FAIL — minimal | `init.client.luau` has only boot-error label; no loading indicator |
| F3 | All five modes selectable and playable end-to-end in Studio | PARTIAL | cards visible in `stage5_hall_after_header_fix.png`; only 1v1 bot match evidenced (`stage7_match.png`); 2v2–5v5 unit-tested only |
| F4 | Mode selection on mobile portrait | NOT RUN | — |
| F5 | Player leaving / rejoining / respawn during match and reset (runtime) | NOT RUN (unit tests A7 PASS only) | — |
| F6 | No duplicate scoring / early ball interaction in live multi-client | NOT RUN (unit A3/A6 PASS only) | — |
| F7 | Settings / Profile panels functional | PARTIAL | code present (`MenuGui.luau`); no Studio screenshot evidence located in `stage3_9/` |
| F8 | Audio audible on PC/mobile | NOT VERIFIED | code creates built-in sounds; not listened to/checked |

## 4. Studio Play Solo — PC (earlier sessions; NOT re-run in the 2026-12-26 evening audit)

| # | Check | Result | Evidence |
|---|---|---|---|
| S1 | Place opens, server and client ready, no game script errors | PASS (2026-12-26, 463,265-byte build; log checked earlier) | `0.751.0.7511605_20261226T130938Z_Studio_0798D_last.log` (also `…T114435Z_Studio_9F65E_last.log`) |
| S2 | Main menu → Play → lobby → PLAY portal → hall | PASS (earlier) | `stage3_menu.png`, `stage4_lobby.png`, `stage6_lobby_pad.png`, `stage5_hall_after_header_fix.png` |
| S3 | Hall header below Roblox top bar; no "YOU" tag over cards | PASS (earlier) | `stage5_hall_after_header_fix.png` |
| S4 | 1v1–5v5 mode cards and JOIN QUEUE visible | PASS (visual only, earlier) | `stage5_hall_after_header_fix.png` |
| S5 | Match starts from queue, stadium + third-person camera + scoreboard + KICK/PASS | PASS (earlier, older build) | `stage7_match.png` |
| S6 | Goal Celebration overlay + KickoffReset (3s→2s→1s, caption, shield, ball at centre, cats outside) | PASS (earlier run on the 463,265-byte build) | `stage10_goal_celebration.png`, `stage10_goal_reset_preview.png`, `stage10_goal_reset_countdown_1s.png`, `stage10_reset_resumed.png` |
| S7 | Result overlay → lobby return in the newest build | PARTIAL — result overlay seen in an older run; not re-captured in the 463,265-byte build | `docs/media/act_result*.png` (older) |
| S8 | Forced pixel fallback (published-place condition) | PASS (2026-12-25, earlier build) | `docs/media/fallback_pixels_studio.png` |
| S9 | Right-drag camera orbit, Space pass, E kick, WASD movement exercised individually | NOT RUN (not individually asserted in evidence) | — |
| S10 | Re-run Play Solo after any visual change | NOT RUN since 2026-12-26 afternoon | — |

## 5. Multi-client (Studio Test → Local Server) — NOT RUN

| # | Check | Result |
|---|---|---|
| M1 | 2 clients see each other in lobby and hall | NOT RUN |
| M2 | Both queue 1v1 → match starts, both in match, teams balanced | NOT RUN |
| M3 | Goal by Blue: both clients see GOAL!, same `3s→2s→1s` countdown, shield, score 1, teams reset, resume at the same time | NOT RUN |
| M4 | Both teams score in turn; repeated goals; score limit ends match; 2v2–5v5 queues | NOT RUN |
| M5 | Disconnect during KickoffReset: remaining player keeps playing, bot takes the cat, reset finishes | NOT RUN |
| M6 | Late join during reset stays outside the shield | NOT RUN |
| M7 | Replay / result: both return to lobby or replay cleanly (after F1) | NOT RUN |

## 6. Device / mobile — NOT RUN (except one earlier lobby screenshot)

| # | Check | Result |
|---|---|---|
| D1 | Phone landscape lobby (iPhone 17 Pro emulation) | PASS (earlier build) — `stage9_iphone17pro_lobby.png` |
| D2 | Phone landscape match: joystick drag, KICK/PASS taps, camera drag, HUD not overlapping | NOT RUN |
| D3 | Phone portrait hall list layout and match HUD | NOT RUN |
| D4 | Tablet / 4:3 layouts | NOT RUN |
| D5 | Real phone via published private build | BLOCKED — after U1 |

## 7. Performance — NOT RUN (no claim made)

| # | Check | Result |
|---|---|---|
| P1 | Full-match profiling in Studio (frame time, memory, network) PC + emulated phone | NOT RUN — no smoothness claim |
| P2 | Parts/effects budget reviewed in code | PASS (code review only: shield = 3 non-colliding parts; confetti ≤ 52 GUI frames; overlays plain GUI; 20 Hz snapshot sync) |
| P3 | No per-frame server world searches | PASS (code review: loops over entity tables only) |
| P4 | Profile after visual rebuild (Phase 8) | NOT RUN |

## 8. Publishing

| # | Check | Result |
|---|---|---|
| U1 | Publish a private/test version | BLOCKED — owner account only (O-18) |
| U2 | Join live place via Roblox client; pixel cat under "YOU" (no "B" square) | BLOCKED — after U1 |
| U3 | Live match: movement, pass, kick, steal, goal celebration + kickoff reset | BLOCKED — after U1 |
| U4 | Rollback / backups kept | PASS — `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B, SHA-256 `E086DBD5…F9FC90`), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B, `280D13DE…0148D94`), `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B); tags `backup-pre-reference-upgrade-20261226`, `backup-pre-goal-reset` |

## 9. Release decision

**Not ready for public release.** Visual-fidelity rows V1–V4, V7–V9, V11–V12 fail and V5/V6/V10 are partial; F1/F2 fail; multi-client (M1–M7), mobile match (D2–D5), performance (P1) and published checks (U1–U3) are NOT RUN/BLOCKED. Do not mark the project complete until these pass or the owner explicitly accepts them. Keep rollback copies; do not delete `backups/`.
