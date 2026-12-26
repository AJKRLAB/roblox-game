# BALL HUNT — Project Status

**Last updated:** 2026-12-26 (evening re-audit session — full UPDATED PDF, repository, tests and evidence screenshots re-inspected)
**Current phase:** Phase 3 — Visual previews & design approval. Phases 0–1 are done for this session; the foundation (Phase 2) works but has three small gaps listed below.
**Overall progress (verified accounting, not feature counting):** **≈79% implemented** (code exists, compiles, builds, logic unit-tested) · **≈50% verified** against the full UPDATED brief (evidence = Lune unit tests + Studio Play Solo only).
**Newer numbers supersede the earlier "≈90% / ≈78%" estimates.** Those counted feature existence; this recount also weights the visual fidelity the six references require. See the table in §1.

> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images on pages 9–14, §15 Goal Celebration & Kickoff Reset + preview on page 16).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and `IMPLEMENTATION_PLAN.md` before changing anything.

## 1. Weighted progress (verified, not estimated)

Levels: **Impl** = code exists and compiles; **Verified** = evidence recorded (Lune test / Studio Play Solo / multi-client / device / live). Weights total 100.

| # | Area | Weight | Impl | Verified | Evidence / what is missing |
|---|---|---|---|---|---|
| 1 | Server rules: movement, pass/catch/intercept, steal, kick, scoring, timer, phases, 5 modes, matchmaking, bot backfill, roster/leave/replace | 14 | 14 | 13 | 115/115 Lune checks; no multi-client run |
| 2 | Goal Celebration & Kickoff Reset logic (§15) | 10 | 10 | 9 | 5 test cases in `spec_goal_reset.luau`; Play Solo visual sequence (earlier session) |
| 3 | Player-flow wiring: menu → lobby → hall → queue → match → result → lobby / replay | 8 | 7 | 4 | Play Solo PC flow seen; **no Replay offer**; result → lobby not re-captured in newest build |
| 4 | Cat/ball pixel sprites, animations, effects vs References 1 & 4 | 10 | 7 | 5 | Front/back idle/run/kick/pass/celebrate frames exist; face/eye palette differences; logo/effects partial |
| 5 | 3D environment fidelity: lobby plaza, neon hall, stadium vs References 3 & 5 | 14 | 10 | 5 | All three worlds built and seen in Studio; look is materially different from the references (see §4) |
| 6 | UI/HUD/overlay fidelity: main menu, mode cards, scoreboard/timer, action buttons, goal overlay, result, mobile layouts | 16 | 11 | 4 | All screens exist; major visual gaps vs References 4/5/§15; touch layouts runtime-unverified |
| 7 | PC controls & camera | 5 | 5 | 4 | Keyboard movement seen in Play Solo; right-drag camera not individually asserted |
| 8 | Mobile/touch & responsive (joystick, PASS/KICK, safe area, portrait, tablet) | 8 | 6 | 1 | Code compiled; one phone-landscape lobby screenshot only; no touch interaction exercised |
| 9 | Performance & reliability | 6 | 4 | 1 | Code review only (60 Hz sim / 20 Hz snapshots, pooled GUI effects); no Studio profile |
| 10 | Publishing & live verification | 5 | 1 | 0 | Owner-only; fallback fix not yet republished/confirmed live |
| 11 | Docs, backups, handover, automated checks | 4 | 4 | 4 | This session: 115/115 tests, Rojo build, tag + backup copies, docs refreshed |
| **Total** | | **100** | **79** | **50** | |

## 2. What was done and verified in this session (2026-12-26, evening)

- **Read the entire UPDATED PDF** (16 pages): extracted all text and viewed all 7 embedded images — page 1 / page 14 BALL HUNT logo, page 9 Ref 1 asset sheet, page 10 Ref 2 concept, page 11 Ref 3 overview, page 12 Ref 4 sprite set/HUD, page 13 Ref 5 Roblox journey, page 16 §15 Goal Celebration preview.
- **Re-inspected the repository**: branch `3d-redesign`, working tree clean, HEAD `bacaaf6` (matches `origin/3d-redesign`). 27 `.luau` source files (26 in `src/` + viewer), 10 spec files + helpers + runner in `tests/`.
- **Automated checks re-run:** `./tools/bin/lune.exe run tests/run` → **115 passed, 0 failed**.
- **Place build re-run:** `./tools/bin/rojo.exe build default.project.json -o <temp>` → **OK, 463,265 bytes**, SHA-256 `280D13DE2FBB8A3EF3D5F41897EE2CBF6DF3B28CBC76C0923725C5A5A0148D94`.
- **Build drift found:** the working `build/BALL_HUNT.rbxlx` on disk is **543,270 bytes**, SHA-256 `E086DBD5…F9FC90` (a Studio-saved copy; contains the same 27 scripts including `startKickoffReset`). Docs previously quoted 463,188 / 463,265 only. Both versions are now backed up; the 463,265 source build is reproducible at any time.
- **Backup created:**
  - git tag `backup-pre-reference-upgrade-20261226` on `bacaaf6` (covers all source/docs);
  - `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx` (543,270 bytes, the on-disk Studio-saved place);
  - `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx` (463,265 bytes, built from HEAD);
  - existing `backups/BALL_HUNT_pre_goal_reset_v0.2.0.rbxlx` (531,318 bytes) and tag `backup-pre-goal-reset` remain.
- **Viewed all Studio evidence screenshots** in `docs/media/stage3_9/` and `stage2_art/` and compared them to the six references. Result: the flow works, but most screens are not yet visually faithful (§4).
- **Not re-run this session:** Roblox Studio Play Solo, Local Server, Device emulation, profiling, publishing. Studio evidence below is from earlier sessions and is dated as such.

## 3. Audit — what works (verified or clearly evidenced)

- **Rules & modes (unit-tested):** movement, pass/catch/intercept, steal with grace and steal-back lockout, directional kick, out-of-bounds clamp/bounce, scoring, 120 s clock, first-to-3 / leader / Draw, Countdown → Playing → GoalCelebration → KickoffReset → Playing and MatchOver → newMatch; 1v1–5v5; matchmaking queues with 8 s bot backfill; bot AI; roster replace/removal; team balance rules.
- **Goal Celebration & Kickoff Reset logic:** 1.2 s `GoalCelebration`, 3.0 s `KickoffReset`, ball moved to centre `(0,0)` with zero velocity, possession cleared, 7-stud protected radius with per-tick server clamp (cat inside radius + 0.4 is pushed out), pass/kick/steal/score rejected because the phase is not `Playing`, both teams placed on `Config.FormationReset` (outside circle, spaced ≥ 2 studs), synced `3s` countdown derived from snapshot, conceding team restarts, match-ending goal skips the reset, roster changes during reset do not freeze/duplicate the ball. Snapshot carries `goalReset`; client shows the overlay from snapshot only.
- **Flow (Play Solo PC, earlier sessions):** Main menu → Play → lobby plaza → glowing PLAY portal → Matchmaking Hall → select 1v1 queue → 8 s bot fill → match start → goal → result overlay → return; mobile-landscape lobby screenshot (iPhone 17 Pro emulation) exists; settings/profile panels exist; queue leave, hall back, leave match remotes exist.
- **Sprite pipeline:** pixel cats/ball/icons generated by `tools/art/gen_sprites.py` into `SpriteData.luau`; live path uses `AssetService:CreateEditableImage` + pooled GUI `Frame` pixel fallback in `SpriteFactory.luau`; forced-fallback Studio check passed 2026-12-25 (fix for the published "blue square with B").
- **Foundation:** Rojo 7.8.1 build reproducible; Lune 0.11.2 test suite green; no Datastores/uploaded assets; avatars disabled; server-authoritative remotes with phase guards.

## 4. Audit — gap report vs the six references (Done / Partial / Missing / Broken)

| Screen / asset | Reference | Current state (from evidence screenshots) | Status |
|---|---|---|---|
| Main menu | Ref 5 (top-left), Ref 6 logo | Dim dusk 3D plaza under a dark wash; logo is plain white "BALL" + yellow "HUNT" text with a ball sprite (no blue/yellow pixel lettering, no blue/red paw marks); Play button blue, not green; cats smaller and low-left; no bright sky/cherry-blossom backdrop | **PARTIAL — rebuild** |
| Waiting lobby | Ref 5 (top-right) | Narrow cyan/pink path from pad to a plain blue box portal with two lamp posts; sparse; floating 3D signs ("VICTORY PLAZA", "TEAM UP • SCORE!"); no cherry-blossom trees, paw banners, stadium backdrop, stairs, or "Waiting for players… n/10" pill | **PARTIAL — rebuild** |
| Mode select / hall | Ref 5 (bottom-left) | Dark neon hall; 3D wall signage overlaps the overlay ("BACK", "CHOOSE A MODE…", hall title); 5 cards crammed at the bottom; no red Back button; card art/typography not like the reference's navy trophy header + tall bordered cards | **PARTIAL — rebuild** |
| Arena / stadium | Ref 3, Ref 5 (bottom-right), §15 | 160×96 green checker pitch, goals with nets, stands, a few corner trees exist; scene reads as a dark enclosed bowl with a washed-out mint pitch; no bright blue sky, no cherry-blossom border/trees near the pitch, no wooden fence perimeter, camera higher/further than reference | **PARTIAL — rework** |
| Blue/Red cats, ball, animations | Ref 1, Ref 4 | Pixel-art cats with scarf/white muzzle/outline, front/back rows, Idle/Run/Kick/Pass/Celebrate, 3 ball frames, 17 icons. Differences: narrower eyes, red palette less orange, fewer open-mouth expressions; not every frame evidenced in Studio | **PARTIAL — refine** |
| Effects | Ref 1, Ref 4, §15 | Floating labels, confetti (≤52 GUI frames), built-in sounds; no blue/red swirl motion trails, star bursts, dust puffs; audio not audibly verified | **PARTIAL** |
| In-match scoreboard / timer | Ref 5, §15 | Dark rounded pill: cat faces, score "0"/"1", ball icon, "1v1" and "1:50" inside one pill. Reference: blue-left/red-right split with "Blue"/"Red" labels and cat faces, centred score, separate centred timer pill | **PARTIAL — rebuild HUD** |
| PASS / KICK / joystick | Ref 5, §15 | Huge glossy red/blue circles with plain "KICK E"/"PASS SPACE" text; no paw/ball icon buttons; third Up button not built (deferred); joystick code exists but not observed working | **PARTIAL — rebuild** |
| Goal celebration & kickoff reset (§15) | Page 16 preview | Logic and server sync work. Visuals: "GOAL!" is team-tinted text in a dark pill (reference: huge yellow/orange GOAL! with blue burst), no top-right "Goal! Team Scored!" toast, countdown chip/caption overlap the local cat at 1v1 camera distance, the shield reads as a flat cyan quad + ring rather than a glowing circular dome | **PARTIAL — visual rebuild** |
| Result screen | Ref 4/5 UI style, spec §4 step 6 | Navy panel, winner title, scores, reason, "Returning to lobby in N…" auto-return, "BACK TO LOBBY" button. **No Replay / Play Again button** as the brief requires. Not re-captured in newest build | **PARTIAL** |
| Mobile layouts / portrait / tablet | Ref 5, §4–5 | Touch mode, joystick, PASS/KICK, safe-area logic and portrait branches exist in code; only one phone-landscape lobby screenshot (no joystick visible, no interaction). Phone landscape match, phone portrait, tablet: never run | **PARTIAL / UNVERIFIED** |

## 5. Missing or weak items vs the brief

- **Replay / Play Again** on the end screen is missing (only Back to Lobby + 6 s auto-return).
- **Loading feedback**: client waits for remotes/state with only a boot error label; no loading indicator if the server is slow.
- **Visual fidelity** of menu, lobby, hall, stadium, HUD, goal overlay, result — the main remaining work (see §4).
- **Mobile runtime proof**: joystick, PASS/KICK, camera drag, safe areas, portrait.
- **Multi-client proof**: no Local Server run of M1–M7 and no real multi-human match.
- **Performance profiling** not run; audio audibility not verified.
- **Published build** not verified after the sprite fallback fix (owner republish needed).
- **Deferred by earlier decisions** (documented in `DECISIONS.md`, allowed by the brief if hidden/honest): Shop button hidden, third Up touch button not built, session-only stats/settings (no DataStores), one match room at a time ("Stadium busy" for other queues).

## 6. Bugs / known issues

See `KNOWN_ISSUES.md`. Summary: K-01 live place not verified; K-02 multi-client not run; K-03 mobile match not run; K-04 hall subtitle/portrait layout; K-05 one room only (accepted); K-06 bot pacing unplaytested by humans; K-09 audio unverified; K-10 result→lobby not re-captured; K-11 performance not profiled; K-13…K-19 visual-fidelity gaps and missing Replay.

## 7. Blockers

- **Publishing / live verification (Phase 10):** owner-only Roblox account (`DECISIONS.md` O-18). Cannot be done from the repo alone.
- **Runtime verification (Phases 5–9):** needs Roblox Studio Local Server + Device emulation runs; not yet performed for the new visual work.

## 8. Exact next steps (in order)

1. **Phase 3 — previews & approval:** produce a Studio-rendered preview (or mockup where a screen does not exist yet) for the **main menu first**, write it to `docs/previews/`, explain which reference it follows, ask the owner, apply the 10-minute rule, record in `PROGRESS_LOG.md`.
2. Then preview → implement in this order: **lobby → hall/mode select → stadium/arena → sprites & logo → HUD & action buttons → goal celebration overlay + shield → result screen (with Replay)**. Each preview logged before implementation.
3. After visual work: Local Server multi-client checks (M1–M7), phone landscape/portrait device checks (D1–D5), profiling (P1), then owner publishes private test build (U1–U3).

## 9. History (condensed; full detail in git history / `PROJECT_PROGRESS.md`, `WORK_LOG.md`, `TESTING.md`)

- **2026-12-23:** Part I top-down delivery (59/59 checks, Play Solo evidence in `docs/media/`).
- **2026-12-24–26:** 3D redesign (Stages 1–9): 160×96 stadium, third-person camera, lobby/hall, EditableImage sprites + GUI pixel fallback (fixes published "B" square, verified with forced fallback 2026-12-25), hall header fix, touch input, 1v1–5v5 matchmaking.
- **2026-12-26 afternoon:** Goal Celebration & Kickoff Reset (§15) implemented, 115/115 Lune checks, Studio Play Solo goal sequence captured in `docs/media/stage3_9/stage10_*.png` (commit `6912356`, docs commit `bacaaf6`).
- **2026-12-26 evening (this session):** full PDF re-read, independent verification of tests/build, visual gap audit, new backup tag/files, all mandatory docs rewritten to the verified state above. No game code changed in this session.
