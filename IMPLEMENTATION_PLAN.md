# BALL HUNT — Implementation Plan

> Complete development plan for the UPDATED specification (`BALL_HUNT_Master_Development_Specification_UPDATED.pdf`, 16 pages, six visual references, §15 Goal Celebration & Kickoff Reset) and the master prompt's Phases 0–11.
> Status words: **DONE** / **PARTIAL** / **NOT RUN** / **BLOCKED**. Nothing counts as done without a recorded check (`QA_CHECKLIST.md`). Newest audit: 2027-01-02 Session 6 (`PROJECT_STATUS.md`).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and this file before changing anything.

## 0. Current audit summary (feeds every phase below)

- **Verified now (2027-01-02 Session 6 final build):** compile 29/29 clean; enum allow-list 29/29 clean; Lune **144 passed / 0 failed**; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **517,666 bytes**, SHA-256 `137F7E4E0F4816441ACF12CBA638F3B8BE86D2B9033FB5E3573492155D82992A`; Session 6 Local Server 2-client run (M1–M5 PASS, M6 PARTIAL, M7 auto-return PASS; 2v2 runtime PASS; "Stadium busy" queue; no game script errors); device emulation iPhone 17 Pro landscape flow + joystick + camera drag + KICK tap + hall toast fix verified (D2 PARTIAL); 4:3 lobby (D4 PARTIAL); PC W/D movement + right-drag orbit yaw/pitch verified; 29 session6 evidence PNG in `docs/media/`.
- **Previously verified:** Studio Play Solo single-client flow on Session 5 build (menu → Settings toggles + Profile → lobby with ambient cats → hall + queued state → 1v1 → match HUD → goal overlay with cyan ring/dome and visible timer → result → **Back to Lobby click verified**; Replay click verified Session 4; 3249 world instances; 9 previews in `docs/previews/` last recaptured Session 5).
- **Works:** server-authoritative rules, all 5 modes, matchmaking + bot backfill, goal celebration + kickoff reset logic (23.7-stud circle, new reset formation, set-piece camera), full flow wiring incl. auto-return, loading screen, Replay button + remote + handler (click verified S4), Back to Lobby (click verified S5), Settings toggles + Profile panel, sprite pipeline with pixel fallback, rebuilt menu/lobby/hall/HUD/goal overlay/result visuals (Session 5 fidelity pass + Session 6 hall toast layering fix), PC + touch input code.
- **Main remaining gap:** PC Space pass / E kick / in-match right-drag (K-16), phone PASS tap + portrait D3 + 4:3 hall/match D4, multi-client Replay click + 3v3–5v5 runtime, profiling P1/P4, S12 fallback recheck, audio F8, owner publish U1–U3; plus optional visual refinement (stadium perimeter, hall backdrop depth, backdrop foreground, trails — K-05) and human playtest of 23.7-stud reset circle (K-21).
- **Weighted state:** ≈91% implemented · ≈76% verified. Previews in `docs/previews/` (Session 5 captures); approval pending.

---

## Phase 0 — Existing project audit and backup — **DONE** (2026-12-26 evening)

| # | Task | Status | Evidence |
|---|---|---|---|
| 0.1 | Read the whole UPDATED PDF: 16 pages of text + all embedded images (logo p.1/14, Ref 1–5 pp.9–13, §15 preview p.16) | DONE | extracted text + 8 PNGs inspected; Session 4 re-compared previews vs refs |
| 0.2 | Inspect repository, scripts, tests, docs, builds, Studio evidence | DONE | 27 `.luau` source files, 10 specs, `docs/previews/`, `docs/media/` |
| 0.3 | Re-run automated checks and build independently | DONE | Lune 144/144 (29 compile + 29 enum + 86 logic); Rojo 517,666 bytes `137F7E4E…992A` (Session 6) |
| 0.4 | Identify done / partial / missing / broken vs the brief | DONE | `PROJECT_STATUS.md` §3–§5 |
| 0.5 | Backup before changes | DONE | tag `backup-pre-reference-upgrade-20261226`; `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx`; `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx`; older `pre_goal_reset` backup kept |

## Phase 1 — Complete development plan and documentation — **DONE** (docs refreshed after every session)

| # | Task | Status | Files |
|---|---|---|---|
| 1.1 | Refresh the seven mandatory docs | DONE (Session 5) | `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `PROJECT_STATUS.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md` |
| 1.2 | Update supporting docs | DONE (Session 5) | `KNOWN_ISSUES.md`, `README.md`, `docs/previews/README.md` |
| 1.3 | Record every task/result continuously | ONGOING | `PROGRESS_LOG.md` |

## Phase 2 — Foundation and technical blockers — **PARTIAL** (core works; publish check remains)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 2.1 | Reproducible build + tests (Rojo/Lune) | P0 | DONE | `scripts/test.ps1` green; `scripts/build.ps1` produces a loadable place |
| 2.2 | Published-place sprite fallback (no "B" square) | P0 | DONE in code + forced-fallback Studio check (2026-12-25) | live place check after owner republish (Phase 10) |
| 2.3 | Replay / Play Again on the end screen | P1 | **DONE — click verified 2026-12-27 Session 4** | UI button + `Replay` remote + server handler; repeated Replay clicks produced successive `match started mode=1v1 players=1` log lines |
| 2.3b | Back to Lobby on the end screen | P1 | **DONE — click verified 2027-01-01 Session 5** | Result frame "auto in 6s" → click BACK TO LOBBY → lobby in 1.4 s; `docs/media/session5_back_to_lobby_before/after.png` |
| 2.4 | Client loading feedback while remotes/state load | P2 | **DONE (code + seen)** | Navy `BallHuntLoading` screen with animated "Loading…" until first State; disabled on every State; boot error still works |
| 2.5 | Build drift guard (docs quote built size; on-disk build may be Studio-saved) | P2 | DONE (documented + backed up) | always rebuild to `build/BALL_HUNT.rbxlx` with `scripts/build.ps1`; Studio-saved copies go to `backups/` before rebuild |
| 2.6 | Keep one-match-room limitation (accepted D-07) and hidden Shop (D-10) documented | P2 | DONE | not shown as fake functionality; "Stadium busy" state explained in `KNOWN_ISSUES.md` |
| 2.7 | Guard against invalid Roblox enum members at test time | P2 | DONE Session 5 | `tests/run.luau` `Enum.<Type>.<Item>` allow-list check, 29/29 clean |

## Phase 3 — Visual previews and design approval — **PARTIAL — all 9 previews refreshed 2027-01-01 Session 5, approval pending**

Approval protocol (PDF §9, 10-minute rule): for each screen — (1) produce preview PNG in `docs/previews/`, (2) state which reference(s) it follows and what changes, (3) ask the owner, (4) wait up to 10 minutes while continuing independent work, (5) if no reply, implement only the closest faithful interpretation of the references (never a new design), (6) log date/time, preview path, references, response/timeout, decision and status in `PROGRESS_LOG.md`.

| # | Preview | Reference(s) | Depends on | Status |
|---|---|---|---|---|
| P1 | Main menu (+ Settings, Profile panels) | Ref 5 top-left, Ref 6 logo | Phase 0 | DONE preview (`p1_main_menu.png` cats fully visible, `p1b_settings.png`, `p1c_profile.png` — all refreshed Session 5); built + seen in Studio; toggles clicked; approval pending |
| P2 | Waiting lobby | Ref 5 top-right | P1 style tokens | DONE preview (`p2_lobby.png`); built + seen; approval pending |
| P3 | Mode selection / hall | Ref 5 bottom-left | P2 | DONE preview (`p3_hall.png`, `p3_hall_queued.png` both refreshed Session 5); royal-blue cyan-edged cards, brighter hall frames; backdrop depth refinement optional |
| P4 | Arena / stadium + in-match HUD (scoreboard, timer, buttons) | Ref 3, Ref 5 bottom-right, Ref 1 HUD | P3 | DONE preview (`p4_match_hud.png` refreshed Session 5, timer clear); built + seen; stadium perimeter still lighter than Ref 3 |
| P5 | Mobile controls (landscape + portrait) | Ref 5, §15 preview | P4 | NOT RUN — code exists, no device capture |
| P6 | Goal Celebration & Kickoff Reset overlay + shield | §15 preview (p.16), Ref 4 | P4 | DONE preview (`p6_goal_overlay.png` refreshed Session 5: cyan ring + flattened cyan dome, timer clear, reset-shot camera); approval pending |
| P7 | End-of-match / result screen | Ref 4/5 style, spec §4 step 6 | P4 | DONE preview (`p7_result.png` refreshed Session 5); Replay click verified S4, Back to Lobby click verified S5 |
| P8 | Cat sprite / animation / effects refinements | Ref 1, Ref 4 | P1 | PARTIAL preview — cat faces/paw/ball icons/star burst in tree; larger billboards; trails and expression rows pending |

Acceptance for the phase: each preview exists as a PNG; mapping to references written; owner response or 10-minute timeout recorded in `PROGRESS_LOG.md`; no irreversible visual decision made inside the wait window.

## Phase 4 — Characters, environment and assets — **MOSTLY DONE (in tree, seen in Studio) — refinements partial**

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 4.1 | Logo & main-menu scene: blue "BALL" + yellow→orange "HUNT" pixel lettering with paws, bright sky/stadium backdrop, big cats fully visible, green Play + blue Settings/Profile (Shop hidden) | P0 | DONE preview `p1_main_menu.png` | Seen in Studio 2027-01-01 Session 5 (paws included); backdrop foreground still sparser than Ref 6 |
| 4.2 | Lobby plaza rebuild: pastel plaza (richer palette), cherry-blossom trees, paw banners, glowing PLAY portal, BALL HUNT billboard, waiting-players pill, local cat + ambient plaza cats | P0 | DONE preview `p2_lobby.png` | Seen in Studio Session 5 (spawn z=6, 5 ambient cats); portal trigger unchanged |
| 4.3 | Hall rebuild: navy hall header, 5 royal-blue cyan-edged cards, red Back; no overlapping 3D signage; brighter hall frames/windows | P0 | PARTIAL — overlay DONE (`p3_hall.png`), 3D hall backdrop still simpler than Ref 5 | No overlap confirmed; hall backdrop depth still optional refinement |
| 4.4 | Stadium rework: saturated green checker pitch, smooth 48-seg centre circle, sky/clouds, goals/nets, six-tier stands/crowd, trees, blue paw banners on white poles, tall floodlights, closer camera (15.5/11/30) | P0 | PARTIAL — improved | Seen Session 5; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| 4.5 | Cat/ball sprites/icons: big eyes, open mouth, orange-red palette, full animation rows, paw/ball icons, larger billboards (0.095 / 0.10 studs per px) | P1 | PARTIAL | New icons in `SpriteData.luau` (2500 lines); face/paw/ball seen in Studio; full row audit + trails pending |
| 4.6 | Effects: star bursts, confetti, floating labels, countdown ticks, sounds; carrier swirl trails | P1 | PARTIAL | `Effects:starBurst()` added; confetti/ticks seen; swirl trails not implemented/seen |

## Phase 5 — Gameplay mechanics and multiplayer — **PARTIAL** (logic done; 2-client Local Server core flow PASS Session 6; 3+ clients / latency / 3v3–5v5 runtime NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 5.1 | Core rules: movement, possession, pass/catch/intercept, steal, kick, scoring, timer, OOB clamp, phases, rematch | P0 | DONE (unit) | 144/144 Lune checks (29 compile + 29 enum + 86 logic) |
| 5.2 | Goal Celebration & Kickoff Reset logic (§15) | P0 | DONE (unit + Play Solo) | `spec_goal_reset.luau` 5 cases PASS; Play Solo evidence `docs/media/stage3_9/stage10_*.png`; 2-client synced reset PASS Session 6 (`session6_m3_goal_*.png`) |
| 5.3 | All five modes 1v1–5v5 (queue + reset spacing + bots) | P0 | DONE (unit) | `spec_matchmaking`, `spec_goal_reset`, bot matches PASS |
| 5.4 | Replay flow & result→lobby | P1 | DONE single-client — Replay click VERIFIED Session 4; Back to Lobby click VERIFIED Session 5; multi-client auto-return VERIFIED Session 6; multi-client Replay click NOT RUN | result overlay Replay starts fresh matches cleanly; Back to Lobby returns to lobby; M7 auto-return PASS `session6_m7_auto_return.png` |
| 5.5 | Multi-client Local Server M1–M7 (see `QA_CHECKLIST.md`) | P0 | **PARTIAL — Session 6: M1 PASS, M2 PASS, M3 PASS, M4 PASS (1v1), M5 PASS, M6 PARTIAL, M7 PASS auto-return (Replay click NOT RUN)** | two clients see each other, balanced teams, same GOAL!/countdown/shield/score once, disconnect during reset; late join impossible by design ("Stadium busy") |
| 5.6 | Edge-case audit: duplicate scoring, early interaction, teleport/patch exploit, ball loss/duplication, server restart safety | P0 | PARTIAL (unit-tested basics + Session 6 5-goal 2-client run without duplicate scores; no dedicated stress test) | explicit tests + code review notes; add tests for any uncovered exploit |
| 5.7 | Latency check: server timing vs client countdown with simulated lag | P1 | NOT RUN | countdown uses snapshot remaining only; no local timers; test recorded |
| 5.8 | Team assignment & balancing in live multi-client; spectator overflow | P1 | PARTIAL (logic tested + Session 6 2-client Blue/Red assignment observed) | observed in Local Server run (2 players, 1v1) |
| 5.9 | Kickoff reset tuning after Session 5 change (23.7-stud protect radius, new FormationReset spots) | P1 | PARTIAL (unit tests pass; not human-playtested) | playtest pacing/spacing (K-21) |

## Phase 6 — Menus, HUD and responsive controls — **PARTIAL — desktop rebuild DONE (Session 5) + hall toast layering fixed (Session 6); phone landscape flow verified with gaps, portrait/tablet NOT RUN**

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 6.1 | Main menu rebuild per P1 (green Play, blue Settings/Profile, big cats fully visible, tagline, pixel logo, no watermark); Settings/Profile panels | P0 | DONE desktop (`p1_main_menu.png`, `p1b_settings.png`, `p1c_profile.png` refreshed Session 5); toggles clicked and labels change | Studio screenshot vs Ref 5; all three buttons work; panels open/close; Sound + Camera toggles verified |
| 6.2 | Hall overlay: navy trophy header "Select Match Mode", 5 royal-blue cyan-edged cards (1v1–5v5 with cat icons), queue count / JOIN/LEAVE state, red Back | P0 | DONE desktop (`p3_hall.png`; `p3_hall_queued.png` both Session 5); **hall notice toast layered above cards below header (Session 6 D-20, verified on emulated phone `session6_phone_hall_toast.png`)**; portrait = vertical list unverified (D3) | Studio screenshot; no overlap/clipping |
| 6.3 | HUD scoreboard/timer: blue-left / red-right split with "Blue"/"Red" + cat faces + navy score pill, centred separate timer capsule (`mm:ss`, mode hidden, 128×28) | P0 | DONE desktop (`p4_match_hud.png`, Session 5; timer visible during GOAL!); phone landscape HUD fit verified Session 6 (`session6_phone_hud.png`); portrait unverified | readable on phone landscape/portrait unverified (portrait) |
| 6.4 | Action buttons: darker teal PASS with paw icon left, larger KICK with rugby-ball icon right, inner rim; touch captions hidden; joystick styling | P0 | DONE desktop; touch runtime PARTIAL Session 6 — joystick drag (lobby + match), right-half camera drag, KICK tap verified on emulated phone landscape (`session6_phone_kick_*.png`); PASS tap NOT TESTED | buttons work with mouse/touch; no overlap with Roblox top bar/notches |
| 6.5 | Goal overlay visuals per P6 (see Phase 7) | P0 | DONE desktop (`p6_goal_overlay.png` Session 5) | gold/orange GOAL! + blue streaks + navy paw chips + cyan ring/dome, timer clear |
| 6.6 | Result screen per P7: winner, final score, team faces, padded Replay + Back to Lobby, auto countdown (6 s) | P1 | DONE desktop (`p7_result.png` Session 5); Replay click verified S4; Back click verified S5; phone landscape result fit verified Session 6 (`session6_phone_result.png`) | both buttons work; clean on phone; screenshot evidence |
| 6.7 | Responsive validation: 1280×720, 21:9, 4:3, phone landscape, phone portrait, tablet | P0 | PARTIAL — Session 6: phone landscape (iPhone 17 Pro emulation) menu/lobby/hall/HUD/result fit; 4:3 (640×480) lobby clean (`session6_tablet_lobby.png`); 21:9, phone portrait (D3), 4:3 hall/match NOT RUN | Studio Device screenshots; no overlap/clipping; safe areas respected |
| 6.8 | PC control documentation in-game (hint bar) and README | P2 | DONE (hint bar exists) | matches actual bindings (WASD/arrows, Space Pass, E Kick, right-drag camera) |
| 6.9 | Transient Notice toast above hall overlay below header (Session 6) | P1 | DONE — `BallHuntHudToast` DisplayOrder 30 (D-20); verified emulated phone landscape `session6_phone_hall_toast.png`; desktop re-capture not repeated | notice readable, not overlapping header/cards |

## Phase 7 — Goal celebration and kickoff reset visuals & verification — **PARTIAL** (logic DONE; visuals close; 2-client sync VERIFIED Session 6; leave-mid-reset VERIFIED, late-join frame NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 7.1 | Server flow + tests (see 5.2) | P0 | DONE | 5 spec cases + Play Solo sequence PASS |
| 7.2 | Visual rebuild to §15 preview: yellow/orange "GOAL!" wordmark + blue streak fan, flanking navy paw chips, top-right "Goal! <Team> Scored!" toast, cyan circular ring/dome shield, cyan clock capsule + "No one can reach the ball!" clear of the cat, timer not covered, reset-shot camera, split scoreboard updating | P0 | DONE desktop (`p6_goal_overlay.png` Session 5) + seen synced on both clients Session 6 (`session6_m3_goal_blue.png`, `session6_m3_goal_red.png`) — cyan ring + flattened cyan dome visible; approval pending | Studio frames compared to page 16 preview |
| 7.3 | Server-authority assertions for §15 (award once, lock, ball centre, no pass/kick/steal/score during reset, teleport push-out, formation spacing 1v1–5v5, auto-resume, conceding team restarts, match-ending goal skips reset, roster changes) | P0 | DONE (tests) | `spec_goal_reset.luau` + `spec_rules/kick/bots/config` PASS |
| 7.4 | Multi-client sync of GOAL!, countdown, shield, reset, resume | P0 | **DONE Session 6 (2 clients)** | M3: both clients showed GOAL!, "Goal! Red Scored!", 3s/2s chip, caption, cyan ring/dome, 0–1, reset resumed (`session6_m3_goal_blue.png`, `session6_m3_goal_red.png`); evidence in `QA_CHECKLIST.md` §5 |
| 7.5 | Leave/rejoin/respawn during reset (bot takeover keeps restart; late join stays outside circle) | P0 | PARTIAL — leave during reset VERIFIED Session 6 (M5: bot swap, reset finished, `session6_m5_disconnect_bot.png`); late join not applicable (single match room, "Stadium busy" M6 PARTIAL) | Local Server test M5/M6 evidence recorded |
| 7.6 | Lightweight check for shield/countdown/banner/particles | P1 | PARTIAL | non-colliding shield parts + plain GUI; verify in profile (Phase 8); shield now has ring/inner/paws/pad/wall/skin parts |

## Phase 8 — Optimization and bug fixing — **PARTIAL** (code review only; profiling NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 8.1 | Studio profile of a full match (MicroProfiler/frame time, Memory, Network), PC + emulated phone | P0 | **NOT RUN** | numbers recorded in `QA_CHECKLIST.md` §7 / `PROGRESS_LOG.md` |
| 8.2 | Optimize hot spots found: world instance count (3249 now), sprite pixel-frame counts, shield/transparency layers, effects pooling, snapshot size/rate (20 Hz) | P1 | TODO | before/after metrics; no visual regressions |
| 8.3 | Fix all bugs from QA phases; Output free of game script errors | P0 | TODO | clean Studio Output logs attached to QA results; `KNOWN_ISSUES.md` updated |
| 8.4 | Never promise "zero lag" — report measured results only | — | POLICY | — |

## Phase 9 — Multiplayer, PC and mobile testing — **PARTIAL** (PC Play Solo covered; Session 6 2-client Local Server M1–M5/M7 PASS and emulated iPhone landscape partial; remaining items NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 9.1 | Multi-client Local Server: 2–4 clients, modes 1v1–5v5, all M1–M7 | P0 | PARTIAL — Session 6: 2 clients M1–M5 PASS, M6 PARTIAL, M7 auto-return PASS, 2v2 bots runtime PASS; multi-client Replay click, 3v3–5v5 runtime and 3+ clients NOT RUN | evidence screenshots + Output logs (`docs/media/session6_*.png`, server log) |
| 9.2 | Studio Device (phone landscape + portrait, tablet): flow, match joystick drag, PASS/KICK taps, camera drag, goal overlay, no overlap/notch issues | P0 | PARTIAL — Session 6: iPhone 17 Pro landscape flow fit, joystick drag (lobby + match), right-half camera drag, KICK tap verified; PASS tap NOT TESTED; 4:3 lobby clean; portrait (D3) and 4:3 hall/match (D4) NOT RUN | D1–D4 PASS with screenshots |
| 9.3 | Real phone/client test if available | P1 | NOT RUN | D5 recorded honestly |
| 9.4 | Player leaving, rejoining, respawn, disconnects, queue while busy, spectator overflow | P0 | PARTIAL — Session 6: disconnect during KickoffReset → bot swap PASS; queue-while-busy "Stadium busy" PASS; rejoin/respawn/spectator overflow NOT RUN | runtime PASS in Local Server |
| 9.5 | Audio check on device (sounds created without errors; audible?) | P2 | NOT VERIFIED | recorded in P/K rows |

## Phase 10 — Private publishing and live verification — **BLOCKED (owner-only, O-18)**

| # | Task | Status | Acceptance criteria |
|---|---|---|---|
| 10.1 | Owner publishes private/test build from Studio (File → Publish to Roblox) | BLOCKED | place updated with current source |
| 10.2 | Join published place through Roblox client (PC + phone): pixel cats visible (no "B" square fallback), flow, match, goal reset live | BLOCKED | U2–U3 PASS with live evidence |
| 10.3 | Keep rollback (`backups/…`, tag) and decide on public release only after critical QA passes | BLOCKED | written release decision in `PROGRESS_LOG.md` |

## Phase 11 — Final documentation and AI handover — **DONE for current state; repeat at session end**

`AI_HANDOVER.md`, `PROJECT_STATUS.md`, `PROGRESS_LOG.md`, `QA_CHECKLIST.md`, `KNOWN_ISSUES.md` reflect the latest verified state after every task.

---

## Exact next task (start here)

1. **PC quick verification** on the 517,666-byte build (`137F7E4E…992A`): individually confirm Space pass (2v2 solo, carrier → bot teammate), E kick (1v1 with free lane), in-match right-drag (K-16). Log in `PROGRESS_LOG.md` + `QA_CHECKLIST.md`.
2. **Device emulation remaining**: phone landscape PASS tap, phone portrait D3 (hall list + match HUD), 4:3 hall/match D4. Optional: multi-client Replay click, 3v3–5v5 runtime smoke, forced-fallback S12 via Command Bar.
3. **Owner response on `docs/previews/`** (approve/revisions) → apply revisions + log; optional visual refinements (stadium perimeter fence/blossoms, hall backdrop depth, backdrop foreground, carrier swirl trails); human playtest of 23.7-stud reset circle (K-21).
4. Then Phase 8 profiling P1/P4, Phase 10 owner publish U1–U3 → real phone D5.

## Risks and dependencies

| Risk | Impact | Mitigation |
|---|---|---|
| Visual approval loop takes time | delays visual phases | use the 10-minute rule; continue independent work (tests, docs, previews for other screens); never invent a new style during the wait |
| Studio UI automation is flaky | slow evidence capture | keep temp PowerShell helpers (`%TEMP%\opencode\*.ps1`) outside repo; verify each capture manually; keep a manual checklist too |
| EditableImage blocked in published places | fallback path is used | already fixed + tested with forced fallback; pixel renderer must stay in sync with sprite changes |
| Owner-only publish | cannot complete live verification | document exact publish steps in `AI_HANDOVER.md`; never claim live success without evidence |
| Performance unknown until profiling | may need rework | profile before and after visual upgrades; world is now 3249 instances — keep part counts and transparency layers low |
| One match room at a time | other queues wait | accepted (D-07); clear "Stadium busy" UI text |
| Visual changes break logic tests | regression | after each change run `scripts/test.ps1` (144 checks) and rebuild with `scripts/build.ps1` |
