# BALL HUNT — Technical Documentation

> Deeper detail: `ARCHITECTURE_AND_CONTROLS.md`, `PROJECT_PLAN.md` Part II, `DECISIONS.md`. This file describes the current build (v0.2.0, goal reset included).

## 1. Build and tooling

- Luau on Roblox; source synced to a place with **Rojo 7.8.1** (`default.project.json`), tested with **Lune 0.11.2**.
- `./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx`
- `./tools/bin/lune.exe run tests/run` → compiles every `src/**/*.luau` and `viewer/src` file, then runs all logic specs.
- Roblox Studio 0.751.0.7511605 (`version-f5b76192db064e09`).
- No external services, no uploaded assets, no DataStores.

## 2. Folder map

| Path | Role |
| --- | --- |
| `src/shared/Config.luau` | Pure tunables + `validate()`: arena, camera, movement, ball, match, goal reset, bots, lobby, hall, matchmaking, reset formation, runtime rates |
| `src/shared/MatchSim.luau` | Pure authoritative 2D (X/Z) simulation: entities, ball, passing, kicking, stealing, scoring, clock, phases, snapshots, events |
| `src/shared/BotBrain.luau` | Pure bot AI: chase, support, dodge, pass |
| `src/shared/CameraMath.luau` | Pure third-person orbit/follow math |
| `src/shared/LobbyLogic.luau` | Pure lobby/hall movement clamp + portal test |
| `src/shared/Matchmaking.luau` | Pure per-mode queues, bot backfill, ready matching |
| `src/shared/SpriteData.luau`, `SpriteAnimator.luau` | Generated pixel frames and animation selection |
| `src/shared/Theme.luau` | Palette, fonts, team colours |
| `src/spritekit/SpriteFactory.luau` | Pixel images: EditableImage path, pooled GUI `Frame` pixel fallback, card last resort |
| `src/spritekit/SpriteEntity.luau` | Billboard cat / ball sprite entity (part + ImageLabel + shadow) |
| `src/server/init.server.luau` | Boot: builds lobby/hall/stadium, starts `MatchService` |
| `src/server/MatchService.luau` | Server authority: player records, phases menu/lobby/hall/queue/match/result, remotes, 60 Hz sim step via Heartbeat, 20 Hz snapshot sync, event broadcast |
| `src/server/LobbyBuilder.luau`, `StadiumBuilder.luau`, `BuildUtil.luau` | 3D world builders (lobby + hall; stadium; shared helpers) |
| `src/client/init.client.luau` | Client wiring: remotes, phases, main loop, input → server |
| `src/client/MenuGui.luau` | Main menu, Settings, Profile |
| `src/client/ModeSelectGui.luau` | Matchmaking Hall overlay, 5 mode cards, Back |
| `src/client/WorldRenderer.luau` | Lobby/hall/match sprites, ball, goal shield |
| `src/client/Hud.luau` | Scoreboard, timer, KICK/PASS, joystick, queue card, goal overlay, result overlay |
| `src/client/CameraController.luau` | Third-person camera adapter |
| `src/client/InputController.luau` | Keyboard/mouse + touch joystick/buttons |
| `src/client/Effects.luau` | Built-in sounds, confetti, flash, floating labels, trail |
| `src/server/ArenaBuilder.luau`, `CatFactory.luau`, `BallFactory.luau` | Part I modules, still in tree, **not booted** |

## 3. RemoteEvents (ReplicatedStorage.BallHunt remotes)

| Remote | Direction | Use | Server checks |
| --- | --- | --- | --- |
| `Move(dx, dz)` | client → server | movement input at 30 Hz | sanitised vector, player record only |
| `Pass()` | client → server | request pass | only in match, entity exists, `MatchSim:requestPass` requires `phase == Playing` and carrier |
| `Kick()` | client → server | request kick | same guards + cooldown (1.2 s) |
| `Play()` | client → server | menu → lobby | only from menu |
| `QueueJoin(mode)` | client → server | join 1v1–5v5 queue | only in hall; integer mode in `Matchmaking.Modes` |
| `QueueLeave()`, `LeaveHall()`, `LeaveMatch()` | client → server | leave queue / back to plaza / leave match | phase checks |
| `Ready()` | client → server | ask for current State | sends State only |
| `State(payload)` | server → client | phase, lobby/hall list, queues, team, mode | — |
| `StateSync(payload)` | server → client | match snapshot + mode/team + result | 20 Hz |
| `MatchEvent(event)` | server → client | sim events for FX | from `MatchSim:drainEvents` |
| `Notice(text)` | server → client | toast text | — |

No client message can award points, change scores, change phase or move the ball.

## 4. Match state machine (server, `MatchSim`)

```
Countdown (3 s)  ──►  Playing  ──►  GoalCelebration (1.2 s, score updated, play locked)
                          ▲                │
                          │                ▼
                          │        KickoffReset (3.0 s, ball at centre, shield,
                          │        cats frozen at FormationReset outside radius 7)
                          │                │  countdown 0
                          └────────────────┘  conceding team's lowest-slot cat gets ball, kickoff event

Playing / GoalCelebration ──(score limit or clock 0)──► MatchOver (6 s) ──► newMatch → Countdown
```

- `awardGoal` is the only place a score changes. It emits one `goal` event, then either `finishMatch` (`MatchOver`) or enters `GoalCelebration`.
- `GoalCelebration`: ball carrier/flight/kick cleared, velocities zero, inputs cleared; nothing moves; clock frozen.
- `KickoffReset` entry (`startKickoffReset`): ball at (0,0), zero velocity, no carrier; teams on `Config.FormationReset` (slot 1 at ±8.5 on its own half; the other spots mirror the normal attacking formation); one `goal_reset` event.
- `KickoffReset` tick (`updateKickoffReset`): inputs cleared and velocities zero every tick; any cat closer than `radius + 0.4` to the centre is pushed radially out; `requestPass`/`requestKick` fail because phase ≠ `Playing`; `updatePlaying` (scoring, stealing, pickups) does not run, so no goal can happen.
- Exit: at zero the ball goes to the conceding team's lowest-slot cat (`giveBall(..., "kickoff")` with steal grace), phase becomes `Playing`, clock resumes from its frozen value, one `kickoff` event.
- Roster changes: `replaceEntity` keeps slot/position, so the restart is taken by the new id; `addEntity` during reset lands on a normal formation spot, but the per-tick clamp keeps it outside the circle.
- Snapshot fields used by the client: `phase`, `phaseRemaining`, `clock`, `scores`, `goalReset { celebrating, active, remaining, seconds, radius, scorer, kickoffTeam }`, `ball`, `entities`.

## 5. Client presentation of the goal reset

- `Hud:setSnapshot` → `updateGoalReset(snap, hasResult)`: shows the overlay during `GoalCelebration` and `KickoffReset`; `GOAL!` (team-tinted, rotated −3°, thick navy stroke), `<TEAM> SCORED!`, and only during `KickoffReset`: `3s/2s/1s` from `ceil(goalReset.remaining)` and "No one can reach the ball!". Hidden on result/other phases. No local timers.
- `WorldRenderer:updateGoalShield(active, radius)`: 3 anchored parts (Neon ring, Neon inner glow, ForceField wall) at the stadium origin, diameter `2 × radius`, all `CanCollide/CanQuery/CanTouch = false`, `CastShadow = false`; transparency 1 when off; light pulse in `render` while on. Visual only — server enforces the boundary.
- `Effects:onSnapshot`: plays a short built-in countdown tick when the displayed second changes during `KickoffReset`.
- `init.client`: on `goal` plays celebrate animation on the scoring team, shake, confetti, goal flash, sounds; the banner is snapshot-driven.

## 6. Configuration added for §15 (`Config.Match` / `Config.FormationReset`)

| Key | Value | Meaning |
| --- | --- | --- |
| `GoalCelebrationSeconds` | 1.2 | length of `GoalCelebration` |
| `KickoffResetSeconds` | 3.0 | length of the protected `KickoffReset` (spec: 3 s) |
| `KickoffProtectRadius` | 7.0 studs | protected circle radius around the centre ball |
| `FormationReset` | `{8.5,0}, {-5,-8}, {14,8}, {-14,10}, {9,-4}` | reset spots for a team attacking +X (mirrored for the other team); all ≥ 9.4 studs from centre |

## 7. Rendering and publishing notes

- Sprites: `AssetService:CreateEditableImage` + `WritePixelsBuffer` when allowed; otherwise pooled GUI `Frame`s from merged pixel runs (`SpriteRenderMode` attribute per label); colour card only if grid data is missing. Test hook: `Workspace:SetAttribute("ForceSpriteFallback", true)`.
- Avatars are disabled (`CharacterAutoLoads = false`); everything is anchored parts and billboards.
- Sound files: built-in `rbxasset://sounds/*` only.

## 8. Technical decisions

See `DECISIONS.md`: D-01…D-17 and the new D-18 (goal reset phases, 1.2 s celebration, 3.0 s reset, 7-stud circle, reset formation, conceding team restarts, server-owned timing via snapshot).
