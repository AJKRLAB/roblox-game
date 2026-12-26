# BALL HUNT — Project Status

> **New docs (UPDATED specification):** `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`. This file keeps the detailed history and the honest status.

## Goal Celebration & Kickoff Reset — §15 of the UPDATED PDF (2026-12-26)

- **Gap found in audit:** old goal flow was `GoalPause` (2 s, ball parked where it was); no centre reset, no protected circle, no countdown, no `GoalCelebration`/`KickoffReset` phases.
- **Implemented:** `Config` (1.2 s celebration, 3.0 s reset, 7-stud protect radius, `FormationReset`); `MatchSim` (`Playing → GoalCelebration → KickoffReset → Playing`, server timer, ball at centre, cats frozen and pushed outside the circle, `goal_reset` event, snapshot `goalReset`); `Hud` (GOAL!, "BLUE/RED SCORED!", `3s` countdown, "No one can reach the ball!"); `WorldRenderer` (cyan shield: ring + glow + ForceField wall, 3 parts, no collision); `Effects` (countdown ticks); `init.client` (banner driven by the snapshot).
- **Unit tests:** `tests/spec_goal_reset.luau` (6 tests) + updates to rules/kick/bots/config; **115 passed, 0 failed**.
- **Build:** `build/BALL_HUNT.rbxlx`, 463,265 bytes, SHA-256 `280d13de…0148d94`.
- **Studio Play Solo (PC, 2026-12-26):** PASS for the visible sequence — GOAL! banner + "RED SCORED!", score 0–1, `3s → 2s → 1s` countdown with "No one can reach the ball!", cyan shield at centre, both cats at reset spots, play resumes at 1:54 with the ball at the conceding side. Evidence: `docs/media/stage3_9/stage10_goal_reset_preview*.png`; log `0.751.0.7511605_20261226T123541Z_Studio_34286_last.log` (`[BallHunt] server ready (v0.2.0) — 2107 world instances`, `[BallHunt] client ready`, `[BallHunt] match started mode=1v1 players=1`, `[BallHunt] match ended mode=1v1`; no game script errors).
- **Design preview:** shown in the preview screenshot; owner response pending (10-minute rule → reference-locked version kept).
- **NOT verified:** multi-client, touch match, phone portrait/tablet, result→lobby in newest build, audible sound, performance profiling, live published place.

## Published sprite bug (2026-12-25)

### Original problem
- In the published experience the blue cat under the "YOU" label showed as a **blue square with the letter "B"**.
- In local Roblox Studio (Play Solo) the same place showed the real blue pixel-art cat (Reference 2: blue cat under "YOU", PLAY portal, glowing circular spawn pad, trees/fences/road/lighting, bottom instruction UI).

### Actual root cause
- `src/spritekit/SpriteFactory.luau` draws sprites with `AssetService:CreateEditableImage` and `EditableImage:WritePixelsBuffer`.
- Roblox blocks these APIs in published experiences unless the place owner is ID-verified and turns on **Experience Settings → Security → Allow Mesh / Image APIs**. Studio Play Solo does not apply this block, so the bug did not show locally.
- When the API call failed, the old fallback drew a team-coloured card with a letter glyph. For the Blue team that glyph was `"B"`, which gave the blue square with "B". The same fallback also replaced the ball, icons, menu cats and faces.

### Fix
- `src/spritekit/SpriteFactory.luau` only (no new scripts, no new dependencies, no restricted APIs):
  - Keep the EditableImage path when it works (Studio stays as before).
  - Replace the fallback with a real pixel renderer: each sprite grid is merged into rectangles (horizontal runs merged vertically), then drawn as pooled `Frame`s inside the existing `ImageLabel`. It uses only normal GUI objects, so it works in published places, on PC and on mobile, with no image uploads.
  - Rectangles are cached per sprite key; pixel frames are hidden when EditableImage succeeds.
  - Attribute `SpriteRenderMode` is set to `"EditableImage"`, `"Pixels"` or `"Card"` for each label.
  - The colour card with letter stays only as a last resort when grid data is missing.
- Measured rectangle counts (worst case): cat 435, icons 149, ball 110–163 per frame.

### Files
- Modified: `src/spritekit/SpriteFactory.luau` (fallback renderer).
- Unchanged consumers that use the same factory: `src/spritekit/SpriteEntity.luau`, `src/client/WorldRenderer.luau`, `src/client/MenuGui.luau`, `src/client/Hud.luau`, `src/client/ModeSelectGui.luau`.
- Unchanged test hook: `Workspace:SetAttribute("ForceSpriteFallback", true)` — forces the non-EditableImage path in Studio to simulate the published condition.

### Tests performed
- Lune test runner (`./tools/bin/lune.exe run tests/run`): **110 passed, 0 failed**.
- Rojo build (`./tools/bin/rojo.exe build default.project.json -o build/BALL_HUNT.rbxlx`): **OK**, 450548 bytes.
- Studio Play Solo with `ForceSpriteFallback = true` (temp test place outside the repo, 2026-12-25 23:16Z): **sprite fallback works** — see "Forced-fallback Studio check" below. Screenshot saved as `docs/media/fallback_pixels_studio.png`.
- Studio Play Solo with the normal path (EditableImage): not rerun after this change; the EditableImage code path was only changed to hide pixel frames on success.

### Forced-fallback Studio check (2026-12-25, PASS)
- Method: built a temp place outside the repo from the same source tree plus one server script that sets `Workspace:SetAttribute("ForceSpriteFallback", true)`. In Studio Play Solo this turns off EditableImage, which is the published-place condition.
- Log lines in the Studio session:
  - `[FallbackTest] ForceSpriteFallback set`
  - `[BallHunt] server ready (v0.2.0) — 2107 world instances`
  - `[BallHunt] client ready`
  - `[BallHunt] match started mode=1v1 players=1`
  - No sprite, module or script error from `BallHuntClient` / `SpriteKit` in the Output log.
- Screenshot `docs/media/fallback_pixels_studio.png` (arena match view, 1v1, 1280×697): the blue cat under "YOU" is real pixel art (partly behind the red bot's name label), the red bot cat is real pixel art, the two HUD team faces (blue left, red right) are real pixel art, and the KICK / PASS buttons are real pixel art. **No blue square with "B" anywhere.**
- Limit of this check: it was the arena match view, not the lobby menu/hall view. Menus, portal and hall use the same factory function, so they get the same fallback.

### Remaining issues / not verified
- **Published experience was not tested or changed from here.** Publishing is owner-only (`DECISIONS.md` O-18). The owner must republish the place (Studio → File → Publish to Roblox) for the fix to reach players.
- **Mobile/touch** was not tested; the fix uses only standard GUI `Frame`s, which work on all clients.
- **Lobby/menu view with the fallback was not screenshotted**; only the arena match view was seen (cats, HUD faces, buttons).
- Do **not** publish menu/3D-redesign work from this branch by accident: the fix is in `src/spritekit/SpriteFactory.luau` only.
- Optional (no longer required): owner can enable **Allow Mesh / Image APIs** to use the EditableImage path in the published place. Without it, the pixel renderer is used and looks the same.
- **Published matches Reference 2:** NOT CONFIRMED YET. It depends on the owner republishing and checking the live game.

## Part II (Master Prompt v2, 3D redesign) status — see `PROJECT_PROGRESS.md`

Stages 0–8 are built (menu, 3D lobby + portal, matchmaking hall with 1v1–5v5 mode cards, 160×96 stadium, third-person camera, kick/pass HUD, animations, sprites). Studio Play Solo evidence is in `docs/media/stage3_9/` (PC) and `docs/media/stage2_art/` (art). Lune tests: 110 passed, 0 failed. Not verified: touch controls in a match, Local Server multi-client, real phone, live published place. Full detail, pending tasks and next steps: `PROJECT_PROGRESS.md`.

**Last updated:** 2026-12-26 (Goal Celebration & Kickoff Reset implemented; 115/115 Lune tests; Studio Play Solo verified; see `PROGRESS_LOG.md`)
**Current phase:** UPDATED-spec implementation done for §15 in code + unit tests + Studio Play Solo; multi-client, mobile match, performance and published checks remain.
**Overall progress:** **≈90%** of planned work implemented; **≈78%** verified across all required targets (unit tests + Studio Play Solo PC only). Multi-client, touch match, perf profiling and live published checks are NOT verified — see `QA_CHECKLIST.md`.
**Studio runtime verification:** **Play Solo only** — desktop keyboard mode, single client, 1280×697 window. Mobile/touch, multi-client and device checks were not performed.

## Progress accounting (2026-12-23, Phase 6 scope — earlier status, Part I)

Weighted by the plan's effort estimates (38 units total). A unit only counts when its acceptance check has actually been run; partial units are credited where the Play Solo acceptance check passed but the mobile/multi-client/device part did not.

| Phase | Weight | Verified | Status | Notes |
|---|---|---|---|---|
| 0. Audit, plan, docs, setup | 3.0 | 3.0 | **DONE** | Git baseline `54f20d6`, Rojo 7.8.1 + Lune 0.11.2 in git-ignored `tools/bin/`, build/test scripts. |
| 1. Map prototype | 5.0 | 4.5 | **DONE for PC; device framing unverified** | Full arena visible in Studio Play Solo. Camera fit for 16:9/21:9/4:3/9:16 is unit-tested only; no Studio device emulation. |
| 2. Characters, ball, movement | 6.5 | 6.5 | **DONE (single-client PC)** | Cats, ball and sim verified by tests and seen in Studio; local cat moved under injected keyboard input. Multi-client attribution untested. |
| 3. Core mechanics | 8.5 | 8.5 | **DONE (automated)** | Passing, catching, interception, stealing, OOB clamping/bounce, scoring, timer, phases, Draw/winner, rematch and bot-only full matches all pass in Lune. |
| 4. HUD, UI, feedback, controls | 6.5 | 4.75 | **PARTIAL** | HUD, overlays, tips, pass button and event labels seen in Play Solo (one PC window size). Touch joystick/pass not runtime-verified; other viewports not observed. |
| 5. Multiplayer, balancing, polish | 5.0 | 3.0 | **PARTIAL** | Join/replace/spectator/robustness implemented and code-audited; bot balancing verified in simulation; P5.4 multi-client Local Server check not performed. |
| 6. Release preparation | 3.5 | 3.25 | **DONE for Play Solo scope** | 59/59 Lune checks, final Rojo build, Studio Play Solo run with no server/client errors, docs finalised. Publishing not performed (owner-only). |

## Verification levels (see `PROJECT_PLAN.md` §7)

`Impl` = implemented & code-reviewed · `Static` = compiles/builds · `Auto` = Lune test passed · `Studio` = observed in Roblox Studio Play Solo · `Device` = phone/tablet emulation or real device.

| Feature | Impl | Static | Auto | Studio | Device |
|---|---|---|---|---|---|
| Arena: 80×45 pitch, 16×9 checker tiles, goals, fences, paths, trees, blossoms (1718 instances) | ✅ | ✅ | ✅ (config invariants) | ✅ | ❌ not run |
| Blue/Red voxel pixel-art cats + ball (anchored parts, no avatars) | ✅ | ✅ | ✅ (theme grids) | ✅ | ❌ not run |
| Fixed overhead camera fitted to aspect | ✅ | ✅ | ✅ (fit math for 4 aspects) | ✅ 16:9-ish window only | ❌ not run |
| Movement: WASD/arrows, instant, diagonal-normalised, clamped | ✅ | ✅ | ✅ | ✅ via injected `D` (see TESTING T-007) | ❌ touch joystick not run |
| Passing: aim/facing, lead, flight, catch, assist catch, interception, cooldown, failure | ✅ | ✅ | ✅ | ⚠️ HUD showed `RED PASS` and "CUT OUT THE PASS!" after injected input; not asserted in Studio | ❌ touch PASS button not run |
| Steal on touch, grace window, steal-back lockout, attack-direction flip | ✅ | ✅ | ✅ | ✅ seen as `STEAL!` label and `RED BALL`/`BLUE BALL` changes | ❌ |
| Scoring, conceder kickoff, alternate kickoff, 120 s clock, first-to-3, leader/Draw, auto-rematch | ✅ | ✅ | ✅ | ✅ `GO!`, `RED KICKOFF`, 0–2 in play, `BLUE WINS! 3–2`, `NEXT MATCH IN 1s`, `MATCH 7` after `MATCH 2` | ❌ |
| Out-of-bounds: clamped cats/ball, soft bounce, no match end | ✅ | ✅ | ✅ | ⚠️ not individually observed in Studio | ❌ |
| Bots fill teams, chase/support/defend/pass/dodge, human replaces lowest-slot bot | ✅ | ✅ | ✅ (3v3, 5v5, default clock) | ✅ bots visibly moving, passing, scoring, stealing | ❌ multi-human |
| HUD: score pills, clock, possession chip, tips, markers, PASS button, PC hints, countdown, GO, result panel | ✅ | ✅ | ✅ (event handling compiled; logic in Studio only) | ✅ | ⚠️ touch layout untested; scale logic in code only |
| Effects: built-in sounds, confetti, particles, trail, markers | ✅ | ✅ | ⚠️ no audio assertions | ✅ confetti/floating labels/chips seen; audio not audible in captured frames | ❌ |
| Multi-human roster: balanced teams, max 5/team, spectator overflow, mid-match leave | ✅ | ✅ | ⚠️ slot/replace rules tested at sim level; roster service static-audited | ❌ single-client only | ❌ |
| Publishing to Roblox | ❌ not performed (owner-only) | — | — | — | — |

## Completed (verified)

- **Tooling:** Rojo 7.8.1 and Lune 0.11.2 binaries present in `tools/bin/`; `scripts/bootstrap-tools.ps1`, `scripts/build.ps1`, `scripts/test.ps1`; git baseline commit `54f20d6` plus the delivery commit on `main`.
- **Automated checks:** `powershell -ExecutionPolicy Bypass -File scripts/test.ps1` → **59 passed, 0 failed** (14 Luau syntax compiles; config invariants; MatchSim movement/clamping/passing/catching/interception/stealing/loose balls/scoring/clock/phases/snapshots/roster; BotBrain unit checks; full bot-only 3v3, 5v5 and default-clock matches). Details in `TESTING.md`.
- **Build:** `powershell -ExecutionPolicy Bypass -File scripts/build.ps1` → `build/BALL_HUNT.rbxlx`, **161,750 bytes**, SHA-256 `9A80DF5ED80664869307AA82E3AE50BEA9A3D8D8992CA56C9FB909A55AF635B1`.
- **Studio Play Solo (built place, 2026-12-23):**
  - Studio log lines: `[BallHunt] server ready (v0.1.0) - 1718 arena instances` and `[BallHunt] client ready (touchMode=false)`; no `FLog::CreatorError` entries for the session.
  - Screenshots in `docs/media/`: `studio_countdown.png` (countdown "1", `RED KICKOFF`, match 2), `studio_go_kickoff.png` (`GO!`, 2:00, `RED BALL`), `studio_pass_in_flight.png` (1:57, `YOU` cat displaced to the right flank after injected `D` hold + Space tap, `RED PASS` chip, "CUT OUT THE PASS!" tip), `studio_inplay_match.png` (0–2 in play, `BLUE BALL`, `STEAL!` label, "SUPPORT THE CARRIER" tip), `studio_match_over.png` (`BLUE WINS!`, `BLUE 3 – 2 RED`, result panel, `NEXT MATCH IN 1s`, match 7).
  - Two real Studio runtime bugs were found and fixed during the session (see `TESTING.md` B-06/B-07).
- **Documentation:** all seven mandatory files updated to match the verified state; provisional decisions listed for owner approval.

## Not verified / known limitations

- **Mobile touch controls** (virtual joystick and PASS button) are implemented and compiled but never exercised at runtime or in device emulation.
- **Other viewport sizes** (21:9, 4:3, phone landscape, portrait) are covered by the camera-fit unit test only; HUD layout was observed only at a single PC window size (~1280×697 client area inside Studio).
- **Multi-client Local Server** (2+ players, team balancing, bot replacement at runtime, spectator overflow) has not been run; roster code was checked statically and its simulation-level building blocks are unit-tested.
- **Audio** uses built-in Studio `rbxasset://sounds/...` paths; no error appeared in Studio, but sound output itself was not verified.
- **Publishing** to Roblox was not performed (requires owner account/approval).
- **Bot difficulty/pacing** is provisional: in bot-only simulations goals arrive fast (3v3 ends by score limit around 33 s of sim time, 5v5 around 44 s), and in the observed Play Solo runs the bot teams scored freely against the idle/injected-input test cat. A human carrier (18.7 studs/s) is faster than a jockeying bot chaser (0.85 × 19.0 = 16.15) but slower than a bot sprinting in its own half (0.99 × 19.0 = 18.81). This needs human playtesting before being called balanced.

## Blocked / owner actions

- **Owner sign-off** on provisional rules (O-01…O-16 in `DECISIONS.md`); each is a one-line change in `src/shared/Config.luau` except team assignment (`MatchService`).
- **Owner publishing** through Roblox Studio / Creator Dashboard (checklist in `HANDOFF.md` §10).

## Next tasks

1. Open the place, use **Test → Device** to verify phone landscape/portrait framing, joystick and PASS button, and tune safe areas if needed (P1.5/P4.2/P4.5/P6.2).
2. Run **Test → Local Server** with 2–3 players to verify even team splits, bot replacement, spectator overflow, and human passing/stealing against bots (P5.4).
3. Playtest with real humans to judge bot pace and the provisional rule values (O-01, O-02, O-11, O-14, O-15).
4. Owner publishes the place once rules are approved (`HANDOFF.md` §10).
