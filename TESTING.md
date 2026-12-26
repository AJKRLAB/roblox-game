# BALL HUNT — Testing Log

Rules: a test is only **PASS** if it was actually executed and its observed result matched the expectation. Static checks, Lune logic tests, Rojo builds and Studio runs are recorded separately. Nothing in this file should be inferred from code generation alone.

## Environment

| Item | Value |
|---|---|
| Date | 2026-12-23 |
| Workspace | `C:\Users\pcuse\roblox game` |
| OS | Windows (win32), PowerShell |
| Roblox Studio | 0.751.0.7511598 (`version-f4c79f07a7ec40d0`) |
| Rojo | 7.8.1 (`tools\bin\rojo.exe --version` → `Rojo 7.8.1`) |
| Lune | 0.11.2 (`tools\bin\lune.exe --version` → `lune 0.11.2`) |
| Python | 3.12.10 (PDF extraction only) |
| Studio runtime tested? | **Play Solo only** — single client, desktop keyboard mode (`touchMode=false`), client area 1280×697. No mobile emulation, no Local Server multi-client, no real device. |

## T-000 — Baseline audit (2026-12-23)

| Check | Expected | Actual | Result |
|---|---|---|---|
| Workspace contents | Know whether existing work exists | `Get-ChildItem` returned 0 entries. | PASS (inspection) |
| PDF readable | Extract specification text | 5 pages extracted with `pypdf`; page-1 image written to `docs/reference/pdf_page1_1_FormXob...png`. | PASS |
| Git status | Repository state known | Not a repo at inspection; initialized locally at baseline (`54f20d6`). | PASS (inspection) |
| Tool availability | Identify present/missing CLI | git/python/node present; Rojo/Lune fetched into `tools/bin/`. | PASS (inspection) |
| Studio installed | Locate Studio binary | Found `version-f4c79f07a7ec40d0\RobloxStudioBeta.exe`. | PASS (inspection) |

## Test suites and results

| Suite | Command | Checks | Result |
|---|---|---|---|
| U-01 Config invariants (`spec_config`) | `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` | 8 | **PASS** |
| U-02 MatchSim movement / passing / stealing / loose balls (`spec_simulation`) | same | 14 | **PASS** |
| U-03 Scoring / clock / OOB / snapshots / roster (`spec_rules`) | same | 15 | **PASS** |
| U-04 BotBrain + bot-only full matches (`spec_bots`) | same | 8 | **PASS** |
| S-01 Luau syntax compile of every source file | same run | 14 | **PASS** |
| B-01 Rojo place build | `powershell -ExecutionPolicy Bypass -File scripts/build.ps1` | 1 | **PASS** |
| ST-01 Open built place in Roblox Studio | manual/automation | — | **PASS** (opened `build/BALL_HUNT.rbxlx` in Studio 0.751.0.7511598) |
| ST-02 Play Solo smoke test | Studio Play (F5) + log + screenshots | — | **PASS** (details in T-005/T-006) |
| ST-03 Device/aspect checks (mobile emulation, portrait, touch joystick, PASS button) | Studio Test → Device | — | **NOT RUN** |
| ST-04 Local Server multi-client check | Studio Test → Local Server | — | **NOT RUN** |
| P-01 Publish to Roblox | owner action | — | **NOT RUN** (owner-only) |

### T-001 — Automated suite (final code state, run after all edits)

Command: `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` (equivalently `.\tools\bin\lune.exe run tests/run`). Exit code 0.

**Result: `59 passed, 0 failed`.**

- **14 syntax compiles:** `src/client/{CameraController,Effects,Hud,InputController,init.client}.luau`, `src/server/{ArenaBuilder,BallFactory,CatFactory,MatchService,init.server}.luau`, `src/shared/{BotBrain,Config,MatchSim,Theme}.luau`.
- **8 config checks:** `Config.validate()` reports no problems; arena is an 80×45 pitch split into 16×9 tiles of 5; teams can field 3–5 cats; score line reachable inside movement bounds; Blue attacks +X / Red attacks −X; fixed camera fits 16:9, 21:9, 4:3 and 9:16 within limits; theme cat grids are 21×23 rows with valid keys and both palettes define every key; provisional rules are centralised and within sane ranges.
- **14 simulation checks (`spec_simulation`):** countdown → GO hands the ball to Blue slot 1; instant, diagonal-normalised movement with analog magnitude and deadzone; bot speeds for carrier/non-carrier; clamping (cats and ball never leave bounds, wrong-side runs do not score); pass aim selects the aligned teammate, ball flies at `PassSpeed` with lead; standing still uses facing; behind-aim falls back to nearest teammate; pass fails cleanly (no teammate in range / player not carrier); leads a moving receiver by `velocity × PassLeadSeconds`; intended teammate catches and self never catches own pass; opponent in the lane intercepts; touch takeover after GO grace then 0.65 s grace prevents instant ping-pong; teammates never steal; removing the carrier drops a live ball others can pick up; flight timeout bounces the ball loose.
- **15 rules checks (`spec_rules`):** Blue scores at +X, conceding Red restarts, positions reset; Red scores only at −X and own-side runs never score; steal at own end does not score while steal at their end can; score limit ends the match and `MatchOver` restarts with alternating kickoff; time expiry 0–0 is a Draw and next match alternates to Red; leader at full time wins; goal on the final tick counts and beats a Draw; snapshot reports held/flight/loose states; loose ball in the corner bounces off walls and the match continues; roster slots fill to five, reject overflow/duplicates/bad teams, reuse freed slots; `replaceEntity` keeps slot/position/velocity/facing/carrier link; `replaceEntity` reports errors for duplicate ids and missing sources; flight targeting a removed cat keeps flying and removing the passer is safe; `clearEntities` + `newMatch` gives a clean kickoff state; `update()` guards ignore zero/negative/non-number `dt`.
- **8 bot checks:** `BotBrain:predictBall` handles carrier, flight and loose-ball drag; bots idle unless phase is `Playing`; unpressured carrier runs toward the enemy goal; pressured carrier passes to an open teammate ahead and the receiver catches; both teams swarm a loose ball at bounded speeds; full bot-only 3v3, 5v5 and default-clock matches end legally and rematch cleanly.

### T-002 — Bot-only full-match observations (from the same final test run)

| Scenario | First match end | Result | Notable events |
|---|---|---|---|
| 3v3, 135 s cap | `score_limit` at 33.17 s sim time | Blue 0 – 3 Red (goals at 11.7, 22.4, 33.2) | pass 9, catch 6, intercept 3, steal 18, bounces 0, kickoffs 2, `new_match` 1 |
| 5v5, 135 s cap | `score_limit` at 44.35 s sim time | Blue 3 – 2 Red (goals at 5.6, 23.6, 28.2, 39.7, 44.3) | pass 33, catch 21, intercept 10, steal 14, bounces 4, loose 2, pickups 2, kickoffs 4, `new_match` 1 |
| Default rules (3v3, 120 s clock, first to 3) | `score_limit` at 33.2 s sim time | Blue 0 – 3 Red | Ends within regulation; rematch starts cleanly |

Pace caveat: these are bot-only simulations with `ReactionJitter = 0`; goals arrive fast. See `DECISIONS.md` §C for tuning knobs and `PROJECT_STATUS.md` for the human-playtest caveat.

### T-003 — Rojo build

Command: `powershell -ExecutionPolicy Bypass -File scripts/build.ps1` → `Built project to BALL_HUNT.rbxlx`, exit 0.

- Output: `build/BALL_HUNT.rbxlx`, **161,750 bytes**, SHA-256 `9A80DF5ED80664869307AA82E3AE50BEA9A3D8D8992CA56C9FB909A55AF635B1`.
- Verified by grep/read of the XML that this build contains the final scripts (`StealBackBlockSeconds`, `ChaseSpeedScale`, `UrgentChaseSpeedScale`, `Ready`, `PassTrail`, `CatRows`) and `<token name="Technology">4</token>` for `Lighting`.
- Servers/remotes/scripts mapping from `default.project.json`: `src/shared` → `ReplicatedStorage/BallHunt`, `src/server` → `ServerScriptService/BallHuntServer`, `src/client` → `StarterPlayer/StarterPlayerScripts/BallHuntClient`.
- The built `.rbxlx` is git-ignored and regenerated by the build command; it is not committed.

### T-004 — Static wiring audit (code review / grep, not runtime)

| Check | Actual | Result |
|---|---|---|
| `Hud` uses of `InputController` exports | `touchMode`, `canPass`, `joystick {active, originX, originY, dx, dy, …}`, `getPassReadiness`, `triggerPass`, `setActive` all exist in `InputController`. | PASS (static) |
| `Effects` trail path | `workspace.BallHuntArena/Ball/MatchBall/Body` matches names created by `ArenaBuilder`/`BallFactory`. | PASS (static) |
| `theme.*` keys referenced by `Hud`/`Effects` | All exist in `Theme.luau`. | PASS (static) |
| `self.x(` calls in `MatchService` | Only intended callback `self.onPass()`; the erroneous `self.promoteSpectators()` call was fixed (B-06). | PASS (static) |
| Effects/sound robustness | Built-in `rbxasset://sounds/...` paths only; failures guarded. Sound **audibility** not verified in Studio. | Static only |

### T-005 — Studio runtime: Play Solo smoke test (final build, 2026-12-23)

Setup: launched `RobloxStudioBeta.exe "C:\Users\pcuse\roblox game\build\BALL_HUNT.rbxlx"` (Studio PID 8264, separate from the user's unrelated Studio window, which was not touched). Waited for the place to load, clicked the Play button, waited through load and countdown, and captured the Studio window with a PowerShell/GDI helper.

**Server/client log — newest Studio session log (`%LOCALAPPDATA%\Roblox\logs\0.751.0.7511598_20261223T150546Z_Studio_F323E_last.log`):**

```
[FLog::CreatorOutput] [BallHunt] server ready (v0.1.0) - 1718 arena instances
[FLog::CreatorOutput] [BallHunt] client ready (touchMode=false)
```

No `FLog::CreatorError` lines and no `Stack Begin` blocks were present for this session.

**Observed in captured frames (files in `docs/media/`):**

| Evidence file | Run / build | What the frame shows | Result |
|---|---|---|---|
| `studio_countdown.png` | PID 8264, final build (161,750 B) | Client view inside Studio: full green checkerboard pitch with fences, goals, trees, cherry blossoms, paths; HUD `BALL HUNT • MATCH 2`, `BLUE 0`, `RED 0`, `2:00`; big countdown `1` over `RED KICKOFF`; `RED KICKOFF` chip; confetti; both teams of pixel cats with `YOU` and `BALL` markers; `PASS (SPACE)` button and `WASD/ARROWS MOVE  SPACE PASS` hint. | PASS |
| `studio_go_kickoff.png` | PID 8264, final build, synthetic-input run (`movetest_before.png`) | `BALL HUNT • MATCH 12`, `2:00`, 0–0, big `GO!` overlay, `RED BALL` chip; Red kickoff cat at centre marked `YOU`/`BALL`; Blue/Red cats at formation spots; `PASS` button and hints. | PASS |
| `studio_pass_in_flight.png` | PID 8264, final build, after holding `D` ~3 s with a Space tap mid-hold (`movetest_after2.png`) | `MATCH 12`, clock advanced to `1:57`, score 0–0; tip banner `CUT OUT THE PASS!`; chip `RED PASS`; the `YOU` cat is now at the right flank near the Red goal instead of the centre spot; ball and other cats moved. | PASS (smoke observation) |
| `studio_inplay_match.png` | Earlier Studio run (PID 4756, 160,980-byte build; only `tryAdmitHuman` slot choice differed) (`smoke2_play1.png`) | Live match `MATCH 2`, clock `1:55`, `BLUE 0 – RED 2`, `BLUE BALL` chip, tip `SUPPORT THE CARRIER • GET OPEN AHEAD OF THE BALL`, floating `STEAL!` label, `BALL` marker on a Blue cat and `YOU` marker on a Red cat, pixel cats and ball on pitch. | PASS |
| `studio_match_over.png` | PID 8264, final build, earlier moment of the Play Solo session (`smoke3_move.png`) | `MATCH 7`, clock `1:28`, `BLUE 3 – RED 2`; `BLUE WINS!` banner; `FULL TIME` chip; result panel `FULL TIME / BLUE 3 – 2 RED / NEXT MATCH IN 1s`; confetti; `NEXT MATCH SOON`. | PASS |

Taken together these frames confirm, in real Roblox Studio on the built place: the server builds the arena (1718 instances), the client joins and receives snapshots, bots spawn and move, the HUD tracks score/clock/possession/tips, countdown/GO/kickoff/goal/result/auto-rematch phases render (`MATCH 2` → `MATCH 7` → `MATCH 12`), event feedback (`STEAL!`, `RED PASS`, `RED KICKOFF`, `FULL TIME`) fires, and the local `YOU` cat responds to injected keyboard movement while the console shows no script errors.

### T-006 — Studio synthetic keyboard input (smoke, not an automated assertion)

Studio's Output window cannot be typed into while Play is running without extra plugins, so input was injected at the OS level with `user32!keybd_event` from a hidden PowerShell helper after bringing Studio to the foreground.

- First attempt failed with a PowerShell cast error (`Cannot convert the "System.Object[]" value … to type "System.Byte"` in the helper); no keys were sent. The helper was fixed to use `[Convert]::ToInt32($hex, 16)`.
- Second attempt: held virtual key `D` (`0x44`) for 3000 ms, with a Space (`0x20`) tap (90 ms) at 1500 ms, then released. Frames before/during/after were captured.
- Observed: the `YOU` cat moved from the centre kickoff spot to the right flank, the clock advanced from `2:00` to `1:57`, and the HUD displayed `RED PASS` with the "CUT OUT THE PASS!" tip. This is consistent with keyboard movement reaching the server through `InputController` → `Move` and the pass path being exercised. It is **smoke evidence**, not a deterministic input test; touch input and the on-screen PASS button were not exercised.

## T-007 — Bugs found and fixed

| ID | Date | Severity | Description | Fix / verification | Status |
|---|---|---|---|---|---|
| B-01 | 2026-12-23 | High (rules validation) | `Config.validate()` had an inverted reachability check for `ScoreLineInset` / `BoundsInsetX`, so a valid config failed or an unreachable line passed. | Corrected comparison; `spec_config` "Score line is reachable inside the player movement bounds" passes. | FIXED |
| B-02 | 2026-12-23 | Medium (sim) | `MatchSim.removeEntity` wiped the carrier's `pickupBlockedId`, allowing a removed carrier's ball to be picked up too early. | Preserve/clear correctly; `spec_rules` "loose ball: removing the carrier drops a live ball…" passes. | FIXED |
| B-03 | 2026-12-23 | High (bot runtime) | `BotBrain.predictBall` defined with dot but called with colon, so `self` was `nil` / arguments shifted. | Declared as method; `spec_bots` "BotBrain:predictBall handles carrier, flight and loose-ball drag" passes. | FIXED |
| B-04 | 2026-12-23 | Test-only | Several test-harness mismatches (`spec_config` row parsing, `spec_simulation` pass-lead expectation, `spec_rules` run duration/Draw timing/position, `spec_bots` call sites and loose-ball/bounce assertions). | Tests corrected to match the specified rules; full suite green. | FIXED |
| B-05 | 2026-12-23 | High (gameplay) | Bot-only matches showed near-endless steal ping-pong (177 steals, 0 goals in one 3v3 probe) and later (with `ChaseSpeedScale = 0.85`) zero steals in a 4v4 probe; carrier/chaser speeds were mismatched. | Added provisional steal-back lockout (O-14), carrier speed edge and urgent chase in own half (O-15), mirror-friendly formation, bot sideline dodge tuning, and lowest-slot bot replacement (O-16); verified via repeated bot simulations and the final test log (T-002). | FIXED (provisional tuning) |
| B-06 | 2026-12-23 | Blocker (Studio runtime) | Studio server error `ServerScriptService.BallHuntServer.MatchService:315: attempt to index nil with 'humanOrder'` — `self:promoteSpectators()` was called with a dot in `onPlayerAdded`. | Changed to colon call; next Studio run logged only the two `[BallHunt]` ready lines with no error. | FIXED |
| B-07 | 2026-12-23 | Blocker (verification) | An earlier Studio Play view showed only sky because the build was a stale 48 KB placeholder with no working scripts/arena. | Rebuilt from final sources (`scripts/build.ps1`, 161,750 B) and re-ran Studio; live game rendered and ran (T-005). | FIXED |
| B-08 | 2026-12-23 | Low (Studio UX) | Placing the build prompted a legacy Lighting technology migration. | `default.project.json` now emits `Lighting.Technology = Future` (`<token name="Technology">4</token>` in the build). | FIXED |
| B-09 | 2026-12-23 | Test helper only | Keyboard-injection helper threw a PowerShell byte-cast error and sent nothing. | Helper fixed (`Convert::ToInt32`), rerun succeeded (T-006). Not part of the repo. | FIXED |

## Not run / remaining verification

- **ST-03 Device checks:** Studio Test → Device for phone landscape/portrait; joystick drag, PASS button, safe-area layout, HUD at narrow aspect ratios. Not performed.
- **ST-04 Multi-client:** Studio Test → Local Server with 2–3 players; even team split, bot replacement on join/leave, spectator overflow, human passing/stealing/scoring against bots in a network session. Not performed.
- **Audio:** sound assets referenced are built-in Studio files; audible playback not verified in captured frames.
- **P-01 Publishing:** not performed; owner-only.

---

# Part II — 3D Redesign testing (Master Prompt v2)

## T-008 — Stage 1 automated tests (2026-12-24)

Command: `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` (Lune via `tools\bin\lune.exe run tests/run`).

Result: **94 passed, 0 failed**.

- **Syntax compile:** every `.luau` under `src/` compiles (12 files, including new `CameraMath`, `LobbyLogic`, `Matchmaking`, `SpriteData`).
- **Config, camera and theme (8):** validate clean; 160×96 = 20×12 tiles of 8; modes 1..5 with `MinTeamSize=1`; score line 78.8 reachable inside maxX 79 / maxZ 46.8; third-person camera + kick tunables sane; Lobby/Hall/Matchmaking coherent; legacy `Theme.CatRows` intact; provisional rules in range.
- **World: camera math, lobby portal and hall zones (8):** orbit offsets at yaw 0/±90 and pitch 30°; pose; camera-relative move vectors for yaw 0/−90 with preserved length; pitch clamps + follow smoothing + match default yaw (Blue −90 → +X, Red +90 → −X); ball aim bias; lobby step/clamp/NaN robustness; portal trigger edges; hall ↔ world round trip.
- **Sprites: generated pixel-art data (6):** cat grids 48×58; 32 cat frames exist (5 actions × counts 3/4/3/3/3 × front/back), all rectangular and palettes complete for both teams; Blue/Red palettes complete with distinct fur; 3 ball frames 40×34 complete; 16 required UI/effect icons complete under `IconPalette`.
- **Matchmaking (10):** capacities 2×mode; join/leave/duplicate/bad-mode; queue_full with real players; bot backfill after 8 s with `" [BOT]"` names and no bots in empty queues; backfill disabled waits forever; stadium busy keeps ready queue (`stadium_busy`); FIFO across modes; real player swaps a waiting bot; `getAllInfo`/`clear`.
- **Simulation / rules / bots:** existing 45 checks pass on the 160×96 pitch after time-based movement durations.
- **Kick (9):** guards (not playing/not carrier/cooldown); aim from normalized input or facing with `kick` event; attribution expiry after `KickFlightSeconds`; kick goal once for kicker's team (`viaKick`), no double score, conceding restart; back-wall-inside-goal edge case; own-end kick never scores and clears attribution; teammate/opponent pickups clear attribution; kicker self-pickup block then regains.

### Studio API probe (T-008b)

Place `%TEMP%\opencode\probe\probe.rbxlx` (Rojo-built), Studio 0.751, Play Solo, log `0.751.0.7511598_20261224T160353Z_Studio_82666_last.log`:

| API | Result |
| --- | --- |
| `AssetService.CreateEditableImage` / `:CreateEditableImage({Size=Vector2.new(4,4)})` | OK → `EditableImage` |
| `EditableImage:WritePixels` / `:ReadPixels` | **not a valid member** in this build |
| `EditableImage:WritePixelsBuffer` / `:ReadPixelsBuffer` | functions present |
| `Content.fromObject(img)` | OK |
| `ImageLabel.ImageContent = Content.fromObject(img)` | OK (`Content{SourceType=Object, Object=EditableImage}`) |
| `Enum.ResamplerMode.Pixelated`, `ImageLabel.ResampleMode = Pixelated` | OK |
| `GuiService:GetGuiInset()` | `0, 0` in Studio Play Solo |

**Decision impact:** sprite rendering uses `EditableImage:WritePixelsBuffer` (RGBA bytes) + `Content.fromObject` + `ImageContent` + `ResampleMode.Pixelated`; upright part billboards also stay as the documented fallback.

## Not run — Part II at this point

- In-game rendering of sprites in Studio (Stage 2 viewer) — NOT RUN yet.
- Mobile/device emulation, physical mobile device, Local Server multi-client — NOT RUN (will be attempted in Stage 9).
- Visual approval checkpoint for cats/ball — PENDING owner response (Stage 2).

## T-009 — Stages 3–8 Studio Play Solo evidence (2026-12-25, PC window 1280×697)

Studio 0.751, place `build/BALL_HUNT.rbxlx`, Play Solo, "Current device" desktop plus one phone emulation check.

Screens inspected and saved under `docs/media/stage3_9/`:

| File | Observed |
| --- | --- |
| `stage3_menu.png` | Main menu on join: BALL HUNT wordmark with rugby ball, blue and red hero cats, Play / Settings / Profile buttons, tagline. |
| `stage4_lobby.png`, `stage6_lobby_pad.png` | 3D lobby: "YOU" blue cat (front/back pixel art), glowing PLAY portal, signs, spawn pad, trees/hedges/fences, bottom instruction "Walk into the glowing PLAY portal to enter the Matchmaking Hall". |
| `stage5_hall_before_header_fix.png` | Matchmaking hall overlay BEFORE the fix: title, subtitle, five mode cards 1v1–5v5 with cat-face pairs, queue counts 0/2 … 0/10, JOIN QUEUE buttons, BACK TO PLAZA. Defect seen: Roblox top-bar buttons cover the Back button, title and subtitle; "YOU" tag sits over a card (fixed 2026-12-26, see T-011). |
| `stage5_hall_after_header_fix.png` | Matchmaking hall overlay AFTER the fix (2026-12-26 play-through: menu → Play → lobby → walk into PLAY portal → hall): top-bar buttons in their own strip at the top, Back button and "MATCHMAKING HALL" title directly below them, subtitle under the title, no floating "YOU" tag, blue cat on the hall floor behind the floor area, five mode cards 1v1–5v5 with JOIN QUEUE buttons. Cosmetic note: the subtitle crosses the 3D wall signage text behind it. |
| `stage7_match.png` | Stadium match third-person view: scoreboard with cat faces + scores + timer (1:50), "YOU" blue cat at centre on the 160×96 checkerboard pitch, stands, crowd, banners, trees, KICK (E) and PASS (SPACE) buttons, control hints. |
| `stage9_iphone17pro_lobby.png` | Studio device emulation "iPhone 17 Pro" landscape: lobby renders inside the phone frame with the Roblox top bar. |

Logs: Studio server log lines `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`, `[BallHunt] match started mode=1v1 players=1` were seen in the server log of the same build (fallback run, see T-010). Studio-side errors in the logs belong to Roblox built-in plugins (`sabuiltin_Assistant`, `CoreGui` TopBar), not to `BallHuntServer`/`BallHuntClient`.

**Not verified:** touch joystick/buttons in a match, phone portrait/tablet match layout, Local Server multi-client, result overlay in this exact build, audible sound, live published place.

## T-010 — Published-place sprite fallback (2026-12-25, PASS in Studio)

- Problem: published game showed a blue square with "B" instead of the blue cat. Root cause: `EditableImage` blocked in published places without owner ID-verified *Allow Mesh / Image APIs*; old fallback drew a team colour card with the first letter of the team.
- Fix: `SpriteFactory` fallback draws the real pixel grid as pooled `Frame`s.
- Test: temp place (outside repo) from the same source + server script setting `Workspace:SetAttribute("ForceSpriteFallback", true)`; Studio Play Solo, log `0.751.0.7511605_20261225T231029Z_Studio_8F1FB_last.log`.
  - Log: `[FallbackTest] ForceSpriteFallback set`; `[BallHunt] server ready (v0.2.0) — 2107 world instances`; `[BallHunt] client ready`; `[BallHunt] match started mode=1v1 players=1`; no errors from `BallHuntClient`/`SpriteKit`.
  - Screenshot `docs/media/fallback_pixels_studio.png`: blue cat under "YOU", red bot cat, HUD team faces and KICK/PASS buttons all as pixel art; no "B" card.
- Published live place not tested (owner-only publishing).

## T-011 — Automated checks and hall header fix (2026-12-26)

- `./tools/bin/lune.exe run tests/run` → **110 passed, 0 failed**.
- `./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx` → OK, 451,313 bytes, SHA-256 `cad82b39c87086010b73d1325d8e440f95a6b4cf7cba58837e4cd9a6d8ad11a5`.
- Changes: `ModeSelectGui:relayout()` moves Back button/title/subtitle below the Roblox top-bar strip (landscape y=70/74, portrait y=76/152/214, portrait cards from y=272). `WorldRenderer:setNameTagsEnabled` hides floating name tags in the hall.
- Result at that time limited to compile + unit tests + build.
- **Studio re-check (2026-12-26, PASS):** opened `build/BALL_HUNT.rbxlx` (451,313 bytes) in Studio 0.751 Play Solo, desktop "Current device", log `0.751.0.7511605_20261226T114435Z_Studio_9F65E_last.log`. Steps: Play Solo (F5) → main menu → click Play → lobby → hold W to walk into the PLAY portal → hall. Log lines: `[BallHunt] server ready (v0.2.0) — 2107 world instances` at 11:51:36Z, `[BallHunt] client ready` at 11:51:39Z. No errors from `BallHuntServer`/`BallHuntClient`; the only error lines in the log are Roblox built-in (`HangMonitor`, `BackendConfigCacheManager`) and a 400 from a dev HTTP trace.
  - Observed in `docs/media/stage3_9/stage5_hall_after_header_fix.png` (cropped and zoomed to inspect the top area): Roblox top-bar icons end at about y=255 of the window; the Back button and "MATCHMAKING HALL" title start at about y=295 and the subtitle at about y=328, so all three are clear of the top bar. No "YOU" tag is drawn anywhere in the hall. The blue cat stands on the hall floor between the wall signs and the mode cards and covers no card. All five mode cards, queue counts (0/2 … 0/10) and JOIN QUEUE buttons are readable.
  - Minor: the subtitle line sits over the 3D hall wall sign text in the background, so contrast there is a little noisy (text is still on top and readable). Not changed.
  - Not re-checked: portrait/list layout on a phone emulation or device.

## T-012 — Goal Celebration & Kickoff Reset (UPDATED PDF §15), 2026-12-26

Build: `build/BALL_HUNT.rbxlx` 463,265 bytes, SHA-256 `280d13de2fbb8a3ef3d5f41897ee2cbf6df3b28cbc76c0923725c5a5a0148d94`. Studio 0.751.0.7511605, Play Solo, PC window 1280×697.

| Check | Expected | Actual | Result |
|---|---|---|---|
| Lune suite after goal reset changes | all pass | **115 passed, 0 failed** | PASS |
| Goal awarded once; score updates on the goal event and in the snapshot | 1 point | 1 point, `goal` event + `scores` in snapshot | PASS (auto + Studio: 0–1 after Red goal) |
| Phase order `Playing → GoalCelebration → KickoffReset → Playing` | exact order, one `goal_reset` per goal | matches (`spec_goal_reset`) | PASS (auto + Studio) |
| Celebration: GOAL! banner + team message | visible | `GOAL!` (red tint) + `RED SCORED!`, confetti, 1:55 clock frozen | PASS (Studio, `gu_60.png` → saved preview) |
| Ball moved to centre, zero velocity, no carrier | (0,0) | `spec_goal_reset` asserts `ball.x/z = 0`, carrier nil | PASS (auto); Studio shield frame shows ball at centre under the shield |
| 3 s countdown synchronised from the server snapshot | 3 → 2 → 1 | Studio frames show `3s`, `2s`, `1s` with "No one can reach the ball!"; `spec_goal_reset` checks `goalReset.remaining` starts at 3 and falls to ~1.5 after 1.5 s | PASS (Studio + auto) |
| Shield: cyan circular protected zone at centre | visible during reset only | cyan glowing circle/wall visible during reset frames, hidden in celebration and after resume | PASS (Studio frames) |
| Players cannot enter circle or use ball during reset | blocked | server freezes inputs, clamps every cat to ≥ radius + 0.4, pushes a teleported cat out, rejects pass/kick, scoring code not reached (`spec_goal_reset`) | PASS (auto); Studio shows both cats at reset spots outside the circle |
| Fair reset positions for 1v1–5v5 | mirrored, spaced | `spec_goal_reset` checks mirrored X/Z, ≥ radius + 0.4 from centre, pairwise ≥ 2 studs for all 5 sizes | PASS (auto) |
| Resume: protection removed, conceding team restarts, clock resumes | Playing, ball to conceding slot 1 | `spec_goal_reset`, `spec_rules`; Studio frame at 1:54 shows KICK/PASS available, score 0–1, play resumed | PASS (Studio + auto) |
| Repeated goals for both teams | each goal resets correctly | `spec_goal_reset` (Blue, Red, Red, Blue) | PASS (auto) |
| Match-ending goal skips reset | MatchOver only | `spec_goal_reset` | PASS (auto); Studio 0–3 goal went straight to result overlay |
| Roster replace / late join during reset | no freeze, no duplicate ball | `spec_goal_reset` | PASS (auto); runtime multi-client NOT RUN |
| Studio Output errors from game scripts | none | log has only Roblox built-in errors (HttpTraceError 400 / telemetry); `[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`, `[BallHunt] match started mode=1v1 players=1`, `[BallHunt] match ended mode=1v1` | PASS |
| Multi-client Local Server (2 clients see same countdown/score/positions) | consistent | not run | NOT RUN |
| Phone/tablet touch match + portrait goal overlay | usable | not run | NOT RUN |
| Published place with this build | works live | owner-only publish not done | NOT RUN |
