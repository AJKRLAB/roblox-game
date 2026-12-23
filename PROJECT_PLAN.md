# BALL HUNT — Project Plan

> Status: **DELIVERED FOR OWNER REVIEW (2026-12-23)** · Baseline created 2026-12-23 · Owner of open gameplay decisions: Abdeljabar Karaouan1 (per brief)
>
> This plan was written before implementation. Task status is tracked as `TODO`, `IN PROGRESS`, `BLOCKED`, `DONE`, `PARTIAL`, or `NOT RUN` — a task is only `DONE` when its acceptance check has actually been run and recorded in [TESTING.md](TESTING.md). "PARTIAL" means part of the acceptance check ran and passed while a named piece (usually mobile/device or live multi-client) did not. Current results are summarised in [PROJECT_STATUS.md](PROJECT_STATUS.md).

## 1. Goal and definition of done

Deliver **BALL HUNT**, an original Roblox game in which two teams of cute pixel-art cats (Blue vs Red) play a top-down, rugby-style ball game on a bright checkered pitch. The team holding the ball attacks the opposite scoring line; carriers can pass to teammates, opponents steal by touching the carrier, and reaching the opponent's line with the ball scores. The experience must work on PC and mobile, be understandable to another AI agent, and be backed by an honest test and decision record.

**Definition of done for this delivery**
- A Roblox place file can be built from source with one command and opens in Roblox Studio. — ✅ built with `scripts/build.ps1`; opened in Studio.
- The arena is built first and is visibly complete (checkerboard field, fences, goals, trees, cherry blossoms, 2D-looking top-down camera). — ✅ seen in Studio Play Solo (`docs/media/studio_*.png`).
- The core loop is playable end to end with 3–5 cats per team: move, pass, steal on touch, attack-direction flip, score, reset, timer, result, rematch. — ✅ rules verified by Lune tests; single-client PC loop observed in Studio.
- HUD shows both scores, match timer, possession, team identity, contextual tips, countdown, goal announcements and result. — ✅ observed in Studio at one PC window size.
- PC (WASD/arrows + Space) and mobile (joystick + Pass button) controls exist. — PC verified at smoke level in Studio; **mobile touch not runtime-verified**.
- Automated tests exercise rules and full bot matches; build and syntax checks pass. — ✅ 59/59.
- Studio evidence is recorded honestly. Anything not verified in Studio is labelled as such. — ✅ `TESTING.md`.
- `README.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, `WORK_LOG.md`, `DECISIONS.md`, `TESTING.md`, `HANDOFF.md` are current. — ✅ finalised with this delivery.

**Delivery result (2026-12-23):** PC/Play Solo scope delivered and verified; mobile/touch, other viewports, live multi-client and publishing remain open — see [PROJECT_STATUS.md](PROJECT_STATUS.md).

## 2. Repository and environment audit (2026-12-23)

| Item | Finding |
|---|---|
| Working directory | `C:\Users\pcuse\roblox game` was **empty** and not a git repository. |
| Spec sources | `C:\Users\pcuse\continue to watch work\eed8088a-...txt` (agent instructions) and `BALL_HUNT_Project_Brief_and_AI_Prompt.pdf` (5 pages, read with pypdf). |
| Visual reference | PDF page 1 image extracted to `docs/reference/`; three user images in the prompt show the title/HUD concept, gameplay screenshot and infographics. Treated as **style direction only**, not asset sheets. |
| Roblox Studio | Installed at `%LOCALAPPDATA%\Roblox\Versions\version-f4c79f07a7ec40d0\RobloxStudioBeta.exe` (0.751.0.7511598). An existing unrelated Studio window ("Place1") was open and was not touched. |
| CLI tooling | `git 2.54`, `python 3.12`, `node 22` available. Rojo, Lune, Luau CLI, Wally, Selene and StyLua were missing; **Rojo 7.8.1** and **Lune 0.11.2** were pinned/fetched into git-ignored `tools/bin/`. |
| Network | GitHub reachable; Rojo v7.8.1 and Lune v0.11.2 Windows x64 binaries fetched into `tools/bin/`. |
| Assets | No uploadable Roblox asset IDs exist. Art is **original and code-built** from native Roblox parts plus a generated preview; no copyrighted cats, sprites or third-party assets. |
| Open decisions | Brief leaves duration, win condition, bot fill, matchmaking and exact out-of-bounds restart open. The autonomous brief asked for a finished result, so configurable **provisional** defaults were implemented and are explicitly flagged as awaiting owner approval in [DECISIONS.md](DECISIONS.md). |

## 3. Chosen architecture (as implemented)

```
Roblox DataModel (built by Rojo)
├── Lighting                                Technology = Future (no legacy-lighting migration prompt)
├── ReplicatedStorage/BallHunt/            (src/shared)
│   ├── Config            provisional, central tunables + validate()
│   ├── MatchSim          pure Luau rules/simulation, no Roblox APIs (unit-testable in Lune)
│   ├── BotBrain          pure bot decision logic, no Roblox APIs
│   ├── Theme             palette, fonts and pixel-grid cat data
│   └── Remotes           Move, Pass, StateSync, MatchEvent, Notice, Ready (created at runtime)
├── ServerScriptService/BallHuntServer     (src/server, init.server.luau + modules)
│   ├── ArenaBuilder      builds the entire map from anchored Parts, runs first (1718 instances)
│   ├── CatFactory        original 3D pixel-art cat models from a pixel grid
│   ├── BallFactory       original football model
│   ├── MatchService      Roblox adapter around MatchSim: roster, bots, visuals, remotes
│   └── init.server       boot order + Heartbeat loop (60 Hz sim, 20 Hz StateSync)
├── StarterPlayerScripts/BallHuntClient    (src/client, init.client.luau + modules)
│   ├── CameraController  fixed overhead camera fitted to PC/mobile aspect ratios
│   ├── InputController   keyboard + touch joystick + Pass (30 Hz Move sends)
│   ├── Hud               responsive HUD, overlays, tips, pass button, spectator overlay
│   └── Effects           sounds, particles, announcements, world markers
└── PlayerGui (runtime)
```

### 3.1 Gameplay plane and rules boundary

- The pitch is a flat plane at `Y = 0`, 80 studs long (X) × 45 studs wide (Z). Blue defends `-X` and attacks `+X`; Red defends `+X` and attacks `-X`.
- Players do **not** spawn Roblox avatars (`CharacterAutoLoads = false`). Each participant is represented by an anchored cat model that moves only on the X/Z plane, so there is no jumping, falling or 3D drift.
- The camera is `Scriptable` and looks straight down with a fixed pitch (38° FOV); its height is calculated from viewport aspect so the arena fits on landscape phones, portrait screens and PC.
- `MatchSim` is the single source of truth for phases, timer, scores, positions, pass flight, catches, steals, out-of-bounds clamping and restarts. The server is authoritative and never trusts client positions: clients send only a movement vector and a pass request.
- `BotBrain` only proposes a movement vector and a pass intent; it goes through the same `MatchSim` API as humans.

### 3.2 Match lifecycle (provisional defaults stored in `Config`)

`Countdown (3s) → Playing → [GoalPause (2s) → Playing]* → MatchOver (6s) → new match Countdown`

- Match clock: 120 seconds, counts down only in `Playing`.
- Goals: first to 3, or the leader when the clock reaches 0; a tie at 0 is a draw; a goal on the final tick counts.
- After a goal the conceding team restarts with the ball after a short goal pause.
- After `MatchOver`, scores reset and a fresh match starts automatically while players remain; kickoff alternates each match.
- Every undecided value is a marked provisional setting in `Config.luau` and `DECISIONS.md`.

### 3.3 How the brief's open questions are handled

Because the executing instruction was to work autonomously and deliver a finished result, each open item received a **provisional, configurable** answer. These are not represented as owner-approved rules. They are listed in `DECISIONS.md` with alternatives so the owner can confirm or change them. No paid services, external accounts or publishing actions were taken.

## 4. Phases, tasks, dependencies and acceptance criteria

Effort is an estimate in focused work units (1 unit ≈ half a day), not elapsed calendar time. Status reflects checks actually run (see `TESTING.md`).

### Phase 0 — Audit, plan and documentation baseline
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P0.1 | Inspect workspace, attachments, environment and tooling | — | 0.5 | Findings recorded in plan/README; PDF text + embedded reference extracted. | **DONE** |
| P0.2 | Write `PROJECT_PLAN.md` and initial documentation set | P0.1 | 1 | All seven mandatory docs exist; status honestly 0% NOT STARTED before implementation. | **DONE** |
| P0.3 | Initialise git, `default.project.json`, `.gitignore`, pinned tool bootstrap, build/test scripts | P0.2 | 1 | `git status` clean after baseline commit; scripts are documented. | **DONE** (baseline `54f20d6`; delivery commit follows) |
| P0.4 | Fetch pinned Rojo + Lune binaries | P0.3 | 0.5 | `rojo --version` and `lune --version` succeed from `tools/bin/`. | **DONE** (Rojo 7.8.1, Lune 0.11.2) |

### Phase 1 — Map first (arena prototype)
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P1.1 | Define arena dimensions and 2D-looking style tokens | P0.4 | 0.5 | Shared constants produce an 80×45 field, overhead composition, clear Blue/Red ends. | **DONE** (`spec_config`) |
| P1.2 | Build checkerboard pitch, base, boundaries and ground markings | P1.1 | 1 | 16×9 checker tiles, white boundary, halfway line, centre circle, goal-line glows. | **DONE** (seen in Studio) |
| P1.3 | Build wooden fences, team ends/goals, flags and team-color paw emblems | P1.2 | 1 | Fence encloses pitch with posts/rails; left end reads Blue, right end reads Red; scoring ends visible from camera. | **DONE** (seen in Studio) |
| P1.4 | Build garden dressing: paths, trees, cherry blossoms, bushes and flowers | P1.3 | 1 | Environment frames the pitch without obstructing play; camera view shows greenery/pink blossom border. | **DONE** (seen in Studio) |
| P1.5 | Fixed overhead camera that fits PC/mobile/portrait | P1.1 | 1 | CameraScriptable, fits pitch on 16:9, 21:9, 4:3 and portrait viewports with no UI overlap on critical field. Verified in Studio or explicitly not. | **PARTIAL** — camera fit math unit-tested for 4 aspects and PC Studio view observed; phone/portrait Studio framing not run |
| P1.6 | World lighting and visual checkpoint | P1.2–P1.4 | 0.5 | `rojo build` succeeds; map is viewable in Studio play session with screenshot evidence. | **DONE** (Play Solo, `docs/media/studio_*.png`) |

### Phase 2 — Characters, ball and movement
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P2.1 | Design original Blue/Red top-down pixel cat sprites and preview | P1.1 | 1 | Original grids committed; distinct teams; cute, readable silhouette; preview image generated. | **DONE** (`Theme.luau` grids, `docs/media/sprite_preview_wip.png`) |
| P2.2 | `CatFactory` builds anchored voxel cats from grids | P2.1 | 1 | Each cat model has a root, shadow, ~50–70 anchored parts, team palette; creation < 50 ms where testable. | **DONE** for model/parts/palette seen in Studio; per-cat creation timing not benchmarked |
| P2.3 | `BallFactory` builds an original football with visibility light | P2.2 | 0.5 | Ball reads as football from overhead; has shadow, stripe ends and laces; no external assets. | **DONE** (seen in Studio) |
| P2.4 | Pure `MatchSim` movement, team slots, clamping, facing and update loop | P0.4 | 1.5 | Unit tests: speed, diagonal normalisation, X/Z clamping, facing, 3/5 slots. | **DONE** (`spec_simulation`, `spec_rules`) |
| P2.5 | Server roster: spawn/despawn cat visuals, ball visual follows sim | P2.2–P2.4 | 1.5 | Heartbeat loop syncs visuals and attributes; client receives snapshots. | **DONE** (Studio runtime; log + frames) |
| P2.6 | Client fixed camera/input skeleton drives local player | P1.5, P2.5 | 1 | Local PC keyboard movement moves the correct cat in Studio; multiples of players get one cat each. | **DONE for single local player** (injected `D` moved `YOU` in Studio, `TESTING.md` T-006); multiple players covered by P5.4 (not run) |

### Phase 3 — Core mechanics
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P3.1 | Passing: aim selection, target leading, flight, catch, interception, pass cooldown | P2.4 | 2 | Unit tests for target selection, successful catch, opponent interception, failed pass, cooldown; no accidental self-catch. | **DONE** (`spec_simulation`) |
| P3.2 | Touch stealing with grace window and carrier transfer | P3.1 | 1 | Unit test: opponent within steal radius gains ball; teammate does not; grace blocks ping-pong; new carrier attacks opposite way. | **DONE** (`spec_simulation`; plus provisional 1.1 s steal-back lockout) |
| P3.3 | Scoring at correct attacking line, Blue/Red symmetry, kickoff to conceder | P3.2 | 1 | Unit tests: Blue only scores at +X, Red only at −X; own-goal-side steal does not score; reset places carrier correctly. | **DONE** (`spec_rules`) |
| P3.4 | Out-of-bounds policy: clamp players, bounce rolling ball, no loss/end | P3.3 | 1 | Fuzz/unit tests: positions never exceed bounds; ball stays within bounds; match continues after pass out. | **DONE** (corner-bounce + clamping tests in `spec_simulation`/`spec_rules`; not fuzzed) |
| P3.5 | Match clock, phases, score limit, draw/winner, rematch | P3.4 | 1.5 | Unit tests for countdown, time expiry, score limit, goal pause, post-match reset, next kickoff. | **DONE** (`spec_rules`) |
| P3.6 | BotBrain fills squads and plays by the same rules | P3.5 | 2 | Full bot-only 3v3 and 5v5 matches terminate with legal scores, at least one possession change and no OOB; tuned for competitive, watchable play. | **DONE (automated)** — 3v3, 5v5, default clock; human playtest for balance still recommended (provisional tuning) |

### Phase 4 — HUD, UI, feedback and controls
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P4.1 | Responsive HUD shell: score pills, scores, title, timer, possession chip, tip banner | P2.6 | 1.5 | HUD reads Blue left / Red right, score and clock update from snapshots; fits 1366×768 and emulated phone sizes. | **PARTIAL** — observed/working at 1280×697 PC client area; other sizes not observed in Studio |
| P4.2 | On-screen joystick + Pass button (mobile) and WASD/arrows + Space hints (PC) | P4.1 | 1.5 | Touch sends normalized move vector; Pass triggers once; keyboard keys work; PC hints are clear. | **PARTIAL** — PC hints + PASS button visible and keyboard path smoke-tested in Studio; touch joystick/PASS button not runtime-verified |
| P4.3 | Countdown, GO, GOAL, result panel, spectator overlay, pass-failure tip | P4.1, P3.5 | 1.5 | Overlays match phases; result shows winner and score; next match clears overlays. | **DONE for countdown/GO/goal state/result/rematch** (Studio); spectator overlay only static-audited |
| P4.4 | Client effects: sounds, goal confetti, carrier arrow, local-player marker, score pulse | P4.2, P4.3 | 1 | Events trigger non-blocking feedback; built-in sounds only; no errors if a sound fails; markers project correctly. | **PARTIAL** — confetti, markers, floating labels seen in Studio; audible sound output not verified |
| P4.5 | UI polish pass: rounded gradients/strokes, safe area, adaptive scale | P4.1–P4.4 | 1 | Elements do not overlap at tested viewports; mobile controls stay in thumb zones. | **PARTIAL** — checked at one PC window size; phone/tablet layouts not verified |

### Phase 5 — Multiplayer, balancing and polish
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P5.1 | Dynamic human join/leave with bot replacement and team balancing | P3.5, P2.5 | 1.5 | Unit/service reasoning + code checks: humans split evenly, slots reused, leaving mid-match restores a bot, carrier removal produces a loose ball safely. | **PARTIAL** — implemented and static-audited; sim-level replace/remove/clear tested; no live join/leave run |
| P5.2 | Spectator overflow handling (teams above 5 humans/team) | P5.1 | 0.5 | 11th+ human gets a spectator overlay instead of breaking the match; slot opens on leave/rematch. | **PARTIAL** — implemented + static audit only |
| P5.3 | Performance and robustness pass | P2–P4 | 1 | Instance counts sane; no per-frame instance creation; heartbeat loop uses pcall/error visibility; remote payload small. | **DONE** — 1718 arena instances logged in Studio; state sync 20 Hz, payload small; code-reviewed |
| P5.4 | Live/multiplayer Studio check if environment allows | P5.1–P5.3 | 1 | Local server with 2 clients checked, or explicitly recorded as not performed with manual steps. | **NOT RUN** — recorded with manual steps in `HANDOFF.md` §8–§9 |
| P5.5 | Known-issues triage and bug fixes | all | 1 | Every discovered bug is fixed or listed with severity and next action. | **DONE** — B-01…B-09 fixed (`TESTING.md` T-007) |

### Phase 6 — Release preparation and handoff
| ID | Task | Depends on | Effort | Acceptance criteria | Status |
|---|---|---|---|---|---|
| P6.1 | Complete automated checks (rules, bot season, syntax, Rojo build) | P3–P5 | 1 | All checks green after final code edits; outputs recorded in `TESTING.md`. | **DONE** — 59 passed, 0 failed; build 161,750 bytes |
| P6.2 | Studio smoke test on the built `.rbxlx` | P6.1 | 1 | Place opens; Play session reaches Playing; screenshots/logs recorded. If blocked by login/environment, record clearly. | **PARTIAL** — Play Solo passed on final build with screenshots/clean log; Device/mobile emulation portion not run |
| P6.3 | README, status, work log, decisions, testing and handoff finalisation | P6.2 | 1 | Docs match repository and verified evidence; no unverified "done" claims. | **DONE** |
| P6.4 | Publish checklist and owner sign-off items | P6.3 | 0.5 | Exact Studio/GitHub/Roblox publishing steps and provisional decisions listed for owner. | **DONE** (`HANDOFF.md` §10–§11, `DECISIONS.md` §C) |

## 5. Dependencies

1. **Rojo 7.8.1** builds `default.project.json` into `build/BALL_HUNT.rbxlx`; **Lune 0.11.2** runs pure Luau tests and syntax checks. Both are present in git-ignored `tools/bin/` and fetched by `scripts/bootstrap-tools.ps1`.
2. **Roblox Studio** is required for real runtime verification, 3D look checks and mobile emulation. Code generation alone is never treated as Studio verification.
3. **Roblox account/Open Cloud access** (not available/needed here) is required only to publish to Roblox. No account, upload or external service was used by the automated path.
4. **User approval** is needed to convert provisional decisions (duration, win condition, bots, balancing, out-of-bounds) into confirmed rules.

## 6. Risks and mitigations

| Risk | Likelihood | Impact | Mitigation | Outcome so far |
|---|---|---|---|---|
| Roblox Studio needs sign-in or GUI automation fails | Medium | High for "verified in Studio" evidence | Build deterministic place file; run all logic tests in Lune; attempt Studio launch/screenshot; document exact manual steps if blocked. | Studio Play Solo succeeded with screenshots/logs; GUI automation helpers worked after fixing a PowerShell cast bug. |
| 3D engine makes top-down sprites look wrong / perspective distorts field | Medium | Medium | True overhead camera, flat plane, anchored voxel art, fixed vertical FOV fitted to aspect, decorations kept outside playfield. | Confirmed visually in Play Solo; phone aspect still unverified. |
| Passing/stealing feels like ping-pong | High if unaddressed | High | Steal grace window, pass interception rules, target leading, bot pass cooldown, steal-back lockout, speed tiers. All in tunable `Config`. | Fixed during bot-simulation probing; human feel not yet playtested. |
| Roblox API property mismatches (e.g. newer camera props) | Medium | Medium | Use widely supported properties; guard new properties with `pcall`; validate by Studio/log. | One runtime bug found and fixed (B-06); final Studio run clean. |
| Remote/state bugs with custom characters and `CharacterAutoLoads=false` | Medium | High | Custom server-authoritative model; no Humanoid dependency; test snapshot and inputs; log errors via `warn`. | Verified in single-client Play Solo; multi-client not run. |
| Mobile/PC UI overlap or joystick conflicts | Medium | Medium | Aspect-aware scale, anchors in safe zones, left-half joystick / right-side button, Studio Emulation when possible. | **Residual risk** — mobile emulation not run. |
| Performance of many anchored voxel parts | Medium | Medium | ~600–800 parts total; anchored, CanCollide/CanQuery/CanTouch false, CastShadow false; no per-frame allocations beyond small snapshot. | 1718 arena instances + cats/ball loaded and ran in Studio; no FPS measurement taken. |
| Original assets look amateurish | Medium | Medium | Iterative original pixel grids with rendered previews, palette contrast, shadows, outlined UI, visual polish pass. | Renders cleanly in Studio. |
| Context/time limits lead to overclaiming | Medium | High | Checklist-driven doc updates; explicitly separate implemented / unit-tested / built / Studio-verified. | Followed in `PROJECT_STATUS.md` / `TESTING.md`. |
| No custom uploaded audio/art | Certain | Low | Deliver with native parts, programmatic UI and built-in Studio sounds; document optional future asset pipeline. | No uploads used. |

## 7. Verification ladder

Every feature is reported on these levels separately (full table in `PROJECT_STATUS.md`):

1. **Implemented** — code exists and is reviewed.
2. **Static check** — Luau syntax compiles, Rojo project builds.
3. **Automated logic test** — pure rules/bot simulation pass in Lune.
4. **Studio runtime** — actually launched and observed in Roblox Studio.
5. **Device check** — observed at phone/tablet emulation or real device (unverified in this delivery).

The status table uses these levels; nothing is marked Studio-verified without evidence in `TESTING.md`.

## 8. Task tracking rule

After every meaningful task: update `PROJECT_STATUS.md`, append to `WORK_LOG.md`, add/refresh tests in `TESTING.md`, record confirmed or provisional choices in `DECISIONS.md`, and refresh `HANDOFF.md` next action. File-level history is also in git commits.
