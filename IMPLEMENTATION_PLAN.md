# BALL HUNT — Implementation Plan

> Phases follow §13 of the development prompt and §10 of the PDF. Status words: DONE / PARTIAL / NOT RUN / BLOCKED. Nothing counts as done without a recorded check (see `QA_CHECKLIST.md`).

## Phase 0 — Existing project audit and backup (DONE)

| Task | Status | Evidence |
| --- | --- | --- |
| Read the UPDATED PDF (16 pages, §15, reference preview) | DONE | `pdf_read` + `pdf_render` pages 13, 16 |
| Inspect repository, scripts, docs, build | DONE | 8 client scripts, 6 server modules, 9 shared modules, 3 sprite-kit modules, 13 test helpers/specs |
| Identify done / partial / missing / broken | DONE | `PROJECT_STATUS.md`, `KNOWN_ISSUES.md`; the new gap was §15 (old flow only had a 2 s `GoalPause` with no centre reset, no shield, no countdown) |
| Backup before changes | DONE | git commit `b6d0808` + tag `backup-pre-goal-reset`, copy `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` |

## Phase 1 — Complete development plan and documentation (DONE)

Created `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`; updated `PROJECT_STATUS.md`, `PROJECT_PROGRESS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`, `ARCHITECTURE_AND_CONTROLS.md`. Existing docs (`PROJECT_PLAN.md`, `PROJECT_PROGRESS.md`, `HANDOFF.md`, `TESTING.md`) stay as detailed appendices.

## Phase 2 — Foundation and technical blockers (DONE)

| Task | Status | Evidence |
| --- | --- | --- |
| Published sprite "B" square fix | DONE in code + Studio forced-fallback | `SpriteFactory.luau` pixel fallback; `docs/media/fallback_pixels_studio.png`; live place NOT RUN (owner republish) |
| Hall header covered by Roblox top bar; "YOU" tag over cards | DONE in Studio Play Solo (desktop) | `ModeSelectGui.luau`, `WorldRenderer:setNameTagsEnabled`; `docs/media/stage3_9/stage5_hall_after_header_fix.png` |
| Hall portrait layout | PARTIAL — code only, NOT re-checked in Studio | `ModeSelectGui:relayout` portrait branch |
| Studio API limits documented | DONE | D-13, D-16 |

## Phase 3 — Visual previews and design approval (IN PROGRESS)

| Preview | Status | Notes |
| --- | --- | --- |
| Cat/ball pixel art | APPROVED explicitly 2026-12-24 (D-15) | Owner: "yes i like now continue without asking me" |
| Main menu, lobby, hall, match HUD, phone lobby | Built and screenshotted in Studio; approval request sent 2026-12-26 in the final report | `docs/media/stage3_9/` |
| Goal Celebration & Kickoff Reset (§15) | Built to the reference-locked design; preview screenshot requested from owner 2026-12-26 | `docs/media/stage3_9/stage10_goal_reset_preview*.png`; 10-minute rule → continue with the reference-locked version until the owner requests changes |

## Phase 4 — Characters, environment and assets (DONE, Studio PC)

- Pixel cats, rugby ball, icons: `SpriteData.luau` + `SpriteFactory.luau`.
- Lobby/hall: `LobbyBuilder.luau`; stadium: `StadiumBuilder.luau`; billboards: `SpriteEntity.luau`, `WorldRenderer.luau`.
- Pending: animation frames other than Idle/Celebrate not captured one by one.

## Phase 5 — Gameplay mechanics and multiplayer (DONE in logic; PARTIAL in runtime)

| Task | Status | Evidence |
| --- | --- | --- |
| Movement, pass, catch, intercept, steal, kick, timer, phases, rematch | DONE (unit tests) | 115 Lune tests |
| Goal Celebration & Kickoff Reset (§15) | DONE (unit tests + Studio run) | `tests/spec_goal_reset.luau`, `MatchSim.luau`, `Hud.luau`, `WorldRenderer.luau` |
| All modes 1v1–5v5 | DONE (unit tests: queue + goal reset for every size) | `spec_matchmaking`, `spec_goal_reset` |
| Multi-client Local Server | NOT RUN | checklist in `QA_CHECKLIST.md` |
| Result → lobby / replay in current build | PARTIAL — seen in earlier build screenshots, not re-captured after last edits | `docs/media/act_result*.png` (older run) |

## Phase 6 — Menus, HUD and responsive controls (PARTIAL)

| Task | Status |
| --- | --- |
| Main menu (Play / Settings / Profile), lobby, hall mode cards | DONE in Studio (PC window) |
| Match HUD scoreboard, timer, KICK/PASS, goal overlay | DONE in Studio (PC window) |
| Phone landscape lobby | DONE in Studio device emulation (iPhone 17 Pro) |
| Touch match controls (joystick, KICK/PASS, camera drag) | NOT RUN |
| Phone portrait, tablet, 4:3 layouts | NOT RUN (code only) |

## Phase 7 — Goal Celebration & Kickoff Reset (IMPLEMENTED; 115/115 unit tests; Studio Play Solo PASS 2026-12-26)

Acceptance criteria:
1. One point per goal, even with a parked ball or repeated ticks — `spec_goal_reset` tests.
2. Score visible for every player in the same snapshot — snapshot field `scores` + `goalReset`.
3. Ball at centre (0,0), zero velocity, no carrier during `KickoffReset` — tests.
4. 3 s server countdown; no pass/kick/steal/score; players frozen and pushed out of the 7-stud circle even if teleported — tests.
5. Both teams placed at mirrored reset spots outside the circle, pairwise spacing ≥ 2 studs, for 1v1–5v5 — tests.
6. Automatic resume; conceding team restarts; clock resumes; no duplicate reset timer — tests.
7. Match-ending goal skips the reset — test.
8. Roster change during reset does not freeze/duplicate the ball — test.
9. Visible GOAL! banner, "BLUE/RED SCORED!", `3s` countdown and "No one can reach the ball!" caption, glowing cyan shield on the pitch — PASS in Studio Play Solo 2026-12-26 (`docs/media/stage3_9/stage10_goal_*.png`); cosmetic overlap notes recorded in `PROGRESS_LOG.md`.
10. Multi-client and published-build check — NOT RUN (needs Studio Local Server and the owner's publish).

## Phase 8 — Optimization and bug fixing (PARTIAL)

- Shield uses 3 parts with no collision/query/touch; overlays are plain GUI objects; countdown driven by the 20 Hz snapshot (no extra remote); sounds created once per event and destroyed.
- No profiling run yet on the final build (Studio performance tools NOT RUN).

## Phase 9 — Multiplayer, PC and mobile testing (PARTIAL)

- PC Play Solo: covered.
- Local Server 2+ clients: NOT RUN.
- Touch/phone match: NOT RUN.
- Real device: NOT RUN.

## Phase 10 — Private publishing and live verification (BLOCKED)

Owner-only. See `AI_HANDOVER.md` §10 for the exact publish + verify steps. No public release.

## Phase 11 — Final documentation and handover (DONE for current state; update after each run)

`AI_HANDOVER.md`, `PROJECT_STATUS.md`, `PROGRESS_LOG.md`, `QA_CHECKLIST.md`, `KNOWN_ISSUES.md` are current for this session.

## Next tasks (exact order)

1. Studio Test → Local Server with 2 clients: goal by Blue, verify both clients see GOAL!, 3-2-1 countdown, shield, both teams pushed to reset spots, score once, resume; test 1v1–5v5 by queueing each mode; disconnect during reset.
2. Studio Test → Device (phone landscape + portrait): match joystick drag, KICK/PASS taps, camera drag, goal overlay and HUD placement; hall portrait list layout.
3. Owner: publish to Roblox (private/test), join through the Roblox client, confirm pixel cat under "YOU" and goal reset in the live place; keep `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` as rollback.
4. Optional polish only after approval: dust puffs, bot badges on scoreboard, hall subtitle backdrop.
