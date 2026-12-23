# BALL HUNT — Handoff

**Last updated:** 2026-12-23 (planning baseline)
**For:** the next AI agent or developer picking this up.

## 1. What the game is

BALL HUNT is a top-down, 2D-looking Roblox game where two teams of cute original pixel-art cats (Blue vs Red) play a fast ball game. The team with the ball attacks the opposite scoring line. Carriers can pass to teammates; an opponent touching the carrier steals the ball and attacks the other way; carrying the ball across the opponent's line scores. The brief's open rules (duration, win condition, bots, balancing, out-of-bounds restart) currently have documented **provisional** defaults in `DECISIONS.md`.

## 2. Source material

- Agent instructions: `C:\Users\pcuse\continue to watch work\eed8088a-5981-48de-aa0a-ba46be0d4a58.txt`
- PDF brief: `C:\Users\pcuse\continue to watch work\BALL_HUNT_Project_Brief_and_AI_Prompt.pdf` (5 pages)
- Extracted style reference: `docs/reference/pdf_page1_1_FormXob.59a8de58f3edc2032e1488473c18a4f7.png`
- The prompt's three attached images show a title/marketing sheet, a concept screenshot and a gameplay/HUD mock-up. They are visual direction only, not assets.

## 3. Exact current state

- Implementation: **not started at the time of this baseline entry**.
- Repository: git initialised, plan and seven mandatory docs created. See `PROJECT_STATUS.md` / `WORK_LOG.md` for the latest state.
- Build outputs: none yet.
- Tests: only inspection checks in `TESTING.md`; no automated or Studio tests run yet.

## 4. Environment setup

- Studio: `C:\Users\pcuse\AppData\Local\Roblox\Versions\version-f4c79f07a7ec40d0\RobloxStudioBeta.exe`.
- Tools will be pinned to Rojo v7.8.1 and Lune v0.11.2; scripts fetch them into `tools/bin/` (git-ignored).
- Commands are defined in `README.md` and `scripts/` (to be created in Phase 0).

## 5. Important files

| File | Why it matters |
|---|---|
| `PROJECT_PLAN.md` | Approved-style task IDs and acceptance criteria. Do not skip checks. |
| `DECISIONS.md` | Confirmed vs provisional rules; owner still needs to confirm O-01..O-11. |
| `PROJECT_STATUS.md` | Single source of truth for what is actually done. |
| `TESTING.md` | What was actually run and observed. |
| `src/shared/Config.luau` (planned) | All tunable/provisional values. |
| `src/shared/MatchSim.luau` (planned) | Pure rules/simulation; testable in Lune. |
| `src/server/` (planned) | Arena map, voxel cat/ball factories, server adapter. |
| `src/client/` (planned) | Camera, input, HUD and effects. |

## 6. Best next action

1. Read `PROJECT_PLAN.md` and `DECISIONS.md`.
2. Follow the plan in order: Phase 0 tooling → Phase 1 map → Phase 2 characters → Phase 3 rules → Phase 4 UI → Phase 5 polish → Phase 6 verification.
3. After each slice, run the relevant tests and update `PROJECT_STATUS.md`, `WORK_LOG.md`, `TESTING.md`, and this file.

## 7. Known issues / blockers

- None yet. Studio sign-in/GUI automation may limit realistic Studio smoke testing; record honestly if blocked.
- Publishing to Roblox is intentionally owner-only and not done.

## 8. Manual Studio test checklist (to fill in once a place exists)

1. Open `build/BALL_HUNT.rbxlx` in Roblox Studio and confirm the arena loads.
2. Press Play (F5), wait through the 3-2-1 countdown, confirm HUD, player cat, bots and ball appear.
3. Move with WASD/arrows; pass with Space; verify steal-on-touch and score feedback.
4. Use Test → Device (phone landscape and portrait) to check camera framing, joystick and Pass button.
5. Check the Output window for `[BallHunt]` errors.
