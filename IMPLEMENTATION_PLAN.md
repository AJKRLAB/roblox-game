# BALL HUNT — Implementation Plan

> Complete development plan for the UPDATED specification (`BALL_HUNT_Master_Development_Specification_UPDATED.pdf`, 16 pages, six visual references, §15 Goal Celebration & Kickoff Reset) and the master prompt's Phases 0–11.
> Status words: **DONE** / **PARTIAL** / **NOT RUN** / **BLOCKED**. Nothing counts as done without a recorded check (`QA_CHECKLIST.md`). Newest audit: 2026-12-27 Session 3 (`PROJECT_STATUS.md`).
> Another AI agent: read `AI_HANDOVER.md`, `PROJECT_STATUS.md` and this file before changing anything.

## 0. Current audit summary (feeds every phase below)

- **Verified now (2026-12-27):** 27 source modules; syntax 27/27 clean; Lune **115 passed / 0 failed**; `scripts/build.ps1` → `build/BALL_HUNT.rbxlx` **502,890 bytes**, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E`; Studio Play Solo single-client flow verified on that build (menu → lobby → hall → 1v1 queue → match → goal overlay → result → auto-return lobby; 2729 world instances).
- **Works:** server-authoritative rules, all 5 modes, matchmaking + bot backfill, goal celebration + kickoff reset logic, full flow wiring incl. auto-return, loading screen, Replay handler + button, sprite pipeline with pixel fallback, rebuilt menu/lobby/hall/HUD/goal overlay/result visuals, PC + touch input code.
- **Main remaining gap:** runtime verification — Replay/Back clicks, Settings/Profile panels, multi-client M1–M7, mobile D2–D4, profiling P1, owner publish U1–U3; plus optional visual refinement (stadium perimeter, hall backdrop, logo tone, trails).
- **Weighted state:** ≈86% implemented · ≈64% verified. Previews in `docs/previews/`; approval pending.

---

## Phase 0 — Existing project audit and backup — **DONE** (2026-12-26 evening)

| # | Task | Status | Evidence |
|---|---|---|---|
| 0.1 | Read the whole UPDATED PDF: 16 pages of text + all embedded images (logo p.1/14, Ref 1–5 pp.9–13, §15 preview p.16) | DONE | extracted text + 8 PNGs inspected this session |
| 0.2 | Inspect repository, scripts, tests, docs, builds, Studio evidence | DONE | 27 `.luau` source files, 10 specs, `docs/media/stage3_9/`, `stage2_art/` |
| 0.3 | Re-run automated checks and build independently | DONE | Lune 115/115; Rojo 463,265 bytes `280D13DE…0148D94` |
| 0.4 | Identify done / partial / missing / broken vs the brief | DONE | `PROJECT_STATUS.md` §3–§5 |
| 0.5 | Backup before changes | DONE | tag `backup-pre-reference-upgrade-20261226`; `backups/BALL_HUNT_studio_saved_20261226_pre_reference_upgrade.rbxlx`; `backups/BALL_HUNT_source_build_463265_20261226_pre_reference_upgrade.rbxlx`; older `pre_goal_reset` backup kept |

## Phase 1 — Complete development plan and documentation — **DONE** (this session; docs kept current after every task)

| # | Task | Status | Files |
|---|---|---|---|
| 1.1 | Refresh the seven mandatory docs | DONE | `MASTER_PLAN.md`, `IMPLEMENTATION_PLAN.md`, `PROGRESS_LOG.md`, `PROJECT_STATUS.md`, `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `AI_HANDOVER.md` |
| 1.2 | Update supporting docs | DONE | `KNOWN_ISSUES.md`, `README.md` (stale Part-I text replaced); older docs remain as appendices |
| 1.3 | Record every task/result continuously | ONGOING | `PROGRESS_LOG.md` |

## Phase 2 — Foundation and technical blockers — **PARTIAL** (core works; small gaps)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 2.1 | Reproducible build + tests (Rojo/Lune) | P0 | DONE | `scripts/test.ps1` green; `scripts/build.ps1` produces a loadable place |
| 2.2 | Published-place sprite fallback (no "B" square) | P0 | DONE in code + forced-fallback Studio check (2026-12-25) | live place check after owner republish (Phase 10) |
| 2.3 | Replay / Play Again on the end screen | P1 | **IMPLEMENTED — runtime click UNVERIFIED** | UI button + `Replay` remote + server handler (valid only when `inMatch` and `m.overAt`; bot replaces, returns to hall, re-enters same mode queue aged so bots backfill). Studio click not yet captured (automation interrupted) |
| 2.4 | Client loading feedback while remotes/state load | P2 | **DONE (code + seen)** | Navy `BallHuntLoading` screen with animated "Loading…" until first State; disabled on every State; boot error still works |
| 2.5 | Build drift guard (docs quote built size; on-disk build may be Studio-saved) | P2 | DONE (documented + backed up) | always rebuild to `build/BALL_HUNT.rbxlx` with `scripts/build.ps1`; Studio-saved copies go to `backups/` before rebuild |
| 2.6 | Keep one-match-room limitation (accepted D-07) and hidden Shop (D-10) documented | P2 | DONE | not shown as fake functionality; "Stadium busy" state explained in `KNOWN_ISSUES.md` |

## Phase 3 — Visual previews and design approval — **PARTIAL — previews captured 2026-12-27, approval pending**

Approval protocol (PDF §9, 10-minute rule): for each screen — (1) produce preview PNG in `docs/previews/`, (2) state which reference(s) it follows and what changes, (3) ask the owner, (4) wait up to 10 minutes while continuing independent work, (5) if no reply, implement only the closest faithful interpretation of the references (never a new design), (6) log date/time, preview path, references, response/timeout, decision and status in `PROGRESS_LOG.md`.

| # | Preview | Reference(s) | Depends on | Status |
|---|---|---|---|---|
| P1 | Main menu | Ref 5 top-left, Ref 6 logo | Phase 0 | DONE preview (`p1_main_menu.png`); built + seen in Studio; approval pending |
| P2 | Waiting lobby | Ref 5 top-right | P1 style tokens | DONE preview (`p2_lobby.png`); built + seen; approval pending |
| P3 | Mode selection / hall | Ref 5 bottom-left | P2 | DONE preview (`p3_hall.png`, `p3_hall_queued.png`); built + seen; backdrop refinement optional |
| P4 | Arena / stadium + in-match HUD (scoreboard, timer, buttons) | Ref 3, Ref 5 bottom-right, Ref 1 HUD | P3 | DONE preview (`p4_match_hud.png`); built + seen; stadium perimeter still lighter than Ref 3 |
| P5 | Mobile controls (landscape + portrait) | Ref 5, §15 preview | P4 | NOT RUN — code exists, no device capture |
| P6 | Goal Celebration & Kickoff Reset overlay + shield | §15 preview (p.16), Ref 4 | P4 | DONE preview (`p6_goal_overlay.png`); built + seen; approval pending |
| P7 | End-of-match / result screen | Ref 4/5 style, spec §4 step 6 | P4 | DONE preview (`p7_result.png`); built + seen; Replay click unverified |
| P8 | Cat sprite / animation / effects refinements | Ref 1, Ref 4 | P1 | PARTIAL preview — cat faces/paw/ball icons/star burst in tree; trails and expression rows pending |

Acceptance for the phase: each preview exists as a PNG; mapping to references written; owner response or 10-minute timeout recorded in `PROGRESS_LOG.md`; no irreversible visual decision made inside the wait window.

## Phase 4 — Characters, environment and assets — **MOSTLY DONE (in tree, seen in Studio) — refinements partial**

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 4.1 | Logo & main-menu scene: blue "BALL" + cream/yellow "HUNT" pixel lettering with paws, bright sky/stadium backdrop, big cats, green Play pill + navy Settings/Profile (Shop hidden) | P0 | DONE preview `p1_main_menu.png` | Seen in Studio 2026-12-27; HUNT tone cream rather than orange/yellow (refinement optional) |
| 4.2 | Lobby plaza rebuild: pastel plaza, cherry-blossom trees, paw banners, glowing PLAY portal, BALL HUNT billboard, waiting-players pill, local cat | P0 | DONE preview `p2_lobby.png` | Seen in Studio 2026-12-27; portal trigger unchanged |
| 4.3 | Hall rebuild: clean navy hall overlay, 5 cards, red Back; no overlapping 3D signage | P0 | PARTIAL — overlay DONE (`p3_hall.png`), 3D hall backdrop minimal navy stripes | No overlap confirmed; window/neon architecture behind overlay still light |
| 4.4 | Stadium rework: bright green checker pitch, sky, goals/nets, stands/crowd, trees, closer camera (20/11/30) | P0 | PARTIAL — improved | Seen 2026-12-27; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| 4.5 | Cat/ball sprites/icons: big eyes, open mouth, orange-red palette, full animation rows, paw/ball icons | P1 | PARTIAL | New icons in `SpriteData.luau` (2500 lines); face/paw/ball seen in Studio; full row audit + trails pending |
| 4.6 | Effects: star bursts, confetti, floating labels, countdown ticks, sounds; carrier swirl trails | P1 | PARTIAL | `Effects:starBurst()` added; confetti/ticks seen; swirl trails not implemented/seen |

## Phase 5 — Gameplay mechanics and multiplayer — **PARTIAL** (logic done; runtime multiplayer NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 5.1 | Core rules: movement, possession, pass/catch/intercept, steal, kick, scoring, timer, OOB clamp, phases, rematch | P0 | DONE (unit) | 115/115 Lune checks |
| 5.2 | Goal Celebration & Kickoff Reset logic (§15) | P0 | DONE (unit + Play Solo) | `spec_goal_reset.luau` 5 cases PASS; Play Solo evidence `docs/media/stage3_9/stage10_*.png` |
| 5.3 | All five modes 1v1–5v5 (queue + reset spacing + bots) | P0 | DONE (unit) | `spec_matchmaking`, `spec_goal_reset`, bot matches PASS |
| 5.4 | Replay flow & result→lobby (link 2.3) | P1 | PARTIAL — handler implemented, runtime click NOT RUN | result overlay Replay restarts cleanly (no old state, no duplicate score); Back to Lobby returns both clients; test in Studio + Local Server |
| 5.5 | Multi-client Local Server M1–M7 (see `QA_CHECKLIST.md`) | P0 | **NOT RUN** | two clients see each other, balanced teams, same GOAL!/countdown/shield/score once, disconnect during reset, late join, result→lobby |
| 5.6 | Edge-case audit: duplicate scoring, early interaction, teleport/patch exploit, ball loss/duplication, server restart safety | P0 | PARTIAL (unit-tested basics) | explicit tests + code review notes; add tests for any uncovered exploit |
| 5.7 | Latency check: server timing vs client countdown with simulated lag | P1 | NOT RUN | countdown uses snapshot remaining only; no local timers; test recorded |
| 5.8 | Team assignment & balancing in live multi-client; spectator overflow | P1 | PARTIAL (logic tested) | observed in Local Server run |

## Phase 6 — Menus, HUD and responsive controls — **PARTIAL — desktop rebuild DONE, responsive validation NOT RUN**

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 6.1 | Main menu rebuild per P1 (green Play, navy Settings/Profile, big cats, tagline, pixel logo, no watermark) | P0 | DONE desktop (`p1_main_menu.png`); Settings/Profile panels not re-verified | Studio screenshot vs Ref 5; all three buttons work; panels styled to same navy system |
| 6.2 | Hall overlay: navy trophy header "Select Match Mode", 5 bordered cards (1v1–5v5 with cat icons), queue count / JOIN/LEAVE state, red Back | P0 | DONE desktop (`p3_hall.png`, `p3_hall_queued.png`) | Studio screenshot; portrait = vertical list unverified |
| 6.3 | HUD scoreboard/timer: blue-left / red-right split with "Blue"/"Red" + cat faces + centred score, separate timer capsule | P0 | DONE desktop (`p4_match_hud.png`) | readable on phone landscape/portrait unverified |
| 6.4 | Action buttons: PASS with paw icon left, larger KICK with rugby-ball icon right, teal circular style; touch captions hidden; joystick styling | P0 | DONE desktop; touch/joystick runtime unverified | buttons work with mouse/touch; no overlap with Roblox top bar/notches |
| 6.5 | Goal overlay visuals per P6 (see Phase 7) | P0 | DONE desktop (`p6_goal_overlay.png`) | matches §15 preview within BALL HUNT style |
| 6.6 | Result screen per P7: winner, final score, team faces, padded Replay + Back to Lobby, auto countdown | P1 | DONE desktop (`p7_result.png`); Replay/Back clicks unverified | both buttons work; clean on phone; screenshot evidence |
| 6.7 | Responsive validation: 1280×720, 21:9, 4:3, phone landscape, phone portrait, tablet | P0 | NOT RUN | Studio Device screenshots; no overlap/clipping; safe areas respected |
| 6.8 | PC control documentation in-game (hint bar) and README | P2 | DONE (hint bar exists) | matches actual bindings (WASD/arrows, Space Pass, E Kick, right-drag camera) |

## Phase 7 — Goal celebration and kickoff reset visuals & verification — **PARTIAL** (logic DONE; visuals TODO; multi-client NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 7.1 | Server flow + tests (see 5.2) | P0 | DONE | 5 spec cases + Play Solo sequence PASS |
| 7.2 | Visual rebuild to §15 preview: gold/orange "GOAL!" wordmark (blocky burst removed), top-right "Goal! <Team> Scored!" toast (PlayerList suppressed), cyan circular ring/dome shield, "3s" capsule + "No one can reach the ball!" clear of the cat, split scoreboard updating | P0 | DONE desktop (`p6_goal_overlay.png`) — toast/chip/caption clear in 1366×768 frames; approval pending | Studio frames q017–q027 / q041–q051 / q066+; compared to page 16 preview |
| 7.3 | Server-authority assertions for §15 (award once, lock, ball centre, no pass/kick/steal/score during reset, teleport push-out, formation spacing 1v1–5v5, auto-resume, conceding team restarts, match-ending goal skips reset, roster changes) | P0 | DONE (tests) | `spec_goal_reset.luau` + `spec_rules/kick/bots/config` PASS |
| 7.4 | Multi-client sync of GOAL!, countdown, shield, reset, resume | P0 | NOT RUN | both clients show same second/transition; score increments once; recorded in `QA_CHECKLIST.md` M3–M6 |
| 7.5 | Leave/rejoin/respawn during reset (bot takeover keeps restart; late join stays outside circle) | P0 | PARTIAL (unit-tested; runtime NOT RUN) | Local Server test M5/M6 PASS |
| 7.6 | Lightweight check for shield/countdown/banner/particles | P1 | PARTIAL | 3 non-colliding shield parts + plain GUI; verify in profile (Phase 8) |

## Phase 8 — Optimization and bug fixing — **PARTIAL** (code review only; profiling NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 8.1 | Studio profile of a full match (MicroProfiler/frame time, Memory, Network), PC + emulated phone | P0 | **NOT RUN** | numbers recorded in `QA_CHECKLIST.md` §5 / `PROGRESS_LOG.md` |
| 8.2 | Optimize hot spots found: world instance count (~2100 already), sprite pixel-frame counts, shield/transparency layers, effects pooling, snapshot size/rate (20 Hz) | P1 | TODO | before/after metrics; no visual regressions |
| 8.3 | Fix all bugs from QA phases; Output free of game script errors | P0 | TODO | clean Studio Output logs attached to QA results; `KNOWN_ISSUES.md` updated |
| 8.4 | Never promise "zero lag" — report measured results only | — | POLICY | — |

## Phase 9 — Multiplayer, PC and mobile testing — **PARTIAL** (PC Play Solo covered once; others NOT RUN)

| # | Task | Priority | Status | Acceptance criteria |
|---|---|---|---|---|
| 9.1 | Multi-client Local Server: 2–4 clients, modes 1v1–5v5, all M1–M7 | P0 | NOT RUN | evidence screenshots + Output logs |
| 9.2 | Studio Device (phone landscape + portrait, tablet): flow, match joystick drag, PASS/KICK taps, camera drag, goal overlay, no overlap/notch issues | P0 | NOT RUN | D1–D4 PASS with screenshots |
| 9.3 | Real phone/client test if available | P1 | NOT RUN | D5 recorded honestly |
| 9.4 | Player leaving, rejoining, respawn, disconnects, queue while busy, spectator overflow | P0 | PARTIAL | runtime PASS in Local Server |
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

1. **Studio Play Solo quick verification** on the 502,890-byte build: capture REPLAY click (rematch starts cleanly), BACK TO LOBBY click, Settings/Profile panels, Space/E + right-drag orbit. Log in `PROGRESS_LOG.md` + `QA_CHECKLIST.md`.
2. **Owner response on `docs/previews/`** (approve/revisions) → apply revisions + log; optional visual refinements (hall backdrop windows/neon, stadium perimeter fence/blossoms, HUNT orange/yellow, carrier swirl trails).
3. Then Phase 5.5 multi-client Local Server M1–M7, Phase 9.2 Device D2–D4, Phase 8 profiling P1, Phase 10 owner publish U1–U3.

## Risks and dependencies

| Risk | Impact | Mitigation |
|---|---|---|
| Visual approval loop takes time | delays visual phases | use the 10-minute rule; continue independent work (tests, docs, previews for other screens); never invent a new style during the wait |
| Studio UI automation is flaky | slow evidence capture | keep temp PowerShell helpers (`%TEMP%\opencode\*.ps1`) outside repo; verify each capture manually; keep a manual checklist too |
| EditableImage blocked in published places | fallback path is used | already fixed + tested with forced fallback; pixel renderer must stay in sync with sprite changes |
| Owner-only publish | cannot complete live verification | document exact publish steps in `AI_HANDOVER.md`; never claim live success without evidence |
| Performance unknown until profiling | may need rework | profile before and after visual upgrades; keep part counts and transparency layers low |
| One match room at a time | other queues wait | accepted (D-07); clear "Stadium busy" UI text |
| Visual changes break logic tests | regression | after each change run `scripts/test.ps1` (115 checks) and rebuild with `scripts/build.ps1` |
