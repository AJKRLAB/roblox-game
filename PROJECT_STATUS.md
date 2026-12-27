# BALL HUNT — Project Status

**Last updated:** 2026-12-27 (Session 3 — reference-locked visual upgrade committed, §15 HUD/overlay rebuild, Replay + loading screen, Studio Play Solo re-verification)
**Current phase:** Phase 3 — Visual previews & design approval (previews now captured in `docs/previews/`, approval pending); Phases 0–1 done; Phase 2 mostly done (loading feedback added; Replay handler added, click not yet runtime-verified); visual rebuild largely in the tree.
**Overall progress (weighted, evidence-based, not feature counting):** **≈86% implemented** (code exists, compiles, builds, logic unit-tested) · **≈64% verified** against the full UPDATED brief (evidence = 115 Lune checks + Studio Play Solo single-client on the 2026-12-27 build).

> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images on pages 9–14, §15 Goal Celebration & Kickoff Reset + preview on page 16).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and `IMPLEMENTATION_PLAN.md` before changing anything.

## 1. Weighted progress (verified, not estimated)

Levels: **Impl** = code exists and compiles; **Verified** = evidence recorded (Lune test / Studio Play Solo / multi-client / device / live). Weights total 100.

| # | Area | Weight | Impl | Verified | Evidence / what is missing |
|---|---|---|---|---|---|
| 1 | Server rules: movement, pass/catch/intercept, steal, kick, scoring, timer, phases, 5 modes, matchmaking, bot backfill, roster/leave/replace | 14 | 14 | 13 | 115/115 Lune checks; no multi-client run |
| 2 | Goal Celebration & Kickoff Reset logic (§15) | 10 | 10 | 9 | 5 test cases in `spec_goal_reset.luau`; Play Solo visual sequence on new build |
| 3 | Player-flow wiring: menu → lobby → hall → queue → match → result → replay / lobby + loading screen | 8 | 8 | 6 | Play Solo PC flow + auto-return to lobby seen on new build; Replay click / Back to Lobby click / Settings / Profile not re-exercised |
| 4 | Cat/ball pixel sprites, animations, icons, effects vs References 1 & 4 | 10 | 9 | 7 | Cat faces/paw/ball icons/star burst/confetti seen in Studio; full animation row audit and swirl trails pending |
| 5 | 3D environment fidelity: lobby plaza, neon hall, stadium vs References 3 & 5 | 14 | 12 | 9 | Rebuilt bigger geometry (2729 world instances) seen in Studio: bright stadium backdrop menu, pastel lobby, clean navy hall, brighter stadium; still short of full reference detail (cherry-blossom perimeter, fence, crowd styling, hall windows) |
| 6 | UI/HUD/overlay fidelity: main menu, mode cards, scoreboard/timer, action buttons, goal overlay, result, mobile layouts | 16 | 14 | 11 | New menu logo/green Play/navy buttons, hall cards, split scoreboard + separate timer, paw Pass / rugby-ball Kick, gold GOAL! + toast + 3s chip + caption, result with Replay + Back to Lobby all seen on new build; mobile layouts unverified |
| 7 | PC controls & camera | 5 | 5 | 4 | W movement + camera framing seen in Play Solo; right-drag orbit, Space pass, E kick not individually asserted this session |
| 8 | Mobile/touch & responsive (joystick, PASS/KICK, safe area, portrait, tablet) | 8 | 6 | 1 | Code compiled; phone-landscape lobby screenshot from earlier build only; no touch interaction exercised |
| 9 | Performance & reliability | 6 | 4 | 1 | Code review only (60 Hz sim / 20 Hz snapshots, pooled GUI effects, 3-part shield); no Studio profile |
| 10 | Publishing & live verification | 5 | 1 | 0 | Owner-only; fallback fix not republished/confirmed live |
| 11 | Docs, backups, handover, automated checks | 4 | 4 | 4 | This session: 115/115 tests, 27/27 syntax, Rojo build 502,890 B, previews + docs refreshed |
| **Total** | | **100** | **86** | **64** | |

## 2. What was done and verified in this session (2026-12-27)

- **Found uncommitted work** in the working tree (from the prior session) — a large visual upgrade: rebuilt menu (`MenuGui.luau`), mode cards (`ModeSelectGui.luau`), star-burst FX (`Effects.luau`), bigger lobby/hall/stadium (`LobbyBuilder.luau`, `StadiumBuilder.luau`, `init.server.luau`), world sprites (`WorldRenderer.luau`), menu camera on the stadium backdrop, closer match camera, new sprites/icons (`SpriteData.luau` 2500 lines, `tools/art/gen_sprites.py`, `preview_icons.png`), `Replay` remote + handler (`MatchService.luau`), loading screen (`init.client.luau`), sprite shield tweaks.
- **Fixes added this session:**
  - `Hud.luau` §15 scoreboard: split blue/red pill, centred "Blue 0 - 0 Red" with dash, cat faces at ends, names fill the gap, possession pips on the top edge, separate navy timer capsule with mode + right-aligned clock hanging under the pill.
  - Removed the pixel-art `goalBurst` sprite from the goal overlay (its hard blocks read as a dark artifact when scaled); gold "GOAL!" wordmark alone, top-right navy "Goal! / <Team> Scored!" toast, cyan "3s" capsule + "No one can reach the ball!" caption, all clear of the cat and timer.
  - Brighter teal action buttons; icons sized/positioned above labels + captions; Pass (paw) left and bigger Kick (rugby ball) right per §15 preview.
  - `UIPadding` inside result BACK TO LOBBY and REPLAY buttons so text no longer touches edges.
  - `setTouchVisible` blanks "SPACE"/"E" captions in touch mode.
  - Hall queue state only on `ModeSelectGui`; HUD queue card hidden when `phase == "hall"` or not queued.
  - `hideDefaultCoreGui()` disables `PlayerList` and `Backpack` core GUI (leaderboard no longer covers the goal toast, top-right corner clear).
  - Removed the bottom-right "Version" watermark from the main menu.
- **Automated checks re-run:** syntax compile **27 files / 0 bad**; `scripts/test.ps1` → **115 passed, 0 failed**; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **502,890 bytes**, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E`.
- **Studio Play Solo on the new build** (0.751, PC, single client, log `0.751.0.7511605_20261227T005244Z_Studio_7E0C8_last.log`): `server ready (v0.2.0) - 2729 world instances`, `client ready`, 4× `match started mode=1v1 players=1` / `match ended mode=1v1`; no game script errors. Observed: menu (logo/paws/green Play/navy Settings+Profile, no watermark, no PlayerList) → Play → lobby (pastel plaza, paw banners, blossom trees, PLAY portal, waiting pill) → hold W → hall (navy header, 5 cards, red Back) → JOIN QUEUE 1v1 (card highlighted 1/2, bot fill 8s, LEAVE QUEUE, others IN ANOTHER QUEUE) → match (split scoreboard, timer capsule, Pass/Kick icons) → goal overlay (GOAL!, toast, 3s chip, caption, cyan shield, confetti, score update) → result overlay (RED TEAM WINS!, faces, 0 : 3, REPLAY + BACK TO LOBBY with padding, auto-countdown) → auto-return to lobby.
- **Not verified this session:** Replay button click (automation was interrupted by the owner before the click was captured — server handler and button exist, runtime click unproven), Back to Lobby click, Settings/Profile panels on the new menu, right-drag orbit, Space/E key press, audio, touch/mobile, Local Server multi-client, profiling, live place.
- **Previews created:** `docs/previews/` with `p1_main_menu.png`, `p2_lobby.png`, `p3_hall.png`, `p3_hall_queued.png`, `p4_match_hud.png`, `p6_goal_overlay.png`, `p7_result.png` + `README.md` reference mapping and approval status. Approval request presented to owner 2026-12-27; no reply recorded yet.
- **Backups:** unchanged — `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 B), `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 B), `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 B); tags `backup-pre-reference-upgrade-20261226`, `backup-pre-goal-reset`.

## 3. Audit — what works (verified or clearly evidenced)

- **Rules & modes (unit-tested):** movement, pass/catch/intercept, steal with grace and steal-back lockout, directional kick, out-of-bounds clamp/bounce, scoring, 120 s clock, first-to-3 / leader / Draw, Countdown → Playing → GoalCelebration → KickoffReset → Playing and MatchOver → newMatch; 1v1–5v5; matchmaking queues with 8 s bot backfill; bot AI; roster replace/removal; team balance rules.
- **Goal Celebration & Kickoff Reset logic:** 1.2 s `GoalCelebration`, 3.0 s `KickoffReset`, ball at centre `(0,0)` with zero velocity, possession cleared, 7-stud protected radius enforced per tick, pass/kick/steal/score rejected because phase is not `Playing`, mirrored `FormationReset`, synced countdown from snapshot, conceding team restarts, match-ending goal skips reset, roster changes during reset safe.
- **Flow (Play Solo PC, 2026-12-27 build):** Main menu → Play → lobby → glowing PLAY portal → Matchmaking Hall → 1v1 queue → 8 s bot fill → match → goals → result overlay → auto-return to lobby. Loading screen `BallHuntLoading` exists until first State.
- **Replay (implemented, not runtime-verified):** `Replay` remote from the result screen only; server checks `rec.inMatch` and `m.overAt`, removes the player from the finished match (bot replaces), returns to hall and re-enters the same mode queue with an aged join time so bots backfill immediately; next `State` re-enters matchmaking.
- **Sprite pipeline:** pixel cats/ball/icons generated by `tools/art/gen_sprites.py` into `SpriteData.luau` (2500 lines); live path uses pooled GUI `Frame` pixel fallback in `SpriteFactory.luau`; forced-fallback Studio check passed 2026-12-25.
- **Foundation:** Rojo 7.8.1 build reproducible; Lune 0.11.2 test suite green; no Datastores/uploaded assets; avatars disabled; server-authoritative remotes with phase guards.

## 4. Audit — gap report vs the six references (build 2026-12-27, 502,890 B)

| Screen / asset | Reference | Current state (new build) | Status |
|---|---|---|---|
| Main menu | Ref 5 top-left, Ref 6 logo | Bright stadium/field backdrop under blue sky, blue "BALL" + cream "HUNT" pixel wordmark with ball + blue/red paw marks, tagline, big Blue/Red cats, green Play pill, navy Settings/Profile, watermark and PlayerList removed. Still: backdrop is a distant stadium with small trees rather than the lush blossom foreground of Ref 6; HUNT lettering is cream rather than yellow/orange | **PASS (close, refinable)** |
| Waiting lobby | Ref 5 top-right | Open pastel plaza, cherry-blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, waiting-players pill 1/10 + caption, local cat with ring; top-right Roblox overlay removed | **PASS (close)** |
| Mode select / hall | Ref 5 bottom-left | Navy "Select Match Mode" trophy header, five bordered cards with cat faces/counts/themed subtitles, JOIN/LEAVE states, red Back; no overlapping 3D signage. Hall background is minimal navy stripes rather than a windowed neon hall | **PASS (overlay) / PARTIAL (hall backdrop)** |
| Arena / stadium | Ref 3, Ref 5 bottom-right, §15 | Bright green checker pitch, white lines, goals/nets, blue/red stands, trees, blue sky; camera closer (20/11/30) showing local cat and goal-to-goal action; perimeter fence / blossom detail still lighter than Ref 3 | **PARTIAL — improved** |
| Blue/Red cats, ball, animations | Ref 1, Ref 4 | Pixel-art cats with scarf/muzzle/outline, big eyes, open mouths; front/back rows, Idle/Run/Kick/Pass/Celebrate, ball frames, icons (paw, ball, cat faces, trophy, gear, profile); now visible in menu, cards and HUD. Full animation-row evidence and reference-perfect palette remain open | **PARTIAL — improved** |
| Effects | Ref 1, Ref 4, §15 | Confetti, floating labels, star bursts (`Effects:starBurst`), built-in sounds, countdown ticks, synced celebrate; swirl trails behind carriers not seen; audio audibility unverified | **PARTIAL** |
| In-match scoreboard / timer | Ref 5, §15 | Split blue/red pill, cat faces + "Blue"/"Red", centred "0 - 0" with dash, possession pips on top edge, separate navy timer capsule below ("1v1 2:00"). Timer text small at 1:1 1366×768 (~21 px) but legible | **PASS** |
| PASS / KICK / joystick | Ref 5, §15 | Teal circular buttons with icon + label + caption: paw Pass left, larger rugby-ball Kick right, SPACE/E captions hidden in touch mode; joystick code exists but not runtime-observed | **PASS (desktop) / UNVERIFIED (touch)** |
| Goal celebration & kickoff reset (§15) | Page 16 preview | Gold "GOAL!" wordmark under timer (burst sprite removed), top-right navy "Goal! / Red Scored!" toast (PlayerList hidden), cyan "3s" capsule + "No one can reach the ball!" caption, cyan ring/shield around centre ball, confetti, score update. Toast/capsule/caption clear of the local cat | **PASS (close)** |
| Result screen | Ref 4/5 UI style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red faces, score, mode/reason, "Replay or return to lobby - auto in Ns", padded green REPLAY + blue BACK TO LOBBY; auto-return observed | **PASS (Replay click unverified)** |
| Mobile layouts / portrait / tablet | Ref 5, §4–5 | Touch mode, joystick, PASS/KICK, safe-area logic, portrait branches exist in code; no runtime device test in new build | **PARTIAL / UNVERIFIED** |
| Hall 3D backdrop | Ref 5 bottom-left | Flat navy gradient/stripes behind the overlay; no window frames / neon strips architecture visible | **PARTIAL** |

## 5. Missing or weak items vs the brief

- **Replay runtime proof:** handler + UI exist; click not exercised in Studio yet.
- **Settings/Profile panels** on the rebuilt menu not re-screenshotted in the new build.
- **Visual fidelity close but refinable:** stadium perimeter (fence/blossoms/crowd), hall backdrop windows/neon, logo HUNT orange/yellow tone, silhouette/effect trails, cat expression set.
- **Mobile runtime proof:** joystick drag, PASS/KICK taps, camera drag, safe areas, portrait, tablet.
- **Multi-client proof:** Local Server M1–M7 not run.
- **Performance profiling** not run; audio audibility not verified.
- **Published build** not verified after the sprite fallback fix (owner republish needed).
- **Deferred by earlier decisions:** Shop button hidden, third Up touch button not built, session-only stats/settings (no DataStores), one match room at a time ("Stadium busy").

## 6. Bugs / known issues

See `KNOWN_ISSUES.md`: K-01 live place not verified; K-02 multi-client not run; K-03 mobile not run; K-05 visual gaps (reduced); K-06 Replay runtime unverified; K-08 result/hall re-capture (result now captured; hall backdrop still light); K-09 audio; K-10 profiling; K-15 bot tuning (1v1 bot won 3–0 in ~33 s vs idle player); K-16 right-drag/E/Space not individually asserted; K-17 runtime edge cases; K-19 visual refinements.

## 7. Blockers

- **Publishing / live verification (Phase 10):** owner-only Roblox account (`DECISIONS.md` O-18). Cannot be done from the repo alone.
- **Runtime verification (Phases 5–9):** Local Server + Device emulation runs still pending.

## 8. Exact next steps (in order)

1. Owner response on `docs/previews/` (approve or list revisions); apply any revision, log in `PROGRESS_LOG.md`.
2. Studio Play Solo quick pass: click REPLAY (confirm rematch starts cleanly), click BACK TO LOBBY, open Settings/Profile, press Space/E and right-drag camera.
3. Phase 5.5 / 9.1 Local Server multi-client M1–M7 (2 clients).
4. Phase 9.2 Device emulation D2–D4 (phone landscape match, portrait hall/HUD, tablet).
5. Phase 8 profiling P1 with numbers recorded.
6. Phase 10 owner private publish + live check U1–U3.
7. Optional Phase 4/6 refinement: stadium perimeter, hall backdrop, logo tone, trails.

## 9. History (condensed)

- **2026-12-23:** Part I top-down delivery (59/59 checks, Play Solo evidence in `docs/media/`).
- **2026-12-24–26:** 3D redesign (Stages 1–9): 160×96 stadium, third-person camera, lobby/hall, EditableImage sprites + GUI pixel fallback (verified forced fallback 2026-12-25), hall header fix, touch input, 1v1–5v5 matchmaking.
- **2026-12-26 afternoon:** Goal Celebration & Kickoff Reset (§15) implemented, 115/115 Lune checks, Studio Play Solo goal sequence (`stage10_*.png`, commits `6912356`, `bacaaf6`).
- **2026-12-26 evening:** full UPDATED PDF re-read, independent verification of tests/build, visual gap audit, backups, docs rewritten (`7a22ce7`, `fb5835e`).
- **2026-12-27 (this session):** visual upgrade + Replay + loading screen + HUD §15 rebuild committed; 115/115 tests, 502,890-byte build; Studio Play Solo flow verified; previews in `docs/previews/`; docs refreshed.
