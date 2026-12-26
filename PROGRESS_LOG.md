# BALL HUNT — Progress Log

> Chronological record for the UPDATED specification work (2026-12-26 onward). Older history: `WORK_LOG.md`, `PROJECT_PROGRESS.md`.
> Rule: record only what was actually done and observed.

## 2026-12-26 — Session: UPDATED PDF (§15 Goal Celebration & Kickoff Reset)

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
