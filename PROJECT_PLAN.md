# BALL HUNT — Project Plan

> Status: **DELIVERED FOR OWNER REVIEW (2026-12-23)** · Baseline created 2026-12-23 · Owner of open gameplay decisions: Abdeljabar Karaouan1 (per brief)
>
> **2026-12-24 — NEW MASTER PROMPT v2 RECEIVED; PLAN AWAITING OWNER APPROVAL.** The owner supplied `BALL_HUNT_Master_Development_Prompt(1).pdf` (3D world + third-person camera, full Main Menu → Lobby → Doorway → Mode Selection → Match flow, 1v1–5v5, large stadium, 2D pixel-art cats/rugby ball matching Reference A). **Part I below (§1–§8) is kept as the historical record of the delivered 2D top-down baseline.** **Part II (from §9) is the current analysis and staged implementation plan. No Part II implementation has started** — awaiting owner approval.
>
> This plan was written before implementation. Task status is tracked as `TODO`, `IN PROGRESS`, `BLOCKED`, `DONE`, `PARTIAL`, or `NOT RUN` — a task is only `DONE` when its acceptance check has actually been run and recorded in [TESTING.md](TESTING.md). "PARTIAL" means part of the acceptance check ran and passed while a named piece (usually mobile/device or live multi-client) did not. Current results are summarised in [PROJECT_STATUS.md](PROJECT_STATUS.md) (Part I) and [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md) (Part II).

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

---

# PART II — 3D REDESIGN & FULL GAME FLOW PLAN (Master Prompt v2)

> **Status: PLAN ONLY — AWAITING OWNER APPROVAL (2026-12-24).** No code has been changed for Part II. This part supersedes Part I as the *current* plan; Part I stays as history. Progress is tracked in [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md).

## 9. Sources and instructions for Part II

- **Specification:** `C:\Users\pcuse\continue to watch work\BALL_HUNT_Master_Development_Prompt(1).pdf` — 4 pages, read in full (text extracted with `pypdf`). It contains two embedded reference images, now saved in the repo:
  - **Reference A** — `docs/reference/master_prompt_v2_refA_cats_ball_ui.png` (1536 × 1024): exact cat, rugby ball, sprite-set, effects, field elements and UI icon art direction.
  - **Reference B** — `docs/reference/master_prompt_v2_refB_menu_lobby_modes_match.png` (1672 × 941): four-panel target experience: main menu (top-left), 3D lobby with portal (top-right), match-mode selection room (bottom-left), large stadium match with mobile HUD (bottom-right).
- **Owner's stated priorities (in order):** exact pixel-art cat from Reference A → exact pixel-art rugby ball → 3D world + third-person camera → Main Menu → Lobby → Door → Match Selection → 1v1, 2v2, 3v3, 4v4, 5v5 → genuinely large football stadium → full mobile + PC compatibility. **"Do not create a completely different game. Improve my existing project."**
- **Non-negotiable rule from the PDF:** *3D world + 3D third-person camera; 2D pixel-art characters and ball.* Environment, stadium, lighting, movement space and camera are 3D. Cats and ball must keep the exact pixel-art identity of Reference A — no smooth 3D cats, no default Roblox avatars, no uploaded/copyrighted assets.
- **Process rules:** read/plan first (this document), implement in small testable stages, test each stage in Studio before the next, mark nothing as working without evidence, keep `PROJECT_PROGRESS.md` current, keep an architecture/controls document, compare in-game results against both references at every milestone.
- **Standing constraints carried over:** no paid services, no uploaded/copyrighted assets (original code-built art + built-in Studio sounds only), publishing is owner-only, `main` stays the protected delivered baseline.

## 10. Reference image analysis (what "done" looks like)

### 10.1 Reference A — cats, ball, animations, field elements, UI

| Element | What the reference shows (acceptance target) |
| --- | --- |
| **Blue Cat** | Upright chibi pixel cat, roughly 1:1 head-to-body visual mass. Big rounded-triangle head with two pointed ears (pink inner ears), saturated blue fur with lighter blue highlights, thick dark-navy pixel outline (3–4 logical px). Large white muzzle/cheeks with fluffy cheek tufts around a small dark nose and open smiling mouth with pink tongue; dark oval eyes with white glints; white belly/chest patch, white paws/feet; blue scarf wrapped round the neck; rounded blue body; white-tipped tail curled at its side. Soft blue ground/aura shadow under the feet. Label "Blue Cat" in a blue rounded pill. |
| **Red Cat** | Identical silhouette/proportions and frame layout, orange-red fur, pink inner ears, white muzzle/chest/paws, **red scarf**, cream/orange-tipped tail, thick dark maroon-brown pixel outline. Label "Red Cat" in a red rounded pill. |
| **Back view extras** | Back of head (blue / red fur, ears, no face), scarf band visible from behind, body, white-tipped tail, white feet — this is the exact view the player sees of their own cat in the third-person camera (also shown in Reference B lobby and match panels). |
| **Face icons** | Blue and red cat face icons (head only) in blue/red rounded squares; a happy face and a surprised "!" face. Used for scoreboard, mode cards, brand panel, lobby pill. |
| **Sprite set** | Rows: **Idle** (3 frames per team), **Run** (3 frames), **Kick** (3 frames), **Pass** (3 frames — cat holding the ball + flying ball with motion streaks), **Celebrate** (2–3 frames — arms up, star sparkles). Both Blue and Red. All frames keep the same scale, outline weight, pixel density and identity. Front-facing in the sheet; the game also needs the back view for each action (see §14.4). |
| **Rugby Ball** | Cream/tan oval tilted ~45°, stepped **pixel outline** in dark navy, orange-brown curved seam stripes along the lower edge, **blue-grey laces** across the top with visible stitch ticks, warm cream highlight and tan underside shading. NOT the current brown 3D ellipsoid. |
| **Effects** | Light-blue speed streaks; gold 8-point star burst; white ring of sparkles; small blue diamond sparkles; white dust puffs under running feet (seen in Reference B match). |
| **Field elements** | Fluffy pink cherry-blossom tree with brown trunk and grass base; bright green round tree; chunky golden-brown wooden picket fence; dark green bush with white flowers; flower/grass tuft with pink & white flowers; **goal**: blue posts/crossbar, checkered light-blue/white net, white side frames. |
| **UI icons** | Thick-outlined, glossy, rounded pixel-style icons: gold trophy, rugby ball, blue paw print, gold star, grey-blue gear, blue pause, green play, plus clock/stopwatch, play triangle, back arrow, user/profile, cart, settings. |
| **HUD strip** | Dark navy rounded bar with blue cat face + score "0 – 0" + red cat face; navy timer pill with stopwatch "00:00"; glossy blue "PASS" button; colour dots; glossy green "Play", navy "Settings", navy "← Back" buttons. |

### 10.2 Reference B — four target screens

| Screen | What the reference shows | Key requirements |
| --- | --- | --- |
| **Main menu (top-left)** | Big stacked outlined **BALL HUNT** logo (blue "BALL", white "HUNT", rugby ball replacing/overlapping the wordmark), blue + red cats standing on a tiled plaza with cherry trees and stadium in the background, right-hand vertical button stack: green **Play**, navy **Shop**, **Settings**, **Profile**; tagline "🐾 Team up • Play • Score! 🐾". | Must appear on join **before** gameplay; Play button functional; Settings + Profile functional; Shop optional/deferred. Original BALL HUNT branding. |
| **3D lobby (top-right)** | Third-person view behind a blue cat on a wide lavender tiled **plaza** facing a glowing blue neon **portal doorway** labelled **PLAY**; stadium bowl, floodlights, pink cherry trees, blue paw banners on poles, white fence, "BALL HUNT" signboard on a round pedestal, green hedges, other cats standing around; top pill **"Waiting for players… 4/10"** with group and person icons. | Spacious navigable 3D plaza, other players visible, signage, scenery, prominent physical doorway; player walks through the doorway to reach matchmaking. |
| **Mode selection (bottom-left)** | Neon-blue corridor/room with glowing blue strips; title pill with gold trophy **"Select Match Mode"**; five glowing blue cards **1 vs 1, 2 vs 2, 3 vs 3, 4 vs 4, 5 vs 5**, each with cat face icons in team colours (1v1: blue; 2v2: blue+red; 3v3: two blue + one red, etc.); red **Back** button. | 1v1–5v5 selectable, exact players per team, reliable queue flow with status, leaving, disconnects, full queues, insufficient players handled; bots clearly labelled. |
| **Match (bottom-right)** | Third-person camera behind the player's blue cat (back view) on a **large** checkerboard/striped green pitch; pink cherry trees along the stands; stadium bowl with crowd, floodlights, banners; distant white/blue goal net; other blue/red cats spread across the pitch; red cat near the cream rugby ball at the centre; white field markings; top HUD **blue cat icon + 0 | 04:57 timer | red cat icon + 0**; bottom-left translucent **virtual joystick**; bottom-right circular dark buttons **Pass** (paw icon), **Kick** (rugby ball icon) and a third arrow-up button. | Large, spacious, readable pitch; goals/end zones, boundaries, markings, stands, lighting towers, scenery; third-person camera keeps cat and ball visible; mobile joystick + Pass + Kick; PC keyboard/mouse; no tiny arena. |

## 11. Current project audit (2026-12-24, verified now)

- **Git:** branch `visual-redesign` (off `main` at `4b7e7e6`). **Uncommitted** Phase-1 top-down visual pass: modified `src/client/CameraController.luau`, `src/client/Hud.luau`, `src/server/ArenaBuilder.luau`, `src/server/BallFactory.luau`, `src/server/CatFactory.luau`, `src/shared/Config.luau`, `src/shared/Theme.luau`, `tests/spec_config.luau` (+383 / −301 lines); untracked `VISUAL_REDESIGN_PLAN.md`. Nothing from Part II is written yet.
- **Automated baseline (re-run 2026-12-24):** `scripts/test.ps1` → **59 passed, 0 failed** (14 syntax compiles, 8 config, 14 simulation, 15 rules, 8 bot).
- **Architecture today:** pure-Luau `MatchSim` (2D plane X/Z, server-authoritative, phases Countdown → Playing → GoalPause → MatchOver → auto-rematch; move, pass, catch, intercept, steal-on-touch, loose ball, carry-across-line scoring, 120 s clock, first to 3) + pure `BotBrain` + `MatchService` adapter (single global match, bots fill teams automatically, Roblox remotes `Move`, `Pass`, `StateSync`, `MatchEvent`, `Notice`, `Ready`) + server-built top-down garden arena (`ArenaBuilder`, 90 × 55 studs, 18 × 11 checker tiles, ~1.7k parts) + flat voxel cats (`CatFactory`, 23 × 21 grid lying in the XZ plane) + part-built brown ball (`BallFactory`) + fixed overhead scriptable camera (`CameraController`, 12° tilt) + `Hud` (top scoreboard, announcements, mobile joystick + PASS button) + `InputController` (WASD/arrows + Space pass; left-half touch joystick + PASS) + `Effects` (built-in sounds, confetti, labels).
- **Character control today:** `Players.CharacterAutoLoads = false`; no Roblox avatars/characters exist. Players are logical entities in `MatchSim`; movement is a world-space vector sent via `Move`; there is **no 3D player walking character, no camera-relative input, no mouse camera, no Kick, no lobby, no menu, no doorway, no queues, no mode selection, no 1v1/2v2/4v4 support** (`Config.Match.MinTeamSize = 3`; `validate()` rejects below 3).
- **Verified vs not:** only Play Solo desktop keyboard at one window size was Studio-verified; touch/mobile, Local Server multi-client, other viewports and audio were never verified (see `PROJECT_STATUS.md`, `TESTING.md`).

## 12. Gap analysis — current project vs Master Prompt v2

| # | Area | Current state | Target (v2) | Gap / action |
| --- | --- | --- | --- | --- |
| 1 | **Cat appearance** | Top-down flat voxel grid (23×21, ~4.6–6.4 stud footprint) with head/scarf/belly/tail; not the Reference A silhouette; no legs/paws/ears as drawn; only one pose. | Exact Reference A chibi pixel cats: front + back, Idle/Run/Kick/Pass/Celebrate frames, thick outline, white paws/face, scarf, white-tipped tail, Blue + Red. | **REPLACE** art assets with upright 2D pixel sprites (see §14.4), derived directly from Reference A; highest priority. |
| 2 | **Rugby ball** | Brown 3D ellipsoid built from parts with cream bands and white laces. | Cream/tan pixel-art oval, dark navy pixel outline, orange-brown seams, blue-grey laces. | **REPLACE** with pixel-art sprite (2D-looking in 3D). |
| 3 | **World/camera** | 2D top-down fixed camera over the whole pitch, flat plane, no depth traversal. | True 3D world; third-person camera behind local cat with yaw rotation, follow, collision avoidance; cats/ball stay crisp 2D sprites. | **REPLACE** `CameraController`; **REBUILD** arena as 3D stadium; add third-person camera in lobby/match/hall. |
| 4 | **Game flow** | On join, player is dropped straight into a running match; auto-rematch loop. | Join → **Main Menu** → Play → **3D Lobby** → walk through **Doorway/Portal** → **Mode Selection** (1v1–5v5) → queue → match → result → back to lobby. | **NEW** flow/state machine + menu, lobby, portal, hall, mode-select, queue UI; **RETIRE** direct spawn-into-match. |
| 5 | **Modes** | Fixed TeamSize 3 (supports 3–5; bots auto-fill; no mode choice). | Selectable 1v1, 2v2, 3v3, 4v4, 5v5; exact players per team; balanced teams; reliable queue/room flow; clearly labelled bots only for early testing. | **EXTEND** `Config`/`Formation`/`validate`/`MatchSim` down to 1 per team; **NEW** `Matchmaking` queue logic; **REPLACE** silent bot auto-fill with explicit labelled bot backfill. |
| 6 | **Stadium** | 90×55 stud garden pitch with low fence, small goals, flat decor; reads as top-down board, no stands/floodlights. | Noticeably large, spacious 3D stadium: generous pitch, checkerboard green, two proper goals/end zones, boundary/markings, surrounding stands with crowd, floodlight towers, banners, pink/green trees, fences, flowers; readable from third person. | **REBUILD** `ArenaBuilder` → large stadium (~160×96 studs proposal) with stands/lighting; reuse tree/flower/goal helpers where suitable. |
| 7 | **Core gameplay** | Move, pass (aimed, leads, catch, intercept), steal on touch, carry-across-line score, timer, countdown, goal pause, match end, auto-rematch. No kick. | Same plus **Kick** (Pass + Kick are core actions), fair possession changes, ball trajectory/physics, team assignment, score, timer, round start/end, reset/restart, exploit prevention, readable feedback. | **PRESERVE** rules engine; **ADD** `Kick` rule + tests; **FIX** team-size range; retune for larger pitch. |
| 8 | **Controls** | PC WASD/arrows + Space pass; touch left-half joystick + PASS; no camera rotation; world-axis movement. | PC keyboard + mouse (move, pass, kick, camera rotation); mobile thumb joystick + large Pass/Kick buttons + camera drag; adaptive UI for aspect ratios/safe areas; Roblox input abstractions. | **EXTEND** `InputController` (camera-relative movement, Kick, camera look, touch drag-look, PC key hints); **REPLACE** HUD touch controls to match Reference B. |
| 9 | **HUD/UI** | Top navy/gold score panels + timer + possession chip + tips + announcements + PASS button + joystick. Not Reference B layout; no menus/screens. | Reference B style: cohesive blue/red sports UI, scoreboard with cat icons + timer, match-mode cards, main menu, lobby queue pill, Settings/Profile, result screen, functional buttons with feedback. | **REDESIGN** match HUD to Reference B; **NEW** menu/lobby/mode/queue/settings/profile/result screens; **NEW** pixel-style icons. |
| 10 | **Animations/effects** | Static cats rotated in plane; confetti, floating labels, pass trail, built-in sounds. | Idle, Run, Kick, Pass, Celebrate sprite animations (front/back), consistent scale/outline; ball consistent when held/flying/kicked; dust puffs/speed lines/stars/sparkles. | **NEW** sprite animation state machine + frames; **EXTEND** effects. |
| 11 | **Multiplayer/platform** | Single global match, bots silently fill; only Play Solo desktop verified. | Queue/rooms for 2–10 players; handle leave, disconnect, full queues, insufficient players; full PC + mobile; test both separately and with multiple clients. | **NEW** lobby/matchmaking/room server modules; **EXTEND** tests; Studio device emulation + Local Server verification, honest reporting of anything untestable here. |
| 12 | **Audio** | Built-in Studio sounds in `Effects`, unverified audibly. | Keep same art direction; no requirement beyond cohesive feedback; built-in sounds only. | **PRESERVE** (optionally add pass/kick/whistle cues using built-in sounds). |

## 13. Features: preserved vs replaced/improved vs new

### 13.1 Preserve (do not rewrite; keep tests green)
- **`src/shared/MatchSim.luau`** rules engine: movement vector integration, pass target selection/lead/flight/catch/intercept, steal-on-touch + grace/lockout, loose-ball physics/bounces, goal scoring + GoalPause + kickoff reset, clock/winner/draw, snapshots/events. Only additive changes: team sizes 1–5 formation coverage, new Kick action, optional new events/fields; existing 37 sim/rules checks must keep passing.
- **`src/shared/BotBrain.luau`**: pure bot decisions; extend minimally for 1–2 player teams and (optionally) kick usage; keep full-match tests.
- **Server-authoritative model**: clients send intent (`Move`, `Pass`, new `Kick`, UI/queue intents), never positions; validated/finite inputs.
- **`Config.luau` central tunables** + `Config.validate()` + Lune test suite (`tests/`, `scripts/test.ps1`) + Rojo build (`scripts/build.ps1`).
- **`Theme.luau` role** (central palette/fonts) and **`Effects.luau`** architecture (built-in sounds, floating labels, confetti) — extend, don't discard.
- **Docs discipline**: `PROJECT_PLAN.md` history, `PROJECT_STATUS.md`, `WORK_LOG.md`, `TESTING.md`, `DECISIONS.md`, `HANDOFF.md`; add `PROJECT_PROGRESS.md` as the Part II tracker.
- **Working no-upload, code-built art pipeline** (now via runtime-generated pixel sprites instead of voxel slabs).
- **Current `visual-redesign` branch work**: the visual pass (palette/lighting ideas, compact HUD direction, trees/flowers/pitch code) is useful source material for the 3D rebuild; it will be checkpoint-committed, not deleted.

### 13.2 Replace or substantially improve
- **Cat presentation** (`CatFactory` + `Theme.CatRows` + cat palettes): replace flat top-down voxels with 2D pixel-art billboards generated from new Reference-A-accurate pixel grids (front + back, 5 animation sets).
- **Ball presentation** (`BallFactory`): replace brown part-ellipsoid with cream/tan pixel-art sprite billboard; display tilt/spin/arc for flight/kick.
- **Camera** (`CameraController` + `Config.Camera`): replace fixed overhead with third-person follow camera (yaw/pitch/distance, smoothing, collision/occlusion avoidance, menu/lobby/match modes).
- **Arena** (`ArenaBuilder`): replace 90×55 garden board with large 3D stadium (new builder, enlarged `Config.Arena`), keeping/upgrading trees, bushes, flowers, goals, fence and lighting into stadium dressing.
- **Match HUD** (`Hud.luau`): restructure top scoreboard to Reference B (cat face icons, Blue/Red scores, timer) and bottom controls (joystick, Pass, Kick); keep announcements/tips/results logic where reusable.
- **Input** (`InputController`): camera-relative movement, mouse/touch camera rotation, Kick action, robust touch handling over new HUD buttons, UI navigation.
- **Roster/bot fill** (`MatchService`): replace global silent-bot auto-match with room-based matchmaking, queue states, labelled bots, lobby/match/result transitions.
- **Config & tests** (`Config.luau`, `spec_config.luau`, etc.): arena/pitch sizes, camera config, mode sizes 1–5, kick tunables, matchmaking tunables; update camera-fit test to third-person math and add new specs.

### 13.3 New modules/features (nothing like them exists today)
- **Main menu UI** (logo, Blue + Red cats, Play/Settings/Profile, tagline, Settings & Profile panels) + menu camera framing.
- **3D Lobby/Victory Plaza** (`LobbyBuilder`): lavender tiled plaza, PLAY portal doorway, paw banners, cherry trees, fences, signboard, hedges, stadium backdrop; player lobby avatar walking (2D sprite, third-person camera); other players visible.
- **Doorway trigger + Matchmaking Hall**: walking through the portal teleports into a neon-blue hall where Mode Selection lives.
- **Mode Selection UI** (1v1–5v5 cards with cat icons, Back) + **Queue/Matchmaking service** (queues per mode, counts, cancel/leave, disconnect handling, full queue, insufficient players, labelled bot backfill, transition to match, return to lobby).
- **Large stadium** with stands/crowd, floodlights, banners, proper goals/nets, markings.
- **Kick action** (server rule + input + HUD button + animation + tests).
- **Sprite pipeline** (`SpriteData` shared pixel grids + client `SpriteFactory`/`SpriteAnimator`): runtime-generated crisp pixel textures (EditableImage + Pixelated ImageLabel) with upright billboard quads; front/back frame selection; animation states; fallback to upright voxel-pixel billboards if the API is unavailable.
- **Pixel UI icon set** (trophy, ball, paw, star, gear, play, pause, back, profile, cart/clock, etc.) derived from Reference A, generated by the same code-built pipeline.
- **`ARCHITECTURE_AND_CONTROLS.md`** concise architecture + PC/mobile controls document (required by PDF).
- **`PROJECT_PROGRESS.md`** (created with this plan).

### 13.4 Retire / supersede
- Auto-starting directly into a match on join; silent bot auto-fill; global single match loop with forced auto-rematch (replaced by menu → lobby → queue → match → result → lobby; MatchSim's internal rematch stays available and tested but is not the default player flow).
- Fixed overhead camera and whole-pitch framing (`Config.Camera` fields `TiltDegrees`, `HalfExtentX/Z`, `MinHeight/MaxHeight` replaced).
- Top-down voxel cats / brown part ball as the shipped look (replaced by sprites). The old files stay in git history; `main` untouched.

## 14. Target architecture and design decisions

### 14.1 Guiding architecture rule (conservative, preserves the tested game)
Keep the **authoritative gameplay simulation on the flat X/Z plane** (existing `MatchSim`). The **third dimension is presentation**: 3D stadium, stands, lobby, camera and vertical sprite billboards all live around the same X/Z coordinates. This preserves all existing rules/tests, avoids Roblox physics/Humanoid complexity, and still delivers a genuine 3D world with a third-person camera. Cats and ball are **2D pixel-art sprites standing upright in that 3D world**, positioned from simulation X/Z.

### 14.2 World layout (one place, separated zones)
- **Lobby plaza zone** at world origin offset — e.g. plaza centred at `(0, 0, 0)`, ~140 × 100 studs of tiled lavender plaza; PLAY portal doorway on the far (−Z / north) side with the stadium bowl rising behind it as backdrop.
- **Matchmaking hall** — a compact neon-blue room offset from the plaza (e.g. `(0, 0, 220)`), reached only through the portal; Mode Selection UI overlays this room. Back button returns the player to the plaza in front of the portal.
- **Stadium zone** — offset far from the lobby (e.g. centred at `(0, 0, 1600)`), pitch ~160 × 96 studs with stands/trees/goals around it; local entities from `MatchSim` (`x`, `z` ∈ arena half-extents) are placed at `stadiumOrigin + (x, y, z)`.
- Zones are far apart so lobby and match never render/interfere; each player's camera follows the zone they are in. All geometry is anchored/non-colliding (camera uses raycasts/analytic checks only where needed).

### 14.3 Server modules & player state machine
```
Player state:  "menu" → "lobby" → "hall" (mode select) → "queue" → "match" → "result" → "lobby"
```
- **`PlayerService`/`SessionService`** (inside `MatchService` split or new): per-player record `{ player, state, lobby position/facing, mode, queue, roomId, stats }`; server-authoritative lobby walking (validated unit move vector, speed cap, plaza bounds, portal trigger region), sends lobby roster/positions to clients (throttled).
- **`LobbyBuilder.luau`**: builds plaza, portal, hall, decorations, menu display cats; returns folders + trigger volume + spawn/podium positions.
- **`StadiumBuilder.luau`** (replaces most of `ArenaBuilder.luau`): builds the large stadium, goals, markings, stands, floodlights, trees, banners; returns folders + `Origin`.
- **`MatchRoom.luau`**: one active match room wrapping a `MatchSim` instance: roster (humans + labelled bots), mode/team size, entity→player mapping, snapshot/event broadcast targeted to room participants (`StateSync`/`MatchEvent` FireClient per participant or shared with roomId), bot takeover on disconnect, result data. `MatchService` owns one room instance (single stadium; additional rooms deferred, documented).
- **`MatchmakingService.luau`** (pure logic in `src/shared/Matchmaking.luau` + server wrapper): queues per mode 1..5; join/leave/cancel; full queue = 2×mode players → ready; bot-fill timer with clearly labelled bots (`displayName .. " (BOT)"`, `isBot` flag shown in queue/roster); if stadium busy → "Waiting for stadium…"; on room free start next ready queue (FIFO); disconnect removes from queue; all-humans-left ends match and resets room; mode card availability reflects queue counts.
- **`ProfileService`** (minimal): session stats (matches, wins, goals) and settings kept per player; no DataStore dependency in v1 (Studio without API access); persistence documented as future owner-enabled improvement.
- **`init.server.luau`**: builds lobby + hall + stadium, starts services, Heartbeat steps active room only (lobby movement step separate; 60 Hz sim, 20 Hz sync).

### 14.4 Pixel-art sprite pipeline (critical technical choice)
Goal: crisp, nearest-neighbour, code-generated 2D pixel sprites with **no uploads** and **no blur**, in a 3D world.
1. **Source data (shared, pure):** `src/shared/SpriteData.luau` holds original pixel grids (strings + palette keys) for Blue/Red cats — front & back views for each pose frame (Idle ×2–3, Run ×4–6 incl. leg cycle, Kick ×3, Pass ×3, Celebrate ×2–3) — plus the rugby ball sprite (upright + flight angle variants), ball icon, cat face icons, paw, trophy, star, gear, play/pause/back/profile/clock/cart icons, dust puff, speed line, star burst. Grids are drawn to match Reference A (silhouette, proportions, colours, outline weight). Pure data → testable in Lune (dimensions, palette keys, every team/pose/frame exists).
2. **Runtime generation (client):** `src/client/SpriteFactory.luau` rasterises a grid to RGBA pixels and creates an `EditableImage` via `AssetService:CreateEditableImage` + `writePixelsBuffer`, then assigns it to an `ImageLabel` (`ImageContent = Content.fromObject(image)`, `ResampleMode = Enum.ResamplerMode.Pixelated`, `ScaleType = Fit`, no smoothing). Images are generated once per (team, frame) and cached; all clients can regenerate identically from shared data — **no image assets are uploaded or replicated**.
3. **In-world display:** `SpriteEntity` = small anchored transparent Part + `SurfaceGui`/`BillboardGui` with the pixelated `ImageLabel`, positioned in 3D at `(x, y, z)`, rotated to face the camera around Y (upright billboard), plus a soft ellipse shadow Part on the ground. **Front/back frame:** each frame chooses the back-view grid when the cat faces away from the camera (`dot(facing, toCamera) < 0`) and front-view when facing the camera; horizontal mirroring follows screen-space facing direction. Head-height offset keeps sprite feet on the pitch and keeps the held ball readable. Client-side `SpriteAnimator` picks the frame from state: Idle (speed ≈ 0), Run (speed > threshold, cycle), Pass/Kick/Celebrate (short one-shots driven by `MatchEvent`s), plus lobby Idle/Walk. Ball gets an arc (visual y offset) + spin during pass/kick flight.
4. **Fallback (guaranteed to work):** if the EditableImage/ImageContent API misbehaves in the installed Studio 0.751, build each frame as an upright flat grid of thin anchored voxel Parts (current `CatFactory` technique stood upright on a billboard pivot) — still a 2D-looking pixel sprite with crisp hard pixel edges and no uploads. A short **Technical Spike (Stage 2, first task)** tests EditableImage in Studio before committing to the art pipeline; result recorded in `PROJECT_PROGRESS.md`.
5. **Legacy reference images are not used at runtime** — they are style targets only; all pixel grids are redrawn original pixel art approximating Reference A as closely as possible (no direct copying of image files into the game).

### 14.5 Art specification & quality gate (Reference A)
- **Palettes:** Blue fur `#3A8CFF` family (light `#6DB4FF`, dark `#1E5FD8`, scarf `#2663E6`, outline `#0B1735`); Red fur `#FF5A36` family (light `#FF8A5C`, dark `#D93A22`, scarf `#D7262E`, outline `#3A1114`); shared white `#FFF8EE` (face/belly/paws), pink ears `#FFA9BE`, tongue pink, eye ink near-black with white glint. Ball: cream `#FFE9C6`, tan shade `#EFC897`, seam orange `#F08A2E`/`#C65C1E`, outline navy `#0B1735`, laces steel blue `#4E6CA8`. UI navy `#0A1E46`/`#12306E`, royal blue `#1E6BFF`, lime green `#57C94A`, red `#E23B3B`, gold `#FFC53D`.
- **Frame grid:** logical resolution ~ 64 × 64 px per cat frame (1 px = 1 crisp pixel; upscale ×N by nearest neighbour on screen), outline 3–4 px, consistent all frames/teams. Ball sprite ~ 32 × 24 px logical.
- **Quality gate:** before expanding scope, a **Stage 2 visual checkpoint** compares rendered front/back/action frames + ball + icons side by side with Reference A (saved sheet + Studio screenshot) and the owner approves the art direction. If it does not visibly resemble Reference A, iterate the grids before building Stages 3+.
- **Animation frames count (draft):** Idle 3, Run 6 (or 4), Kick 3, Pass 3, Celebrate 3 — per team, front + back (40-ish frames per team, cached textures; tiny memory).

### 14.6 Third-person camera (`CameraController`)
- **Modes:** `Menu` (fixed cinematic hero shot of menu cats + logo backdrop), `Lobby` (follows local lobby cat, yaw rotation, clamp pitch/distance, blocks passing through portal/walls via analytic bounds/raycast), `Hall` (gentle follow/fixed view behind Mode Select UI), `Match` (follows local cat; see below), `Result` (hold on pitch/cat).
- **Match camera:** target = local cat's sprite centre (+ small height offset); default offset behind the cat at distance ~22–26 studs, height ~14–18, pitch ~35–45° down; smooth follow (lerp) and soft yaw; mouse right-drag / touch drag rotates yaw (and pitch clamped); camera-relative movement; look target biased slightly toward ball when close & in front so carrier + ball stay visible; simple obstruction avoidance (raycast/zone bounds so camera stays inside stadium and above ground); robust at all aspect ratios (vertical FOV ~65–70, no fixed whole-pitch fit). When spectating/dead/result, follow ball or room centre.
- **Pure math helper** (`Config.CameraThirdPerson` / `CameraMath` in shared) for offsets, yaw→input rotation, pitch clamps and aspect behaviour, unit-testable in Lune.

### 14.7 Controls (PC + mobile)
| Action | PC | Mobile |
| --- | --- | --- |
| Move (camera-relative, 8-direction analog) | W A S D / arrow keys | left virtual joystick (fixed base + knob per Reference B, left thumb zone) |
| Rotate camera | hold right mouse button + move mouse (wheel zoom optional) | drag anywhere on right half of screen (outside buttons) |
| Pass | Space (or click Pass button) | large Pass button (paw icon, bottom-right) |
| Kick | E (or click Kick button) | large Kick button (ball icon, bottom-right) |
| UI / menu | mouse click / touch tap; Roblox topbar stays available | touch tap; big cards/buttons ≥ 44 px |
| Lobby interact | walk into glowing PLAY portal | walk joystick into glowing PLAY portal |

- Keyboard/mouse + touch use Roblox `UserInputService`/`ContextActionService`-friendly abstractions; `InputController` computes a move vector, camera-relative conversion (client rotates stick/WASD by camera yaw before `Move:FireServer`), pass/kick requests and pass/kick aim vector.
- Touch: multi-touch safe (joystick finger + camera drag finger + button taps tracked separately); joystick area limited to left 45% of screen, look on right 55%; buttons ignore camera drag. Adaptive layout via `UIScale`/anchors + `GuiService` insets so 16:9, 20:9, 4:3, tablet and portrait phone remain usable (joystick bottom-left, Pass/Kick bottom-right, scoreboard top-centre with safe-area padding).
- Reference B's third bottom-right arrow-up button is **deferred** (no jump/sprint mechanic in current design; PDF says jump only if part of mechanics) — documented as a deliberate deviation; owner can request it mapped to a new mechanic later.
- `ARCHITECTURE_AND_CONTROLS.md` will list bindings exactly.

### 14.8 Main menu, lobby, doorway & hall
- **Main Menu** (shown on join, before any walking): 3D menu backdrop (plaza + stadium + cherry trees + menu hero Blue & Red sprites posed with logo) + 2D overlay: BALL HUNT stacked logo (blue/white pixel-ish bold, rugby ball motif), right-side buttons **Play** (green), **Settings** (navy), **Profile** (navy); tagline "Team up • Play • Score!" with paw icons; top-left Roblox menu left as Roblox default. **Shop button deferred** (documented; not shown rather than dead). Settings panel: SFX on/off, camera sensitivity slider, camera invert Y (simple, functional, applied live, stored per session). Profile panel: display name, mode/team, session stats (matches, wins, goals) + close. All buttons animate/press feedback and are clickable/tappable; Play sends `EnterLobby` to server, which seats the player's lobby cat at the plaza spawn and switches camera to lobby.
- **Lobby:** local player controls a blue or red lobby cat (team auto-balanced for lobby look, or chosen default Blue) in third person; sees other connected players' lobby cats via lobby snapshot; can explore plaza; physical glowing **PLAY portal** with sign at plaza edge; entering its trigger region sends `EnterHall` → player teleported (visually via fade) to the neon matchmaking hall and Mode Selection opens; top-centre pill shows queue status when queued ("Waiting for players… X/Y" with group icon + mode label) matching Reference B; leaving hall via **Back** returns to plaza in front of the portal.
- **Mode Selection UI:** neon hall backdrop + title pill with trophy "Select Match Mode" + five glowing cards **1 vs 1 … 5 vs 5** with correct cat-face compositions per card (blue/red counts) + red **Back**; clicking a card joins that mode's queue (server-confirmed) → card/queue UI switches to "Searching…"/"Waiting for players… X/Y", Cancel button; when room ready server moves the player into the stadium and client switches to match HUD after a short transition (countdown from MatchSim).

### 14.9 Matchmaking & bots policy (default proposal)
- Modes: `1v1, 2v2, 3v3, 4v4, 5v5` → team size 1..5, total 2/4/6/8/10. Queue per mode. Queue joins require player in `hall`/`queue` state and not in a room. Queue cap = 2×team size; when a queue has full real players and stadium is free → start match immediately. If the stadium is busy, queue waits with "Waiting for stadium…" status and starts in FIFO order when free.
- **Bot backfill (clearly labelled):** if a queue has ≥1 real player and has waited `BotFillDelaySeconds` (proposal 8 s; configurable, can be disabled), remaining slots fill with bots whose names end in `[BOT]` / are prefixed with a bot badge in queue status ("Filling with 2 bots…" / "Bots: 2") and on scoreboard/roster; bots never pretend to be players, UI clearly states when bots are in the match. Queue UI shows real count and bot count separately. Owner can instead require full real lobbies (Config switch `AllowBotBackfill = false`) — without it a solo tester cannot start any match, so default = enabled with labels.
- Leaving queue: Cancel button / walking Back / disconnect removes player; queue shrinks; bot-fill timer resets if queue becomes empty. Full queue edge: extra player cannot join that mode (card shows "Queue full" / disabled) — handled by server validation. Insufficient players never starts silently: either waits until bot-backfill timer or cancel.
- Disconnect during match: player's cat becomes a bot at the same slot/position (existing `replaceEntity`), match continues if any human remains; if last human leaves, room closes, match reset, stadium freed. Reconnect starts at menu/lobby again.
- Match end: result overlay (winner, final score, `BLUE WINS!`/`RED WINS!`/`DRAW`, short "Returning to lobby in Ns") → server returns participants to lobby plaza (state `lobby`, room freed, next queue may start). MatchSim's internal auto-rematch is disabled/not used in room mode (its rematch tests remain for rules engine; room calls `newMatch()` or reuses sim with match end flow adapted).
- **Multiple simultaneous matches:** v1 uses one stadium/one active room (queue FIFO for others). Documented limitation; architecture keeps `MatchRoom` separate so extra stadium offsets/instances can be added later.

### 14.10 Large stadium design (`StadiumBuilder`)
- **Pitch proposal:** `HalfLength = 80`, `HalfWidth = 48` → **160 × 96 studs** (20 × 12 checker tiles of 8 studs), ~3.1× area of current 90×55 (final numbers tuned by tests in Stage 6). `ScoreLineInset`, bounds insets, fence offsets scaled accordingly. Config stays the single source of truth; tests assert tile grid/dimensions.
- **Surface:** alternating two-tone lush greens in big checkerboard tiles (8 studs) consistent with Reference A/B, subtle outer mowing stripes, bright white boundary lines, halfway line, centre circle + spot, penalty/goal areas, corner arcs; team-coloured goal-end zones; base/apron outside touchlines.
- **Goals:** at ±X ends: white/blue posts + crossbar, side frames, checkered light-blue/white net panel (Reference A goal element), goal mouth aligned to score line; clearly visible from third person; optional goal glow/flash on score.
- **Stands:** surround all four sides with stepped tiers, crowd made of small coloured blocks / pixel crowd texture (generated via EditableImage or low-part dotted texture) with blue/red sections and a roof rim; keep part budget in check (~≤ 4–5k for stadium incl. crowd — use generated surface texture for crowd faces if EditableImage works, else sparse blocks).
- **Dressing:** 4 corner floodlight towers (grey steel + bright emissive lamp panels), banners/flags (blue paw flags like Reference B, hanging stand banners), perimeter LED/hoarding boards with simple paw/ball motifs, cherry-blossom trees (pink) and green trees plus hedges/flowers/bushes/fences on the concourse behind/around stands (matching Reference A field elements), scoreboard? (not required; avoid scope creep), bright blue sky, warm sunlight + bright ambient, soft bloom tuned; spectator/environment dressing must not obstruct the camera or pitch.
- **Readability:** camera height/distance chosen so local cat is clearly visible, nearby cats recognizable, ball visible (glow/shadow/outline), and stadium feels large; test in Studio screenshots at 16:9 + phone aspect.
- **Reuse:** adapt existing tree/bush/flower/goal helper code from `ArenaBuilder` where it matches Reference A; retire the old compact pitch/fence layout.

### 14.11 Gameplay rules changes
1. **Team sizes 1–5:** `Config.Match.MinTeamSize = 1`, `MaxTeamSize = 5`; `Config.validate()` allows 1..5; `Formation` provides symmetric starting spots for every mode (slots 1..N; check 1v1, 2v2 spacing; kickoff taker slot 1; Blue left / Red right; bots/humans assigned by slot). `MatchSim:resetPositions` already loops actual entities by slot; verify with tests.
2. **Modes:** `TeamSize` becomes per-room (from selected mode) instead of a single global; keep a default for tests. `MatchService`/`MatchRoom` passes mode to roster creation. `Config.Match.Modes = {1,2,3,4,5}`.
3. **Kick action (new, proposed rules):** available only to the ball carrier during `Playing`; honoured cooldown `Config.Ball.KickCooldownSeconds` (≈ 1.0 s); launches ball from carrier in aim direction (movement input if any, else facing) at `KickSpeed` (≈ 60 studs/s) as a loose ball flagged with `kickerId`/`kickerTeam` and a short `pickupBlockedId = kickerId` (≈ 0.35 s) so the kicker cannot instantly re-grab; ball decelerates with existing loose drag, bounces off bounds; **any** cat (teammate or opponent) may catch/intercept it when in pickup/intercept radius (possession changes fairly); if the kicked ball crosses the opponent's goal line while still attributed to the kick, it counts as a goal for the kicker's team (once; attribution cleared on pickup/bounce-out/stop/reset), own goal line never scores; normal carrier scoring unchanged; events: `kick` (for animation/sfx), `kick_goal`/standard `goal` event with scorer info. BotBrain: optional simple kick when pressured deep or to clear toward goal — only if bot full-match tests stay stable; otherwise bots keep passing/running (kick still works for humans, tests cover it). Tunables in `Config.Ball`.
4. **Pitch/ball retuning for 160×96:** trial `PassSpeed` ~ 52–56, `MaxPassRange` ~ 80, keep carry speed ~18–20 studs/s (review Movement speeds), formation offsets scaled; validate with bot-only full matches for every mode 1v1..5v5 (ending legally within regulation, reasonable scoring pace) and rules tests. All provisional values flagged in `DECISIONS.md` + `Config.luau`.
5. **Snapshots/events additions (backward compatible):** ball visual fields (`state` incl. kicked, `kickerTeam`, height/time for arc), entity speed/anim hints, event `kick`; keep existing fields so old tests pass.

### 14.12 UI / HUD design (Reference B)
- **Match HUD:** top-centre navy rounded scoreboard: left blue pill with blue cat face icon + Blue score, central navy timer `M:SS` (with subtle clock icon), right red pill with red cat face icon + Red score; crisp outlines/glow; scales down on phone widths (anchored, UIScale). Bottom-left: translucent virtual joystick (touch; hidden on pure PC, replaced by subtle control hints). Bottom-right: two large circular dark glossy buttons **Pass** (paw icon) and **Kick** (rugby ball icon), with press feedback/cooldown fill (Pass/Kick), disabled look when not carrier; on PC show key hints (SPACE / E) and remain clickable. Top-right small round button (menu/leave? — keep safe; optional small "Leave" text button for queue/match leaving? Only if required; leaving queue via Cancel in queue UI; leaving match optional via Roblox menu; avoid extra). Announcements (countdown, GO!, GOAL!, result) restyled to Reference B blue/navy/gold with outline; possession/tips kept concise and non-cluttering.
- **Mode select:** as Reference B bottom-left panel: neon blue gradient room backdrop (3D hall or UI-rendered gradient + light strips), title pill "🏆 Select Match Mode", five glowing blue cards (rounded 22 px, blue neon border/glow, white bold "N vs N", cat face icons composition), red glossy rounded "← Back" button; hover/press/selected states; queue state replaces card grid with queue panel ("Searching 3 vs 3…", status line, real/bot counts, Cancel) or cards update with queue badges.
- **Main menu / settings / profile / queue pill / results:** styled with the same navy/blue/green/red/gold palette and pixel-style icons; pixel-outlined headings (FredokaOne/GothamBlack available fonts; outline via UIStroke). Everything clickable/tappable with press feedback.
- **Icons:** original pixel-art icons generated from `SpriteData` via EditableImage → ImageLabels, or vector-free UI shapes fallback (e.g., paw/trophy/ball icons drawn with Frames/UIGradient) if needed. Consistent with Reference A.

### 14.13 Client modules (proposed file map)
```
src/shared/   Config.luau  Theme.luau  MatchSim.luau  BotBrain.luau  Matchmaking.luau(new)
              SpriteData.luau(new)  CameraMath.luau(new)  Formations? (in Config)
src/server/   init.server.luau  LobbyBuilder.luau(new)  StadiumBuilder.luau(new; evolves ArenaBuilder)
              MatchRoom.luau(new)  MatchmakingService.luau(new)  MatchService.luau(rewritten/split)
              ProfileService.luau(new, minimal) [CatFactory/BallFactory/ArenaBuilder retired or replaced]
src/client/   init.client.luau  CameraController.luau(rewritten)  InputController.luau(extended)
              Hud.luau(rewritten/extended)  MenuGui.luau(new)  ModeSelectGui.luau(new)  LobbyGui.luau(new)
              SpriteFactory.luau(new)  SpriteAnimator.luau(new)  Effects.luau(extended)  UIStyle.luau(new helpers)
tests/        updated spec_config/spec_simulation/spec_rules/spec_bots + new spec_matchmaking, spec_kick, spec_sprites, spec_camera
```
(Exact split finalised during implementation; plan preserves existing tests unless a rule intentionally changes, in which case the test is updated with the change and recorded in `TESTING.md`.)

### 14.14 Performance & instance budget (targets, to be measured)
- Client builds sprite textures once (LRU cache per team/frame) and reuses them for all entities; ≤ ~10 cat sprites + ball + 2 menu cats + lobby players; animation only swaps `ImageContent`/offsets.
- Stadium instance count target **≤ ~5,000** (crowd via generated texture or sparse blocks); lobby/hall **≤ ~2,500**; measure `GetDescendants()` count on boot and record in `PROJECT_PROGRESS.md`; watch Studio micro-profiler/CPU during test; avoid thousands of uncached parts.
- Network: lobby positions synced at 10–15 Hz only for lobby players; match snapshot 20 Hz as today; sprites/icons not replicated.

## 15. Staged implementation plan (small, testable stages)

> Every stage ends with: automated checks run, Studio run/observation (where applicable), evidence saved under `docs/media/<stage>/`, `PROJECT_PROGRESS.md` updated (completed/pending/bugs/files/tests), `WORK_LOG.md`/`TESTING.md` appended, `DECISIONS.md` updated for new provisional values, and a git commit. A stage is **not** marked done until its acceptance check ran and passed.

### Stage 0 — Audit, plan and tracker (THIS MILESTONE)
- **Status:** DONE for analysis/plan (awaiting owner approval).
- **Done:** read PDF v2, extracted + inspected both references, saved them to `docs/reference/`, audited repo/git/tests (59/59 baseline re-run), wrote this Part II plan and `PROJECT_PROGRESS.md`.
- **Files modified:** `PROJECT_PLAN.md` (append Part II + banner), new `PROJECT_PROGRESS.md`, new reference images under `docs/reference/`. No code changed.

### Stage 1 — Project setup & checkpoint (after approval)
- **Tasks:** commit the existing uncommitted Phase-1 work on `visual-redesign` as a checkpoint; create working branch `3d-redesign` off it (main untouched); add `ARCHITECTURE_AND_CONTROLS.md` skeleton; confirm Studio version/API capability with a tiny throwaway EditableImage/ImageContent/Pixelated probe (or read API availability in Studio script run) and record result; define new `Config` sections (`Stadium`, `CameraThirdPerson`, `Matchmaking`, modes 1–5 placeholders) without breaking old tests yet.
- **Tests:** existing 59 tests still pass; Rojo build OK.
- **Acceptance:** clean git branch, baseline tests green, API spike result recorded.

### Stage 2 — Cat & ball visual prototype (HIGHEST PRIORITY; owner visual checkpoint)
- **Tasks:** draw Reference-A-accurate pixel grids in `SpriteData.luau` (Blue & Red cats: front + back; Idle, Run, Kick, Pass, Celebrate frames; rugby ball sprite + rotated variants; cat face icons; core UI icons; effects sprites). Build `SpriteFactory` (EditableImage → Pixelated ImageLabel, cached) + billboard `SpriteEntity` display and `SpriteAnimator` (pure frame-selection logic in shared/client testable). Create an in-Studio sprite viewer/prototype scene (or temporary test place setup) showing both teams front/back + every animation frame + ball next to Reference A; capture preview sheet (offline Python render of the same grids, like previous iterations) + **genuine Studio screenshots**.
- **Automated tests:** `spec_sprites` (all required poses/frames exist for both teams; grid dimensions/palette keys valid; ball grid valid; animation state selector picks expected frames).
- **Studio:** sprite viewer opened in Studio (Play Solo or edit-time? runtime script) screenshot; verify crisp pixels/no blur, transparency, scale consistency.
- **Acceptance / gate:** side-by-side with Reference A — cats visibly match silhouette, colours, face, scarf, outline, paws, tail; ball matches cream/tan outlined rugby ball; **owner approves the art** (or requests iteration) before Stage 3+. Evidence in `docs/media/stage2_art/`.

### Stage 3 — Main menu
- **Tasks:** `MenuGui` (logo wordmark + rugby ball motif, Blue + Red cats, Play/Settings/Profile, tagline, paw icons, Roblox topbar intact), menu backdrop camera + hero cats in lobby zone, `Settings` panel (SFX toggle, camera sensitivity, invert Y) and `Profile` panel (name, session stats), input/click/touch handling, server `EnterLobby` handshake; client boots into menu state (no gameplay input; server starts player in `menu` state; lobby walking enabled only after Play).
- **Tests:** pure UI-state tests if feasible (shared menu state model); Studio Play Solo: menu appears on join, buttons react, Settings/Profile open/close/apply, Play leads to lobby state.
- **Acceptance:** menu visually matches Reference B top-left layout (within technical/asset limits), all shown buttons functional, no dead buttons; screenshots saved.

### Stage 4 — 3D lobby & doorway/portal (+ matchmaking hall shell)
- **Tasks:** `LobbyBuilder` (lavender tiled plaza, glowing blue portal frame with "PLAY" sign, paw banners, cherry trees, fences, hedges, signboard "BALL HUNT", stadium backdrop); lobby cat avatar + server-authoritative lobby walking (camera-relative movement, bounds, animation walk/idle, third-person lobby camera with rotation); other players visible in lobby; portal trigger → fade/teleport to neon `Matchmaking Hall` (3D room, blue light strips) and open mode-select state; Back returns to plaza; lobby queue status pill placeholder.
- **Tests:** Lune tests for lobby bounds/portal trigger/state transitions (pure helpers); Studio Play Solo walk to portal → hall; Local Server 2 clients see each other in lobby (if automatable, else documented NOT RUN with manual checklist).
- **Acceptance:** Play → walkable 3D lobby resembling Reference B top-right, physical doorway leads to hall, Back returns; evidence screenshots.

### Stage 5 — Mode selection (1v1–5v5) & queue/matchmaking flow
- **Tasks:** shared `Matchmaking.luau` (queues per mode 1..5, join/leave, full, ready, bot backfill timer, labelled bots, stadium busy FIFO, disconnect cleanup, start/stop room); server `MatchmakingService` + `MatchRoom` (using existing `MatchSim`, mode team size, roster of humans + labelled bots, targeted sync/events, result → lobby); client `ModeSelectGui` (Reference B bottom-left: title pill, 5 neon cards with cat icons, Back; queue state panel with counts/real vs bots/status/cancel; "Stadium busy" state); lobby queue pill "Waiting for players… X/Y"; transition into match (teleport camera/state to stadium room placeholder) and back to lobby on match end.
- **Tests:** Lune `spec_matchmaking` covering every mode 1v1..5v5: join until full → ready; cancel/leave; disconnect; queue full rejection; insufficient players stays waiting then bot backfill after timer with `isBot` labels; bot fill disabled stays waiting; stadium busy FIFO; all leave frees queue; room roster exact 2×N; team balance; result returns players to lobby. Studio: solo player selects each mode, sees queue status, bots clearly labelled, match starts; Back/Cancel works; Local Server 2 clients combine into a queue (best effort).
- **Acceptance:** all five modes selectable and start with exact team counts; queue handles leaving/disconnect/full/insufficient; bots labelled; screenshots of mode screen + queue status; automated tests pass.

### Stage 6 — Large 3D stadium
- **Tasks:** new `StadiumBuilder` + `Config.Arena` 160×96 (20×12 tiles of 8) proposal; checker pitch, markings, big goals with checkered nets, stands/crowd, 4 floodlight towers, banners/flags, cherry/green trees, bushes/flowers/fences, bright lighting; third-person match camera integrated; retire old overhead camera & top-down arena; retune movement/ball/pass ranges; bots sized per mode; ensure lobby/stadium/hall zones separated.
- **Tests:** updated `spec_config` (dimensions, tiles, valid scores lines/bounds, third-person camera math, modes 1–5); `spec_rules`/`spec_simulation` adapted; bot-only full matches 1v1, 2v2, 3v3, 4v4, 5v5 end legally and rematch; previously 59 checks preserved/adapted; Studio: stadium screenshot from third-person camera, measure instance count, run Play Solo with bots.
- **Acceptance:** genuinely large, readable stadium matching Reference B bottom-right composition (pitch/stands/lights/trees/goals); third-person camera keeps cat + ball readable; tests green; performance acceptable; evidence screenshots.

### Stage 7 — Core gameplay in 3D match (kick, camera-relative controls, full loop)
- **Tasks:** kick rule in `MatchSim` + `Config.Ball` tunables + snapshot/events; aim vector support for pass/kick (keep old `requestPass(id)` compatibility for tests; add optional aim); camera-relative movement conversion + `Kick` remote + `InputController` updates (PC keyboard/mouse, touch joystick, Pass/Kick buttons; camera drag; no movement before Play/in menu; lobby vs match input contexts); match HUD rebuilt to Reference B (cat-face scoreboard, timer, Pass/Kick buttons, joystick, announcements, result); result overlay → return to lobby; loading transition; `MatchService` split into `MatchRoom` etc.; `BotBrain` adjustments for modes 1–5 (+ optional kick usage if stable); mobile layout responsive with safe areas.
- **Tests:** `spec_kick` (carrier-only, cooldown, direction/aim, loose pickup/intercept, direct kick goal once, own-goal no score, attribution cleared, no double score, removed kicker safe, snapshot state); updated rules/sim/bots tests for 1v1..5v5; Studio Play Solo end-to-end: join → menu → Play → lobby → walk portal → select mode → queue → bots fill (labelled) → match → move/pass/kick/steal/score/timer → match end → result → lobby; multi-client Local Server 2–4 clients (best effort; otherwise documented NOT RUN + manual checklist); screenshots/evidence.
- **Acceptance:** full journey works end-to-end in Studio; each action verified; bugs fixed or logged honestly.

### Stage 8 — Animations & visual polish
- **Tasks:** complete animation sets front/back for Idle/Run/Kick/Pass/Celebrate; sprite/ball animation hooks on events; held ball, pass/kick flight arc/spin, dust puffs under run, speed lines on pass, star sparkles on goal/celebrate, goal flash/confetti; refine UI icons/glows/outlines/typography; polish lobby/stadium lighting & colours against references; menu hero composition.
- **Tests:** animation selector tests; Studio screenshots of each action both teams, lobby, menu, mode screen, match; visual side-by-side comparison vs both references recorded in `PROJECT_PROGRESS.md`.
- **Acceptance:** visually coherent with Reference A/B; all action animations observed; owner visual review checkpoint.

### Stage 9 — Mobile/PC QA, multi-client tests, docs & handoff
- **Tasks:** PC keyboard/mouse full pass; Studio device emulation (phone landscape/portrait, tablet: touch joystick, Pass/Kick, camera drag, UI scaling/safe areas); Local Server multi-client checks (1v1..5v5 queue with 2+ clients as far as environment allows); disconnect/leave tests; performance check; fix defects; update `PROJECT_PROGRESS.md`, `ARCHITECTURE_AND_CONTROLS.md`, `TESTING.md`, `PROJECT_STATUS.md`, `WORK_LOG.md`, `DECISIONS.md`, `HANDOFF.md`; final build hash; list untested items honestly (real physical device test requires owner).
- **Acceptance:** acceptance checklist (§20) statuses honestly marked; all evidence filed; handoff ready.

## 16. Verification & evidence plan

| Level | What | Tooling / method |
| --- | --- | --- |
| Automated logic (Lune) | Config invariants, matchmaking/queue rules, kick rules, MatchSim rules, bot full matches 1v1–5v5, sprite data completeness, camera math | `powershell -ExecutionPolicy Bypass -File scripts/test.ps1`; add new specs; keep/adapt old 59 checks |
| Static | Luau syntax compiles, Rojo build | included in `scripts/test.ps1`; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` (+ SHA-256) |
| Studio Play Solo (PC) | Each stage's feature; logs (`[BallHunt]` lines, no errors); genuine screenshots | Studio 0.751 build open + Play (F5), window capture helpers in `%TEMP%\opencode\`, evidence copied to `docs/media/stageN_*/` |
| Studio device emulation | Phone/tablet touch joystick, buttons, camera drag, responsive layouts | Studio Test → Device (or equivalent emulation); screenshots; note emulation ≠ real device |
| Studio Local Server | 2+ clients: lobby visibility, queue combining, team balance, disconnect, bot takeover | Studio Test → Local Server; if automation cannot drive it, record NOT RUN + exact manual checklist in docs — never fabricate |
| Real device | Actual phone/tablet | **Not available in this environment** — owner action; marked NOT RUN until owner verifies |
| Visual comparison | Side-by-side vs Reference A/B at each milestone | rendered preview sheets + Studio screenshots stored in repo |

**Honesty rules:** each feature reported with separate Impl/Static/Auto/Studio/Device statuses; if a test cannot run, it is `NOT RUN`, not "should work"; audio audibility requires audible check (or marked unverified); multi-client requires actual multiple clients.

## 17. Decisions proposed (defaults chosen so implementation is not blocked — owner may change any)

| # | Decision | Default proposal | Why / note |
| --- | --- | --- | --- |
| D-01 | Simulation model | Keep existing 2D X/Z authoritative `MatchSim`; 3D is presentation; camera-relative input converted client-side | Preserves tested gameplay, avoids physics rewrite. |
| D-02 | Sprite rendering | Runtime EditableImage pixel textures on upright billboards; fallback = upright voxel-pixel billboards | No uploads; crisp pixels; EditableImage to be verified in Stage 2 spike. |
| D-03 | Bot backfill in queues | Enabled with visible timer (≈8 s) and clearly labelled bots (`[BOT]`/badges); can be disabled in Config | Solo demo/testing possible; never pretends bots are players. |
| D-04 | Kick mechanic | Long directional loose kick; anyone can intercept/catch; direct goal counts for kicker's team; cooldown | Tested by `spec_kick`; bots may ignore it if unstable. |
| D-05 | Stadium size | 160 × 96 studs (20 × 12 tiles of 8) | ~3.1× current area; final tuning by bot matches/camera. |
| D-06 | Match end flow | Result overlay (~5–6 s or click Continue) → return to lobby; no forced auto-rematch loop for players | Matches new flow; MatchSim rematch remains for tests. |
| D-07 | Shop button | Deferred (not shown; prompt allows deferring) | Avoid non-functional buttons; documented deviation from Reference B menu. |
| D-08 | Third arrow-up touch button | Deferred (no jump/sprint mechanic) | Prompt says only if part of designed mechanics; documented. |
| D-09 | Rooms | One active match/stadium at a time, per-mode queues, FIFO "stadium busy" | Conservative for small server sizes; architecture allows multiple rooms later. |
| D-10 | Persistence | Session-only stats/settings (no DataStore) in v1 | Studio often lacks DataStore API access; can add later. |
| D-11 | Branch strategy | Checkpoint-commit `visual-redesign` work, then develop on `3d-redesign`; `main` untouched | Preserves history and protected baseline. |
| D-12 | Pitch/gameplay retune numbers | Provisional values in `Config.luau` + recorded in `DECISIONS.md` | Same policy as Part I. |

No decision here blocks starting Stage 1–2; owner approval of this plan + the Stage 2 art checkpoint are the gates.

## 18. Risks & mitigations

| Risk | Likelihood | Impact | Mitigation / fallback |
| --- | --- | --- | --- |
| EditableImage / ImageContent / Pixelated API unavailable or behaves differently in Studio 0.751 | Medium | High for sprite pipeline | Stage 2 spike first; fallback upright voxel-pixel billboard (guaranteed); record result. |
| Sprites look blurry/aliased or read poorly from third-person distance | Medium | High (visual priority) | 64 px logical grids, Pixelated resample, screen-space pixel scale tuning, Studio screenshots + owner art checkpoint before expanding; iterate grids offline. |
| Art doesn't match Reference A closely enough | Medium | High | Dedicated Stage 2 art gate; side-by-side renders; iterate before Stages 3+ per PDF "if it does not resemble, stop and fix the art". |
| Huge scope vs time/context | High | Medium | Small stages, each committed + tested + documented; protect working playable state at each checkpoint; defer optional extras (Shop, extra button, multi-room). |
| Rewriting MatchService breaks tested rules | Medium | High | Keep MatchSim/BotBrain pure and covered by tests; additive changes only; adapt tests carefully and log intentional changes. |
| 3D camera occlusion/awkwardness (behind cat, stands, lobby walls) | Medium | Medium | Configurable offsets, smoothing, clamps, obstruction raycast; test multiple aspects; iterate in Studio. |
| Stadium/lobby instance count hurts performance | Medium | Medium | Budgets (§14.14); generated crowd texture or sparse blocks; measure instances/FPS in Studio. |
| Multi-client Local Server / device emulation hard to automate | Medium | Medium for claims | Attempt Studio Local Server + Device; if blocked, mark NOT RUN with exact manual checklist; never claim verified. Real device definitely owner-side. |
| `CharacterAutoLoads=false` means no physical player in lobby (rebuild lobby walking) | Medium | Medium | Server-authoritative lobby movement on same X/Z plane with sprite avatar; reuse input/movement patterns; tests for bounds/portal. |
| Mobile UI overlap / safe-area issues | Medium | Medium | Responsive anchors/UIScale/insets; test portrait + landscape emulation; adjust. |
| Bot balance/minor modes (1v1, 2v2) on 160×96 | Medium | Medium | Run bot-only full matches for every mode; tune formation/speeds; document provisional values. |
| Losing existing useful work on uncommitted branch | Low | High | Checkpoint-commit `visual-redesign` before new work; new branch `3d-redesign`. |
| No paid/uploaded/copyrighted assets | Certain constraint | — | All art generated from original pixel grids/code; built-in Studio sounds only; references used as style targets only. |

## 19. Non-goals / deliberate omissions (v1)
- No Roblox default avatars/Humanoid characters; no smooth 3D cat models.
- No uploaded image/audio assets; no paid services; no external APIs; no publishing (owner-only).
- No Shop implementation (deferred per PDF); no jump/sprint (third touch button deferred).
- No multi-room concurrent matches in v1 (queue FIFO); no ranked/progression/economy systems; no DataStore persistence in v1.
- No changes to `main`; no unrelated gameplay redesign.

## 20. Acceptance checklist mapping (PDF → stage)

| PDF checklist item | Stage(s) | Evidence to record |
| --- | --- | --- |
| Both reference images inspected and used as visual acceptance targets | 0, 2, 6, 8 | saved references, comparison sheets, screenshots |
| Blue and red pixel-art cats match Reference A; no generic avatars | 2, 8 | studio sprite screenshots, owner art approval |
| Pixel-art rugby ball matches Reference A | 2, 8 | studio screenshots |
| 3D world + third-person camera with crisp 2D pixel-art characters | 4, 6, 7 | lobby/stadium screenshots, camera tests |
| Main menu appears before gameplay | 3 | Studio screenshot + Play Solo log |
| Play leads to spacious lobby / victory plaza | 4 | Studio screenshots, lobby movement test |
| Physical doorway/portal leads to team/mode selection | 4, 5 | portal trigger test, hall/mode screen screenshot |
| 1v1, 2v2, 3v3, 4v4, 5v5 queues available | 5, 7 | `spec_matchmaking`, Studio queue screenshots |
| Large stadium: generous dimensions, goals, markings, stands, scenery | 6 | screenshots, config tests, instance count |
| Working movement, possession, pass, kick, scoring, score, timer | 7 | `spec_*` tests, Studio end-to-end run |
| Responsive PC keyboard/mouse controls | 7, 9 | Studio PC test log/screenshots, controls doc |
| Responsive mobile joystick + touch buttons | 7, 9 | Studio device emulation screenshots (real device = owner) |
| Full end-to-end flow tested with multiple clients | 9 | Local Server evidence or NOT RUN + manual checklist |
| `PROJECT_PROGRESS.md`, architecture/test notes updated | all | tracker maintained every stage |

## 21. Estimate & immediate next step

| Stage | Estimate |
| --- | --- |
| 1 Setup/checkpoint/API spike | 0.5–1 h |
| 2 Cat & ball pixel-art prototype + sprite pipeline + owner gate | 4–7 h (dominant art effort) |
| 3 Main menu (incl. settings/profile) | 1.5–2.5 h |
| 4 Lobby + portal + hall | 2.5–4 h |
| 5 Matchmaking/queue UI + service + tests | 2.5–4 h |
| 6 Large 3D stadium + camera + retune | 3–5 h |
| 7 Core gameplay (kick, controls, HUD, full loop) | 3–5 h |
| 8 Animations & polish | 2–4 h |
| 9 Mobile/PC/multi-client QA + docs | 2–4 h |
| **Total** | **≈ 21–36 h of agent work**, delivered stage by stage with test evidence |

**Immediate next step after owner approval:** Stage 1 (checkpoint-commit existing `visual-redesign` work, branch `3d-redesign`, verify sprite API in Studio), then Stage 2 (cats + rugby ball art first, owner visual checkpoint). **Nothing will be implemented until the owner approves this plan.**
