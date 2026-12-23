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

The owner's agency prompt asked for autonomous end-to-end delivery and said to make reasonable assumptions when details are missing. The brief also says not to invent open rules silently. Resolution: every open item below has a **configurable** default in `src/shared/Config.luau`, is labelled PROVISIONAL in UI/docs, and can be changed without touching rules code.

| ID | Item | Provisional choice | Alternatives considered | Why this choice | Where to change | Status |
|---|---|---|---|---|---|---|
| O-01 | Match duration | **120 seconds** of Playing time (clock pauses during countdown/goal pause). | 90s, 180s, untimed first-to-N | Matches 2:00 scoreboard in the style reference; long enough for 3+ scores, short enough to test/rematch. | `Config.Match.DurationSeconds` | OPEN → provisional |
| O-02 | Win condition / score target | **First to 3 goals**; if clock expires earlier, higher score wins; tie = **Draw**; automatic rematch after 6s. | First goal wins; fixed timer only; golden goal | Gives both a comeback window and a hard finish; matches "Score & Win" without making one mistake fatal. | `Config.Match.ScoreLimit` | OPEN → provisional |
| O-03 | Empty slots / bots | **Bots enabled** and fill every open slot up to `TeamSize = 3` per team. Human joins replace a bot. If bots are disabled, only available humans play. | No bots until 6 humans; training mode | Brief requires playable 3–5/team while a solo Studio/live session has 1 human; bots also enable realistic automated full-match tests. | `Config.Bots.Enabled`, `Config.Match.TeamSize` | OPEN → provisional |
| O-04 | Matchmaking / team balancing | Humans assigned to the team with fewer humans; ties go to Blue. Max 5 humans/team. Extra humans spectate until a slot opens or next match. No skill-based matchmaking. | Alternating join, manual team select, skill buckets | Even human distribution is simplest fair rule for small servers. | `Config.Match.MaxTeamSize`, `MatchService` | OPEN → provisional |
| O-05 | Exact out-of-bounds restart | Cat centers clamp to pitch; rolling/passed ball clamps and **bounces softly** back into play; no throw-in, no loss, no timeout. | Reset ball to centre; award to other team; free pass | Never punishes with a loss or stoppage; keeps fast flow; satisfies "must not end match or cause loss". | `Config.Arena.BoundsInset*`, `Config.Ball.BounceDamping` | OPEN → provisional |
| O-06 | Steal-on-touch details | Steal radius 1.6 studs between centers; after any possession change a **0.65s grace** blocks another steal, preventing same-frame ping-pong. | No grace; longer stun | Literal "touch transfers" cannot work at 60Hz without a tiny grace window. | `Config.Ball.StealRadius`, `StealGraceSeconds` | Implementation detail, provisional |
| O-07 | Passing details | Aim = current movement input (or facing when idle); chooses best-aligned teammate, falls back to nearest teammate; pass leads target slightly; 44 studs/s; 0.35s pass cooldown; a pass can be intercepted by an opponent or caught by teammate; if it times out/bounces it becomes a loose ball. | Fixed nearest teammate, no interceptions, lob pass | Keeps controls learnable while allowing skill in aiming and interceptions. | `Config.Ball.*` | Implementation detail, provisional |
| O-08 | Kickoff | Blue kicks off the first match; after a goal the conceding team restarts with the ball; alternate first possession each new match. | Winner restarts; center scramble | Rewards the conceding side and is deterministic/testable. | `Config.Match.*Kickoff*` | Implementation detail, provisional |
| O-09 | Camera framing | Straight-down fixed orthographic-looking perspective camera (narrow 38° vertical FOV) whose height fits pitch plus margin on any aspect; portrait shows extra garden above/below. | Slight tilt, orthographic camera | Straight-down matches 2D reference; narrow FOV minimizes perspective distortion of tall trees. | `CameraController`, `Config.Camera` | Implementation detail, provisional |
| O-10 | Match pause durations | Countdown 3s, goal pause 2s, post-match 6s. | 5s/1s/10s | Snappy pacing; enough time to read GOAL/result. | `Config.Match.*Seconds` | Implementation detail, provisional |
| O-11 | AI difficulty | Bots move slightly slower than humans (16.5 vs 18.5 studs/s), chase, cover, keep shape and pass when pressured. | No bots, perfect bots | Gives humans an edge while bots remain competitive. | `Config.Movement.BotSpeed`, `BotBrain` | OPEN → provisional |
| O-12 | Avatar / rendering approach | Do not spawn Roblox avatars; use anchored voxel-part cats generated from original pixel grids with shadows and smooth yaw. | Uploaded sprite billboards, Humanoid avatars | Works offline in Studio with zero asset uploads and preserves original pixel art. | `CatFactory`, `BallFactory` | Implementation choice |
| O-13 | Audio | Use built-in Studio `rbxasset://sounds/...` files that exist in the installed Studio content, pitch/volume adjusted; no uploads. | Uploaded audio IDs, silent game | Avoids external uploads/paid services and broken asset IDs. | `Effects` | Implementation choice |
| O-14 | Persistence/monetization | None in v1: no leaderboards, skins, purchases, teleports, DataStores. | Persistent leaderboards, shop | Not requested; avoids approvals/privacy/cost. | — | Out of scope |
| O-15 | Publishing | Not performed. Owner must publish through Roblox Studio/creator dashboard. | Automated Open Cloud publish | Requires owner account/approval. | `docs/PUBLISHING` section in HANDOFF | Open / owner action |

## C. Alternatives and owner input requested

When convenient, the owner should confirm or change **O-01, O-02, O-03, O-04, O-05, O-11**. Each is a one-line change in `src/shared/Config.luau` (except O-04 behavior in `MatchService`). The current values are playable defaults, not claims of owner approval.

## D. Change log for decisions

| Date | ID | Change | Author |
|---|---|---|---|
| 2026-12-23 | C-01..C-17 | Captured confirmed brief constraints. | Agent |
| 2026-12-23 | O-01..O-15 | Recorded configurable provisional defaults to enable autonomous delivery; flagged for owner approval. | Agent |
