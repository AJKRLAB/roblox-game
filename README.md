# BALL HUNT

A cheerful Roblox party game: **Blue cats vs Red cats** play a rugby-style ball game — carry, pass, kick, steal, score in the opposing goal. Current build: 3D worlds (lobby plaza, neon Matchmaking Hall, green checker stadium) with original 2D pixel-art cats and ball sprites, five modes (1v1–5v5), server-authoritative gameplay, PC + mobile controls, and the Goal Celebration & Kickoff Reset (3 s protected centre restart).

> **Status: Phase 3 — visual previews & design approval (next).** ≈79% implemented · ≈50% verified (2026-12-26 re-audit). The game logic is unit-tested (115/115 Lune checks) and the flow was seen in Studio Play Solo; the menu, lobby, hall, stadium, HUD and goal overlay still need the reference-fidelity rebuild, and multi-client / mobile-match / profiling / live-publish checks are not yet run. Full honest state: [`PROJECT_STATUS.md`](PROJECT_STATUS.md).

## Start here

| Doc | Purpose |
|---|---|
| [`AI_HANDOVER.md`](AI_HANDOVER.md) | **Read first if you are an AI agent/developer taking over** — state, architecture, how to run/test, exact next task, approval rules |
| [`PROJECT_STATUS.md`](PROJECT_STATUS.md) | Verified current state, weighted progress, gap report vs the six references, next steps |
| [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md) | Phases 0–11, tasks, priorities, dependencies, acceptance criteria |
| [`MASTER_PLAN.md`](MASTER_PLAN.md) | Game vision, reference→screen map, visual blueprint, approval protocol, constraints |
| [`PROGRESS_LOG.md`](PROGRESS_LOG.md) | Chronological log of what was actually done, checked, approved or deferred |
| [`TECHNICAL_DOCUMENTATION.md`](TECHNICAL_DOCUMENTATION.md) | Architecture, modules, remotes, state machine, config, where each visual lives |
| [`QA_CHECKLIST.md`](QA_CHECKLIST.md) | Every check with PASS/FAIL/PARTIAL/NOT RUN/BLOCKED and evidence |
| [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md) | Bugs, limits, deferred scope |
| [`DECISIONS.md`](DECISIONS.md) | Decision log (D-01…D-18, owner-only O-18) |

Historical docs (Part-I top-down era and earlier 3D stages): `PROJECT_PLAN.md`, `PROJECT_PROGRESS.md`, `WORK_LOG.md`, `TESTING.md`, `HANDOFF.md`, `ARCHITECTURE_AND_CONTROLS.md`, `VISUAL_REDESIGN_PLAN.md`.
Source of truth for the target look & feature set: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (kept outside the repo in `C:\Users\pcuse\continue to watch work\`).

## Repository layout

| Path | Contents |
|---|---|
| `src/shared/` | Pure-Luau modules: `Config`, `MatchSim`, `BotBrain`, `CameraMath`, `LobbyLogic`, `Matchmaking`, `SpriteAnimator`, `SpriteData` (generated), `Theme` |
| `src/server/` | `init.server.luau`, `MatchService`, `LobbyBuilder`, `StadiumBuilder`, `BuildUtil` (+ unused Part-I `ArenaBuilder`, `CatFactory`, `BallFactory`) |
| `src/client/` | `init.client`, `MenuGui`, `ModeSelectGui`, `Hud`, `WorldRenderer`, `CameraController`, `InputController`, `Effects` |
| `src/spritekit/` | `SpriteFactory`, `SpriteEntity` |
| `tests/` | Lune runner `run.luau`, 10 specs, `helpers.luau` |
| `tools/` | `art/gen_sprites.py`; binaries `tools/bin/rojo.exe`, `lune.exe` (gitignored) |
| `scripts/` | `test.ps1`, `build.ps1`, `bootstrap-tools.ps1` |
| `docs/` | `reference/` (earlier extracted reference images) and `media/` (Studio evidence screenshots) |
| `viewer/` | Dev-only sprite viewer place (`viewer/default.project.json`) |
| `backups/` | `.rbxlx` rollback copies (pre-goal-reset v0.2.0; pre-reference-upgrade studio-saved + source builds) |
| `build/` | Generated place (`BALL_HUNT.rbxlx`, gitignored) |

## Build, test, run

```powershell
powershell -ExecutionPolicy Bypass -File scripts/test.ps1     # Lune: compile + 115 checks
powershell -ExecutionPolicy Bypass -File scripts/build.ps1    # Rojo → build/BALL_HUNT.rbxlx (463,265 bytes from HEAD)
```

Open `build/BALL_HUNT.rbxlx` in Roblox Studio, Play (F5). PC: WASD/arrows move, Space Pass, E Kick, right-drag orbit camera. Walk onto the pad under the glowing PLAY portal to reach the hall; pick a mode card; 8 s later bots fill the queue and the match starts.

- Goal reset (UPDATED PDF §15): after a valid goal → GOAL! celebration (1.2 s) → KickoffReset (3.0 s): ball at centre, 7-stud protected circle enforced on the server, teams on reset spots outside it, synced `3s→2s→1s` countdown, then automatic resume with the conceding team restarting.
- Sprites: `AssetService:CreateEditableImage` + `WritePixelsBuffer` when allowed; otherwise pooled GUI pixel fallback (safe in published places). Force it in Studio: `Workspace:SetAttribute("ForceSpriteFallback", true)`.
- Multi-client: Test → Local Server (2 players). Mobile: Test → Device (iPhone 17 Pro landscape, portrait phone, tablet). Then follow `QA_CHECKLIST.md`.

## Status and limitations

Nothing is claimed as tested until a test was actually run and recorded. Verified on 2026-12-26 evening: Lune 115/115, Rojo build from HEAD. Earlier Studio evidence: Play Solo flow + goal reset sequence, forced pixel fallback, phone-landscape lobby screenshot. **Not verified:** multi-client Local Server, touch/mobile match + portrait/tablet, performance profiling, live published place (owner publish required), audio audibility. Visual fidelity rebuild is pending Phase 3 approvals. Details: [`PROJECT_STATUS.md`](PROJECT_STATUS.md), [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md).
