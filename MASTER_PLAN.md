# BALL HUNT — Master Plan

> Companion index: `PROJECT_PLAN.md` (Part I and Part II detail), `MASTER_PLAN.md` (this file, current vision and source of truth), `IMPLEMENTATION_PLAN.md`, `PROJECT_STATUS.md`, `AI_HANDOVER.md`.
> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images, §15 Goal Celebration & Kickoff Reset) and the earlier Master Prompt v2 + `docs/reference/` images.

## 1. Game vision

BALL HUNT is a bright, friendly Roblox party game: **Blue cats vs Red cats**. Two teams of pixel-art cats carry, pass and kick a rugby-style ball to score in the opposing goal. The cats keep their original 2D pixel-art look (blue cat and red cat with white muzzle/chest/paws, scarf, dark outline) inside a polished 3D Roblox world: a lavender lobby plaza with a glowing PLAY portal, a neon Matchmaking Hall, and a large green checkerboard stadium with goals, fences, flowers and pink cherry-blossom trees.

## 2. Visual source of truth (six references in the PDF)

| Ref | Content | How it is applied |
| --- | --- | --- |
| 1 — 4947.png | Asset sheet: Blue/Red cats, poses, rugby ball, effects, icons, field tiles, goals, HUD | `tools/art/gen_sprites.py` → `SpriteData.luau` (32 cat frames, 3 ball frames, 17 icons); `Theme.luau` palette |
| 2 — 4671.png | Concept, mechanics, controls | Two teams, passing, stealing, scoring, PC + mobile controls |
| 3 — 4670.png | Field/gameplay, goals, fences, trees, scoreboard | `StadiumBuilder.luau`, `WorldRenderer.luau`, `Hud.luau` |
| 4 — 4946.png | Cat proportions, faces, animations, PASS/HUD | Sprite frames (Idle/Run/Kick/Pass/Celebrate × front/back), HUD buttons |
| 5 — 5059.png | Roblox flow: menu, lobby, mode select, arena, mobile controls | `MenuGui.luau`, `LobbyBuilder.luau`, `ModeSelectGui.luau`, `CameraController.luau`, `Hud.luau` |
| 6 — 4997.png | BALL HUNT logo | `MenuGui.luau` wordmark with rugby-ball sprite (`SpriteData` ball) |
| §15 preview | Goal celebration: cyan shield, GOAL!, 3s countdown, clear centre, teams spaced | `MatchSim` phases + `Hud` goal overlay + `WorldRenderer` shield |

Style reconciliation: pixel-art cats and ball stay **2D sprites** (EditableImage in Studio, pooled GUI pixel rectangles when Roblox blocks the image API in published places). Lobby, hall and stadium are 3D, built from parts, with no uploaded assets. No Roblox avatars are spawned.

## 3. Non-negotiable requirements

1. Player flow: Main menu → Lobby → Matchmaking Hall (mode select 1v1–5v5) → team assignment (bots labelled `[BOT]`) → match → result → lobby / replay.
2. Modes 1v1, 2v2, 3v3, 4v4, 5v5. Server balances teams and fills queues.
3. Server-authoritative gameplay: movement validation, possession, pass, kick, steal, scoring, timer, phase changes.
4. Goal Celebration & Kickoff Reset (§15):
   - server awards exactly one point and locks the round;
   - `GoalCelebration` (1.2 s): GOAL! banner, team message, confetti, updated scoreboard;
   - `KickoffReset` (3.0 s): ball at centre (0,0), velocity zero, no possession/pass/kick/steal/score; players frozen at fair reset spots outside a 7-stud protected circle; server pushes any cat inside back out; synced countdown shown from the snapshot (`3s`, `2s`, `1s`, "No one can reach the ball!");
   - when the countdown ends the protection drops, the conceding team restarts with the ball and play resumes; the match clock resumes from the frozen value;
   - a goal that ends the match goes straight to `MatchOver` (no reset);
   - leaving/replacing/respawning during reset is handled (restart taken by the new entity, late joiners kept out of the circle).
5. PC and mobile: WASD/arrows + Space Pass + E Kick + right-drag camera; touch joystick + PASS/KICK + touch camera drag; safe-area-aware HUD.
6. Performance: pooled effects, one stadium, server 60 Hz sim / 20 Hz snapshots, no per-frame world searches.
7. Honest verification: distinguish unit test, Studio Play Solo, multi-client, device, published.
8. Documentation updated after every task.

## 4. Deferred / not built (documented, not fake)

- Shop button: not built; hidden (D-10). Only Play, Settings, Profile are shown on the menu.
- Third arrow-up touch button from Reference 5: not built (D-10).
- DataStore persistence: none (session-only stats/settings, D-10).
- One match room at a time; other ready queues wait ("Stadium busy", D-07).

## 5. Technical constraints found in this project

- `AssetService:CreateEditableImage` is blocked in published places unless the owner enables *Allow Mesh / Image APIs*. The fallback renders real pixel art with pooled GUI `Frame`s (D-16). This fixed the published blue square with "B".
- `GuiService:GetGuiInset()` returns 0,0 in Studio Play Solo; the hall header uses a fixed 70 px top strip (D-17).
- Studio 0.751 has `WritePixelsBuffer` but not `WritePixels`/`ReadPixels` (D-13).
- Publishing and live-place checks need the owner's Roblox account (O-18).
