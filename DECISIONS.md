# BALL HUNT — Decisions and Open Questions

Legend: **CONFIRMED** = explicitly stated in the brief / by the owner. **PROVISIONAL** = chosen to deliver an end-to-end playable build after the executing instruction to work autonomously; still needs owner approval and is configurable. **OPEN** = not approved.

## A. Confirmed by the brief (source documents)

| ID | Decision | Source |
|---|---|---|
| C-01 | Game name is **BALL HUNT**; two teams are Blue cats vs Red cats. | Brief §1; agent txt §3 |
| C-02 | Teams support **3–5 players per team**, adapting to availability; never hard-code 3v3. | Brief §2; agent txt §3 |
| C-03 | The team holding the ball attacks the opposing scoring line. | Brief §2 |
| C-04 | The carrier can pass to teammates. | Brief §2 |
| C-05 | An opponent who touches the ball carrier takes possession; the new team attacks in the opposite direction. | Brief §2 |
| C-06 | Reaching the opponent's scoring line with the ball scores a point. | Brief §2 |
| C-07 | Going out of bounds must not automatically end the match or cause a loss. Exact restart behavior is undecided. | Brief §2, §5 |
| C-08 | Visual direction: cute pixel-art cats, bright green checkerboard pitch, wooden fences, trees and cherry blossoms; blue/red team colors; 2D-looking top-down presentation simulated on Roblox's 3D engine. | Brief §1, §3 |
| C-09 | HUD must show Blue/Red score, match timer and clear possession/feedback. | Brief §3 |
| C-10 | Mobile controls: on-screen joystick + Pass button. PC controls: keyboard movement + clearly shown pass key. | Brief §3 |
| C-11 | Assets must be original; do not copy copyrighted game art or Roblox assets. | Brief §3 |
| C-12 | Language Luau, platform Roblox, main runtime Roblox Studio; GitHub is source/doc storage, not a substitute for Studio testing. | Brief §4 |
| C-13 | Mandatory docs: README, PROJECT_PLAN, PROJECT_STATUS, WORK_LOG, DECISIONS, TESTING, HANDOFF. | Brief §7; agent txt §4 |
| C-14 | Never claim something is complete/tested unless actually verified; distinguish code generation, static checks, automated logic tests and Studio tests. | Brief §7; agent txt §4, §6 |
| C-15 | Build the arena prototype before advanced gameplay. | Brief §4; agent txt §2 |
| C-16 | GitHub only stores source/docs; no paid services. | Brief §4; agent txt §6 |
| C-17 | The open items in Brief §5 must not be silently invented; options are recorded and owner asked. | Brief §5 |

## B. Provisional product/technical choices (PROVISIONAL — owner approval required)

The owner's agency prompt asked for autonomous end-to-end delivery and said to make reasonable assumptions when details are missing. The brief also says not to invent open rules silently. Resolution: every open item below has a **configurable** default in `src/shared/Config.luau`, is labelled PROVISIONAL in code comments/docs, and can be changed without touching rules code.

| ID | Item | Provisional choice (as built) | Alternatives considered | Why this choice | Where to change | Status |
|---|---|---|---|---|---|---|
| O-01 | Match duration | **120 seconds** of `Playing` time (clock pauses during countdown and goal pauses). | 90 s, 180 s, untimed first-to-N | Matches the 2:00 scoreboard in the style reference; long enough for 3+ scores, short enough to test/rematch. | `Config.Match.DurationSeconds` | OPEN → provisional |
| O-02 | Win condition / score target | **First to 3 goals**; if the clock expires earlier the higher score wins; a tie at full time is a **Draw**; automatic rematch after 6 s. A goal on the final tick counts. | First goal wins; fixed timer only; golden goal | Gives both a comeback window and a hard finish; matches "Score & Win" without making one mistake fatal. | `Config.Match.ScoreLimit`, `DrawOnTie` | OPEN → provisional |
| O-03 | Empty slots / bots | **Bots enabled**; they fill each team up to `TeamSize = 3` per team by default, and up to 5 when more humans are present. A joining human replaces a bot; if bots are disabled only available humans play. | No bots until 6 humans; training mode | Brief requires playable 3–5/team while a solo Studio session has 1 human; bots also enable realistic automated full-match tests. | `Config.Bots.Enabled`, `Config.Match.TeamSize` | OPEN → provisional |
| O-04 | Matchmaking / team balancing | Humans are assigned to the team with fewer active humans; ties go to Blue. Maximum **5 humans per team** (`MaxTeamSize`); extra humans spectate until a slot opens or on leave. No skill-based matchmaking. Leaving mid-match hands the cat to a bot at the same spot (or clears the pitch when the last human leaves). | Alternating join, manual team select, skill buckets | Even human distribution is the simplest fair rule for small servers. | `MatchService:chooseTeam` / `tryAdmitHuman`, `Config.Match.MaxTeamSize` | OPEN → provisional |
| O-05 | Exact out-of-bounds restart | Cat centers clamp to the pitch inset (no throw-ins, no loss, no time loss). Rolling/passed ball clamps to the walls and **bounces softly** (`BounceDamping = 0.55`) back into play; a pass that times out becomes a loose ball. Score line sits 0.8 studs inside the pitch end; players may reach ±39.35 in X, past the ±39.2 line. | Reset ball to centre; award to other team; free pass | Never punishes with a loss or stoppage; keeps flow fast; satisfies C-07. | `Config.Arena.BoundsInset*`, `Config.Ball.BounceDamping` | OPEN → provisional |
| O-06 | Steal-on-touch details | Steal radius **1.6 studs** between centers; after any possession change a **0.65 s grace** blocks another steal; initial kickoff grace 0.2 s. Combined with O-14's steal-back lockout this prevents same-frame ping-pong while keeping "touch = steal" literal. | No grace; longer stun | Literal touch-transfer at 60 Hz would ping-pong every frame without a tiny grace window. | `Config.Ball.StealRadius`, `StealGraceSeconds`, `InitialStealGrace` | Implementation detail, provisional |
| O-07 | Passing details | Aim = current movement input (or facing when idle; min dot −0.35, behind-aim is fallback); chooses the best-aligned teammate within 55 studs, falls back to nearest. Pass flies at 44 studs/s for up to 2.4 s, leads the target by `velocity × 0.22 s` (cap 4.2), cooldown 0.35 s, minimum distance 0.8. Intended receiver catches within 1.55 studs (+0.25 preference), other teammates within 1.2 (assist), opponents intercept within 1.5. A timed-out/bounced pass becomes a loose ball; loose pickup radius 1.45 with a 0.35 s pickup block. | Fixed nearest teammate, no interceptions, lob pass | Keeps controls learnable while allowing skill in aiming and interceptions. | `Config.Ball.*` | Implementation detail, provisional |
| O-08 | Kickoff | Blue kicks off the first match; after a goal the **conceding team** restarts with the ball; first possession alternates each new match. Slot 1 of each team's formation takes the kickoff. | Winner restarts; center scramble | Rewards the conceding side and is deterministic/testable. | `Config.Match.InitialKickoffTeam`, `AlternateKickoff` | Implementation detail, provisional |
| O-09 | Camera framing | Straight-down fixed perspective camera (38° vertical FOV) whose height fits the pitch plus margin on 16:9, 21:9, 4:3 and 9:16 viewports; portrait shows extra garden above/below. | Slight tilt, orthographic camera | Straight-down matches the 2D reference; narrow FOV minimizes perspective distortion of tall trees. | `CameraController`, `Config.Camera` | Implementation detail, provisional |
| O-10 | Match pause durations | Countdown **3 s**, goal pause **2 s**, post-match **6 s**. | 5 s / 1 s / 10 s | Snappy pacing; enough time to read GOAL/result. | `Config.Match.*Seconds` | Implementation detail, provisional |
| O-11 | AI difficulty & behaviour | Humans 17.5 studs/s (carrier 18.7); bots 19.0 (carrier 16.9). Bots chase, keep shape (formation lanes), support ahead of the ball, pass when pressured (within 5.3 studs, target ≥2 studs ahead and ≥3.2 studs clear), and dodge toward the sideline when a defender is ahead (lookahead 11, lane width 4.5, side-step 5.5). A bot chasing a **held** ball jockeys at **0.85×** speed (16.15) but sprints at **0.99×** (18.81) once the carrier crosses into the chaser's own half. | No bots, perfect bots | Gives humans an edge while bots remain competitive; stops a single trailing bot from tackling on every grace expiry; keeps goals flowing (verified in bot-only simulations). | `Config.Movement.*`, `Config.Bots.*`, `BotBrain` | OPEN → provisional |
| O-12 | Avatar / rendering approach | Do not spawn Roblox avatars (`Players.CharacterAutoLoads = false`); use anchored voxel-part cats generated at runtime from original pixel grids with shadows and smooth yaw. The built place sets `Lighting.Technology = Future` to avoid Studio's legacy-lighting migration prompt. | Uploaded sprite billboards, Humanoid avatars | Works offline in Studio with zero asset uploads and preserves original pixel art. | `CatFactory`, `BallFactory`, `default.project.json` | Implementation choice |
| O-13 | Audio | Built-in Studio `rbxasset://sounds/...` files only, pitch/volume adjusted; no uploads. | Uploaded audio IDs, silent game | Avoids external uploads/paid services and broken asset IDs. | `Effects` | Implementation choice |
| O-14 | Steal-back lockout | The cat that just lost the ball cannot steal it back for **1.1 s** (`StealBackBlockSeconds`, tracked per entity as `stealReadyAt`; preserved by `replaceEntity`, reset on kickoff/new match and on entity creation). The successful tackler gets `stealReadyAt = 0`. Prevents a clean tackle from being instantly reversed by the dispossessed cat. | No lockout, longer stun | Bot-only simulations showed endless steal ping-pong without it; with it, tackles lead to passes and goals. | `Config.Ball.StealBackBlockSeconds` | OPEN → provisional |
| O-15 | Possession speed tiers & formation | Carrier speed is **not** uniformly faster: the human carrier keeps a small edge over any bot (18.7 vs 16.9 as carrier, 16.15 jockeying chaser) but can be run down by a bot sprinting in its own half (18.81). Formation slots (for a team attacking +X, mirrored in X for Red): `{2.5, 0}`, `{−5, −8}`, `{14, 8}`, `{−14, 10}`, `{9, −4}` — slot 1 kickoff taker, slot 2 advanced forward, others cover/outlets. | Uniform carrier boost; old asymmetric formation | Carriers must be able to escape a single trailing defender; mirror-friendly lanes make Blue/Red kickoffs symmetric. | `Config.Movement.*`, `Config.Formation`, `BotBrain:chase` | OPEN → provisional |
| O-16 | Human seating on join | A joining human replaces that team's **lowest-slot** bot (normally slot 1, the kickoff taker) keeping its exact position, velocity, facing and ball links, or takes a free slot if no bot exists. | Replace highest-slot (deep cover) bot | The human enters the play immediately instead of standing at a deep cover spot. | `MatchService:tryAdmitHuman` | OPEN → provisional |
| O-17 | Persistence / monetization | None in v1: no leaderboards, skins, purchases, teleports or DataStores. | Persistent leaderboards, shop | Not requested; avoids approvals/privacy/cost. | — | Out of scope |
| O-18 | Publishing | Not performed. The owner must publish through Roblox Studio / Creator Dashboard. | Automated Open Cloud publish | Requires owner account/approval. | `HANDOFF.md` §10 | Open / owner action |
| O-19 | Server tick & sync rates | Server sim ticks at up to 60 Hz with frame dt clamped to 0.1 s; state snapshots 20 Hz; client input 30 Hz; at most 64 events per snapshot. No Roblox avatars or Humanoids are used. | Higher sync rate | Keeps network payload small while remaining smooth for a top-down arcade game. | `Config.Runtime` | Implementation detail, provisional |

## C. Alternatives and owner input requested

When convenient, the owner should confirm or change **O-01, O-02, O-03, O-04, O-05, O-06, O-07, O-08, O-10, O-11, O-14, O-15, O-16**. Each is a one-line change in `src/shared/Config.luau` (except O-04/O-16 behaviour, which lives in `MatchService`). The current values are playable defaults, **not** claims of owner approval.

Pacing note for the owner: with the current provisional values, bot-only matches finish quickly (3v3 reaches the 3-goal limit around 33 s of sim time, 5v5 around 44 s) because steals happen near midfield and bot attacks are efficient. Raising `ScoreLimit`, lowering `StealRadius`, or raising `StealBackBlockSeconds` are the first knobs to try if a longer match is wanted; human playtesting is still needed to judge balance.

## D. Change log for decisions

| Date | ID | Change | Author |
|---|---|---|---|
| 2026-12-23 | C-01..C-17 | Captured confirmed brief constraints. | Agent |
| 2026-12-23 | O-01..O-15 | Recorded configurable provisional defaults to enable autonomous delivery; flagged for owner approval. | Agent |
| 2026-12-23 | O-01..O-15 | Filled in final implemented values after bot-simulation balancing (2:00/3-goal/3v3; steal grace 0.65 s; pass 44 studs/s, 0.35 s cooldown, 0.22 s lead; bot speed tiers and dodge values). | Agent |
| 2026-12-23 | O-14, O-15, O-16 | Added O-14 steal-back lockout (1.1 s), O-15 speed tiers + mirror-friendly formation, O-16 lowest-slot bot replacement for joining humans; renumbered persistence and publishing to O-17/O-18 to remove the ID clash, added O-19 runtime rates. | Agent |
| 2026-12-24 | D-01..D-12 | Recorded Part II decisions in `PROJECT_PLAN.md` §17 (see Part II section below). | Agent |
| 2026-12-24 | D-13, D-14 | Added D-13 (sprite pipeline via `WritePixelsBuffer`) and D-14 (kick details + edge-case fix) after the Studio probe and Stage 1 tests. | Agent |

---

# Part II — 3D redesign decisions (Master Prompt v2)

Recorded in detail in `PROJECT_PLAN.md` §17; summary of the operative choices:

| ID | Decision | Status |
| --- | --- | --- |
| D-01 | Keep pure-Luau `MatchSim` (X/Z) as authoritative rules engine; 3D world is presentation. | Implemented (Stage 1) |
| D-02 | Cats and rugby ball are original 2D pixel-art sprites generated offline (`tools/art/gen_sprites.py`), rasterised client-side into `EditableImage`s; reference PNGs are style targets only, never shipped or loaded at runtime. | Implemented (data); client factory in Stage 2 |
| D-03 | Sprites rendered as upright billboards with a ground shadow ellipse; fallback = upright voxel-pixel part billboards if EditableImage is unavailable. | Stage 2 |
| D-04 | Large stadium pitch 160×96 studs (20×12 tiles of 8) at world origin z=1600; lobby at origin, neon hall at origin z=220. | Config done (Stage 1); builders in Stages 4/6 |
| D-05 | Third-person orbit camera per zone (`CameraMath.luau` pure math; `CameraController` client adapter). | Math done (Stage 1); controller in Stage 6 |
| D-06 | Kick = long loose directional kick, cooldown-gated, light drag, anyone intercepts, direct kick goal counts once for kicker's team (attribution cleared on pickup/bounce/expiry). | Implemented + tested (Stage 1) |
| D-07 | Exact modes 1v1–5v5 (`Matchmaking.Modes = {1..5}`); per-mode FIFO queues; one stadium match room at a time. | Pure queue done (Stage 1); server wiring in Stage 5 |
| D-08 | Balanced teams; queue handles leave/disconnect/full queue/insufficient players/stadium busy; bots backfill after 8 s wait, always labelled `" [BOT]"`/badge; switchable via `Matchmaking.AllowBotBackfill`. | Pure queue done (Stage 1); UI badges in Stage 5 |
| D-09 | Controls: PC WASD/arrows camera-relative, Space Pass, E Kick, right-mouse drag camera; mobile left joystick, Pass/Kick buttons, right-half drag camera. | Stages 6–7 |
| D-10 | Result overlay returns players to lobby; no forced auto-rematch for humans. Session-only stats/settings (no DataStore v1). Shop button and reference extra arrow-up touch button deferred. | Stages 5/7 |
| D-11 | No uploaded or paid assets; built-in Studio `rbxasset://sounds/*` only. | Ongoing |
| D-12 | Git: all work on `3d-redesign`; `main` never modified or merged; commit per milestone. | Ongoing |
| D-13 | **Sprite API:** `EditableImage:WritePixelsBuffer(Vector2.zero, size, rgbaBuffer)` → `Content.fromObject(img)` → `ImageLabel.ImageContent` with `ResampleMode = Enum.ResamplerMode.Pixelated`. `WritePixels`/`ReadPixels` do not exist in Studio 0.751. Cache one `EditableImage` per generated frame. | Verified by Studio probe (T-008b) |
| D-14 | **Kick details:** speed 62, cooldown 1.2 s, attribution 2.2 s, drag 0.9, self-pickup block 0.4 s, aim = normalised input else facing. A kick crossing the opponent score line in the same tick as the back-wall bounce still scores (attribution kept for that check). | Implemented + tested (Stage 1) |

| D-15 | **Visual approval checkpoint (Stage 2):** owner was shown the generated cat/ball pixel art (offline previews `docs/media/stage2_art/preview_*.png` + live Studio Play Solo screenshots `studio_viewer_*.png`) and asked exactly: "Is this visual design suitable, or would you like me to change it?". **Owner replied explicitly (2026-12-24, after commit `0c2f3bf`): "yes i like now continue without asking me" -> EXPLICIT APPROVAL.** Owner also instructed to continue without further questions. | Approved 2026-12-24 (explicit). |

| D-16 | **Published sprite rendering:** keep EditableImage when it works (Studio); when Roblox blocks it (published place without *Allow Mesh / Image APIs*), `SpriteFactory` draws the same pixel grid as pooled GUI `Frame`s inside the `ImageLabel` (rectangles merged from horizontal runs). The old colour-card-with-letter fallback ("B" square) is used only when grid data is missing. `Workspace:SetAttribute("ForceSpriteFallback", true)` forces the fallback path for tests. | Implemented; verified in Studio under forced fallback (2026-12-25, T-010); live published place NOT RUN (owner republish needed) |
| D-17 | **Hall overlay layout:** header (Back button, title, subtitle) starts below a 70 px top strip so the Roblox top-bar buttons never cover it; floating name tags are hidden in the hall so the mode cards stay readable. | Implemented + built + unit-tested + confirmed in Studio Play Solo on desktop (2026-12-26, T-011, `stage5_hall_after_header_fix.png`); hall portrait layout not re-checked |
| D-18 | **Goal Celebration & Kickoff Reset (UPDATED PDF §15):** match phases `Playing → GoalCelebration (1.2 s) → KickoffReset (3.0 s) → Playing`; server owns the timer; ball at centre (0,0) with zero velocity; protected circle radius 7 studs; cats frozen and clamped outside radius + 0.4 even if teleported; pass/kick/steal/score disabled outside `Playing`; both teams on mirrored `FormationReset` spots (all ≥ 9.4 studs from centre, restart taker at ±8.5 with z=6 so the centre ball stays visible in the third-person camera); countdown shown from snapshot `goalReset.remaining`; at zero the conceding team restarts (keeps O-08) and the clock resumes; a match-ending goal skips the reset; shield is a client visual (3 non-colliding parts), enforcement is server-side. | Implemented 2026-12-26; unit-tested (`spec_goal_reset`, 115/115); Studio Play Solo PASS; multi-client and published checks NOT RUN; owner approval of preview pending (reference-locked version kept after the 10-minute rule) |
