# BALL HUNT

A cheerful Roblox party game: **Blue cats vs Red cats** play a rugby-style ball game — carry, pass, kick, steal, score in the opposing goal. Current build: 3D worlds (lobby plaza, neon Matchmaking Hall, green checker stadium) with original 2D pixel-art cats and ball sprites, five modes (1v1–5v5), server-authoritative gameplay, PC + mobile controls, and the Goal Celebration & Kickoff Reset (3 s protected centre restart with cyan ring/dome).

> **Status: Phase 3 — all 9 previews refreshed on the Session 5 build (`docs/previews/`), owner approval pending.** ≈91% implemented · ≈71% verified (2027-01-01 Session 5; 2026-12-28 edits finished). 144/144 Lune checks (+29/29 enum allow-list), 516,415-byte build; Studio Play Solo on the new build verified menu → Settings toggles (Sound On→Off, Camera speed Medium→High) / Profile → lobby (5 ambient cats) → hall → 1v1 queue → match HUD (timer clear) → goal overlay (cyan ring/dome, timer clear) → result → **Replay click** (Session 4) / **Back to Lobby click** (Session 5) / auto-return lobby. Still unverified: individual right-drag/Space/E (K-16), multi-client Local Server, mobile/Device, profiling, live publish. Full honest state: [`PROJECT_STATUS.md`](PROJECT_STATUS.md).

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
| [`DECISIONS.md`](DECISIONS.md) | Decision log (D-01…D-19, owner-only O-18) |

Historical docs (Part-I top-down era and earlier 3D stages): `PROJECT_PLAN.md`, `PROJECT_PROGRESS.md`, `WORK_LOG.md`, `TESTING.md`, `HANDOFF.md`, `ARCHITECTURE_AND_CONTROLS.md`, `VISUAL_REDESIGN_PLAN.md`.
Source of truth for the target look & feature set: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (kept outside the repo in `C:\Users\pcuse\continue to watch work\`).

## Repository layout

| Path | Contents |
|---|---|
| `src/shared/` | Pure-Luau modules: `Config`, `MatchSim`, `BotBrain`, `CameraMath`, `LobbyLogic`, `Matchmaking`, `SpriteAnimator`, `SpriteData` (generated), `Theme` |
| `src/server/` | `init.server.luau`, `MatchService`, `LobbyBuilder`, `StadiumBuilder`, `BuildUtil` (+ unused Part-I `ArenaBuilder`, `CatFactory`, `BallFactory`) |
| `src/client/` | `init.client`, `MenuGui`, `ModeSelectGui`, `Hud`, `WorldRenderer`, `CameraController`, `InputController`, `Effects` |
| `src/spritekit/` | `SpriteFactory`, `SpriteEntity` |
| `tests/` | Lune runner `run.luau` (incl. enum allow-list check), 10 specs, `helpers.luau` |
| `tools/` | `art/gen_sprites.py`; binaries `tools/bin/rojo.exe`, `lune.exe` (gitignored) |
| `scripts/` | `test.ps1`, `build.ps1`, `bootstrap-tools.ps1` |
| `docs/` | `previews/` (all 9 previews refreshed 2027-01-01 Session 5 + approval record), `reference/updated_pdf/` (UPDATED PDF extracts + crops), `reference/` (earlier extracts) and `media/` (Studio evidence incl. `session5_*.png`) |
| `viewer/` | Dev-only sprite viewer place (`viewer/default.project.json`) |
| `backups/` | `.rbxlx` rollback copies (pre-goal-reset v0.2.0; pre-reference-upgrade studio-saved + source builds) |
| `build/` | Generated place (`BALL_HUNT.rbxlx`, gitignored) |

## Build, test, run

```powershell
powershell -ExecutionPolicy Bypass -File scripts/test.ps1     # Lune: 29 compile + 29 enum + 86 logic = 144 checks
powershell -ExecutionPolicy Bypass -File scripts/build.ps1    # Rojo → build/BALL_HUNT.rbxlx (516,415 bytes current tree)
```

Open `build/BALL_HUNT.rbxlx` in Roblox Studio, Play (F5). PC: WASD/arrows move, Space Pass, E Kick, right-drag orbit camera. Walk onto the pad under the glowing PLAY portal to reach the hall; pick a mode card; 8 s later bots fill the queue and the match starts.

- Goal reset (UPDATED PDF §15): after a valid goal → GOAL! celebration (1.2 s) → KickoffReset (3.0 s): ball at centre, **23.7-stud** protected circle enforced on the server, teams on `FormationReset` spots outside it, cyan ring + flattened cyan dome, set-piece reset-shot camera, synced `3s→2s→1s` countdown, then automatic resume with the conceding team restarting.
- Sprites: `AssetService:CreateEditableImage` + `WritePixelsBuffer` when allowed; otherwise pooled GUI pixel fallback (safe in published places). Force it in Studio: `Workspace:SetAttribute("ForceSpriteFallback", true)`.
- Multi-client: Test → Local Server (2 players). Mobile: Test → Device (iPhone 17 Pro landscape, portrait phone, tablet). Then follow `QA_CHECKLIST.md`.

## Status and limitations

Nothing is claimed as tested until a test was actually run and recorded. Verified 2027-01-01 (Session 5, 2026-12-28 edits finished): Lune 144/144 (29/29 compile, 29/29 enum), Rojo build 516,415 B, Studio Play Solo single-client flow incl. Settings toggles (Sound Off, Camera High) + Profile panel, goal overlay with visible timer and cyan ring/dome, result overlay, **Back to Lobby click verified**, auto-return lobby (3249 world instances, no game script errors); Replay click verified Session 4. Earlier evidence: forced pixel fallback (2026-12-25), phone-landscape lobby screenshot, goal-reset sequence. **Not verified:** individual right-drag camera orbit / Space pass / E kick (K-16), multi-client Local Server, touch/mobile match + portrait/tablet, performance profiling, live published place (owner publish required), audio audibility; 23.7-stud reset circle not human-playtested (K-21). Remaining visual refinements: hall backdrop depth, stadium perimeter fence/blossoms/crowd detail, menu backdrop foreground, carrier swirl trails (K-05). Details: [`PROJECT_STATUS.md`](PROJECT_STATUS.md), [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md).
