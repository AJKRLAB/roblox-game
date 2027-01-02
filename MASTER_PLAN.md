# BALL HUNT — Master Plan

> Source of truth: `BALL_HUNT_Master_Development_Specification_UPDATED.pdf` (16 pages, six reference images, §15 Goal Celebration & Kickoff Reset + page-16 preview) and the master development prompt Phases 0–11.
> Companion docs: `IMPLEMENTATION_PLAN.md` (phased tasks), `PROJECT_STATUS.md` (honest current state), `TECHNICAL_DOCUMENTATION.md`, `QA_CHECKLIST.md`, `PROGRESS_LOG.md`, `AI_HANDOVER.md`, `KNOWN_ISSUES.md`. Historical detail: `PROJECT_PLAN.md`, `PROJECT_PROGRESS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`.

## 1. Game vision

BALL HUNT is a bright, friendly Roblox party game: **Blue cats vs Red cats**. Two teams of pixel-art cats carry, pass, kick and steal a rugby-style ball to score in the opposing goal. The cats keep their original 2D pixel-art identity (blue / red-orange cats with white muzzle, chest and paws, scarf, dark outline, big eyes) inside a polished, colorful 3D Roblox world: a pastel lobby plaza with cherry-blossom trees and a glowing PLAY portal, a neon-blue Matchmaking Hall with five royal-blue mode cards, and a bright green checkerboard stadium with goals, fences, flowers, bushes and pink cherry-blossom trees.

## 2. Visual source of truth — the six references + §15 preview

All page images were extracted losslessly from the UPDATED PDF on 2026-12-26 and saved in **`docs/reference/updated_pdf/`** (see its `README.md` for the page/file map). The PDF in `C:\Users\pcuse\continue to watch work\` remains the canonical source. Earlier extraction from the previous PDF: `docs/reference/`.

| Ref | PDF page | Content | Required match | Current status (audit) |
|---|---|---|---|---|
| 1 — 4947.png | 9 | Asset sheet: Blue/Red cats, idle/run/kick/pass/shoot/celebrate, rugby ball, effects, 17 UI icons, field tiles, goal/arena elements, score/timer/PASS panels, other assets | Cat sprites, ball frames, icons, palette; field tiles, fences, goals, bushes, flowers, cherry trees | PARTIAL — sprites/icons (paw, ball, cat faces, trophy, gear, profile) visible in Studio; star burst/confetti implemented; carrier swirl trails and expression rows pending |
| 2 — 4671.png | 10 | Concept & mechanics, roadmap, folder structure | Flow, mechanics terminology, team identity | PARTIAL — concept implemented; visuals close |
| 3 — 4670.png | 11 | Game overview: bright green checker pitch, wooden fence perimeter, pink cherry trees, small side goals seen top-down, scoreboard | Bright field, perimeter fence, trees, readable scoreboard | PARTIAL — saturated pitch, smooth centre circle, six-tier stands, paw banner poles, floodlights, closer camera done; perimeter fence/blossoms/crowd detail thinner than Ref 3 |
| 4 — 4946.png | 12 | Character sprite set rows (Idle, Run, Kick, Pass, Celebrate), extras, rugby ball, effects, field elements, icon row, HUD samples | Animations, ball, navy/blue UI tokens, icons | PARTIAL — rows exist; split scoreboard + icon buttons + gold GOAL! + result are close to HUD samples; palette/expression polish pending |
| 5 — 5059.png | 13 | Roblox player journey: main menu, waiting lobby, mode selection, arena gameplay with mobile controls | All four screens | PASS desktop (all 9 previews refreshed Session 5: `p1`, `p1b`, `p1c`, `p2`, `p3`, `p3_hall_queued`, `p4`, `p6`, `p7`); mobile controls unverified |
| 6 — 4997.png | 14 (same as p.1) | BALL HUNT logo: blue "BALL" with white outline, yellow/orange "HUNT" with navy outline, blue & red paw marks, rugby ball, cats on green field and blue sky | Logo and branding | PARTIAL (close) — blue BALL + yellow→orange HUNT pixel wordmark with ball + blue/red paws on bright stadium backdrop; backdrop foreground sparser than Ref 6 |
| §15 preview | 16 | Goal celebration: golden "GOAL!" with blue burst, top split scoreboard (Blue cat · score · Red cat) + timer pill, top-right "Goal! <Team> Scored!" toast, cyan glowing dome/ring protected centre with ball, "3s" clock chip + "No one can reach the ball!", cats outside, mobile joystick + Pass/Kick/Up buttons, bright stadium with cherry blossoms | Goal celebration & kickoff reset visuals + UI | PASS desktop (close, `p6_goal_overlay.png` refreshed Session 5): yellow/orange GOAL! + blue streak fan + navy paw chips, split scoreboard + centred timer capsule (visible), top-right toast, cyan clock chip + caption, confetti, **cyan outer ring + flattened cyan dome**; glass dome still subtle against bright pitch. Joystick/mobile unverified |

**Style reconciliation rule (PDF §2, §3):** cats and ball stay 2D pixel art (EditableImage when allowed, pooled GUI pixel fallback in published places — never blocky Roblox avatars). Lobby, hall and stadium are polished 3D Roblox environments built from parts. Do not invent a different art direction; if a technical limit forces a visible difference, explain it and show alternatives before implementing.

## 3. Non-negotiable requirements

1. **Player flow:** Main menu → Play → waiting lobby → PLAY portal → Matchmaking Hall → mode selection → team assignment (bots labelled `[BOT]`) → match arena → result screen (Replay or Back to Lobby) → lobby. No blank or frozen transition.
2. **Modes:** 1v1, 2v2, 3v3, 4v4, 5v5 — all selectable and playable; queue wait state clear; bot backfill after 8 s; "Stadium busy" honest wait state when a match is running.
3. **Server-authoritative gameplay:** movement input sanitised; possession, passing, catching, interception, stealing, kicking, scoring, timer, phase transitions, team assignment and reset all validated on the server. No client message can award a point.
4. **Goal Celebration & Kickoff Reset (PDF §15):**
   - one point per valid goal, round locked against duplicates;
   - `GoalCelebration` (1.2 s): GOAL! banner, team message, score update, confetti, celebrate animation; set-piece reset-shot camera frames the centre ball/dome (D-19);
   - `KickoffReset` (3.0 s): ball at centre `(0,0)`, velocity zero, no possession/pass/kick/steal/score; both teams on mirrored reset spots (`Config.FormationReset`) outside a **23.7-stud** protected circle (enlarged in Session 5 to match the §15 preview scale, D-19); server pushes any cat inside back out every tick; cyan circular ring + flattened translucent cyan dome + synced `3s → 2s → 1s` countdown shown for every player from the server snapshot (no local timers);
   - countdown reaches zero → protection removed, conceding team restarts with the ball, clock resumes from frozen value, play resumes automatically;
   - a match-ending goal goes straight to `MatchOver` (no reset);
   - leaving, respawning, replacing or late joining during reset is handled safely; no permanent freeze or lost/duplicated ball.
5. **PC + mobile:** PC = WASD/arrow keys, Space Pass, E Kick, right-drag orbit camera; mobile = left virtual joystick, PASS/KICK buttons with icons, right-half drag camera, safe-area-aware layout for landscape and portrait, no overlap with Roblox top bar or notches. Both targets are mandatory and must be tested, not assumed.
6. **Performance & reliability:** pooled effects, controlled part counts (~3,249 world instances currently), 60 Hz server simulation, 20 Hz snapshots, no per-frame workspace searches, lightweight non-colliding shield parts. Profile before claiming smoothness; never promise zero lag.
7. **Honest verification:** distinguish Impl / Lune test / Studio Play Solo / Local Server multi-client / Device / published build. Never claim a test ran without evidence.
8. **Documentation:** update `PROGRESS_LOG.md`, `PROJECT_STATUS.md`, `IMPLEMENTATION_PLAN.md`, `QA_CHECKLIST.md`, `KNOWN_ISSUES.md`, `AI_HANDOVER.md` after every significant task.

## 4. Visual blueprint per screen (what the rebuild must achieve)

- **Main menu (P1):** bright daytime stadium/field with blue sky and pink blossoms behind a light wash; big BALL HUNT pixel-style logo (blue BALL + yellow/orange HUNT + ball + paws); two large cats (Blue left, Red right) front and center with paws fully visible; right column: large green Play (play triangle), royal-blue Settings (gear), Profile (person) — Shop remains hidden; tagline "Team up • Play • Score!" with paw marks.
- **Lobby (P2):** open light-lavender tiled plaza with white fences, green bushes, pink cherry-blossom trees, stadium seats in the distance, blue paw banners, glowing blue neon arched PLAY portal with steps and sign, BALL HUNT billboard, other cats (ambient plaza cats) scattered; top pill "Waiting for players… n/10" (real count from server); walking cat under "YOU".
- **Matchmaking Hall (P3):** clean dark-navy hall with blue window frames and neon strips, floor tiles; overlay header panel with trophy + "Select Match Mode"; five tall royal-blue cyan-edged cards each "1 vs 1 … 5 vs 5" with cat icons and queue counts, JOIN/LEAVE states; red Back button below; no 3D signage behind the overlay text; portrait = vertical list.
- **Arena & HUD (P4):** bright saturated green checker pitch, white lines, smooth centre circle, blue (left) and red (right) goals with checkered nets, wooden fence and cherry-blossom trees around the pitch, bright blue sky, light crowd stands; third-person camera close behind the local cat as in Ref 5; HUD: top-center split scoreboard (Blue cat + "Blue" + score | score + "Red" + Red cat) with timer pill beneath; mobile: translucent joystick bottom-left; PASS (paw icon) and KICK (ball icon) round buttons bottom-right; decide the third Up button with the owner (currently deferred).
- **Goal celebration (P6):** per §15 preview — huge yellow/orange "GOAL!" with blue streaks and navy paw chips, top-right navy toast with ball icon "Goal! <Team> Scored!", scoreboard updated, timer visible, glowing cyan circular ring + translucent flattened dome around the centre ball, clock chip "3s" and "No one can reach the ball!" caption clear of the local cat, both teams visibly outside the circle, confetti brief and light, then smooth resume.
- **Result (P7):** navy rounded panel in HUD style: winner title with team color, team faces + final score, reason (first to N / full time), Replay (green) and Back to Lobby (blue) buttons, auto-return countdown.
- **Sprites & effects (P8):** larger dark oval eyes with white highlight, open-mouth expressions, red-orange Red cat palette, full animation rows evidenced; blue/red swirl trails behind carriers, star-burst on goal, small dust puffs; everything lightweight and pooled.

## 5. Configuration & decisions (see `DECISIONS.md` and `Config.luau`)

- Match: 120 s clock, first to 3 goals, Draw on tie, 6 s result pause (`ResultSeconds = 6`), auto-rematch in the current single-room flow; match camera Distance 15.5 / Height 11 / Pitch 30°; lobby camera 18 / 8 / 23°; reset-shot camera `Camera.ResetShot` Distance 44 / Pitch 16.5° / TargetY -2.4 / FOV 68; restart formation `Config.FormationReset` = `{28.7, 0}, {16, -26}, {29, 18}, {-26, 22}, {20, -20}` (mirrored for Red), all beyond the protected radius + 1; lobby spawn z = 6.
- Goal reset: `GoalCelebrationSeconds = 1.2`, `KickoffResetSeconds = 3.0`, `KickoffProtectRadius = 23.7`, `ShieldVisualRadius = 23.7`.
- Movement/steal: human 17.5 (carrier 18.7), bot 19.0 (carrier 16.9), steal grace 0.65 s, steal-back lockout 1.1 s, initial kickoff grace 0.9 s. Provisional — tune only after human playtest.
- D-15: pixel-art cats/ball explicitly approved by owner 2026-12-24. D-16: published fallback = pooled GUI pixel rectangles. D-17: hall header below 70 px top strip. D-18: goal reset phases/timing server-owned. D-19 (Session 5): protected radius 23.7 studs, new reset spots, reset-shot camera, cyan shield ring/dome, layout refinements. D-20 (Session 6): transient notices on dedicated top-most `BallHuntHudToast` ScreenGui (DisplayOrder 30), placed below the hall header in `hall` phase.

## 6. Deferred / intentionally not built (documented, hidden, never fake)

- Shop button: hidden (not functional). Third Up touch button: not built. DataStore persistence: none (session-only stats/settings). One match room at a time: accepted. Custom cat skins (concept sheet `docs/media/pixel_cat_custom_skins.png`) not implemented. These stay hidden or honestly labelled; re-open only on owner request.

## 7. Technical constraints discovered

- `AssetService:CreateEditableImage` is blocked in published places unless the owner enables *Allow Mesh / Image APIs*; fallback pixel renderer solves it (D-16).
- `GuiService:GetGuiInset()` returns `0,0` in Studio Play Solo; hall header uses a fixed 70 px top strip (D-17).
- Studio 0.751 has `WritePixelsBuffer` but not `WritePixels`/`ReadPixels` (D-13).
- Publishing and live-place checks require the owner's Roblox account (O-18) — Phase 10 stays blocked until the owner publishes.
- Roblox served UI uses the top bar (~58–70 px); mobile safe areas must be read on relayout.
- Roblox enum members must exist in the real Roblox API (a typo like `Enum.Material.Smooth` compiles in Lune but errors at runtime); `tests/run.luau` now validates `Enum.<Type>.<Item>` references against an allow-list (29/29 clean, Session 5).

## 8. Design approval protocol (PDF §9, §15)

For every major visual screen/component: show a preview PNG (`docs/previews/`) or Studio screenshot, explain which reference it follows and what changes, ask the owner, wait up to 10 minutes while continuing independent work (tests, docs, other previews), then if there is no reply continue only with the closest faithful interpretation of the supplied references. Log date/time, preview, reference, response or timeout, decision, and status in `PROGRESS_LOG.md`. Ask again only if a technical limitation forces a materially different visible result.

**2027-01-01 Session 5 record:** all 9 previews in `docs/previews/` refreshed on the Session 5 final build (516,415 B, SHA-256 `8A30EED5…D9BB4`): `p1_main_menu.png`, `p1b_settings.png`, `p1c_profile.png`, `p2_lobby.png`, `p3_hall.png`, `p3_hall_queued.png`, `p4_match_hud.png`, `p6_goal_overlay.png`, `p7_result.png`; mapping in `docs/previews/README.md`; approval request presented in the Session 5 report 2027-01-01; response pending (logged in `PROGRESS_LOG.md`).

**2027-01-02 Session 6 record:** no preview recaptured (only the transient Notice toast changed — now on top-most `BallHuntHudToast`, below hall header, D-20; verified in `docs/media/session6_phone_hall_toast.png`). Previews remain the Session 5 set; owner approval still pending. Session 6 evidence in `docs/media/session6_*.png` (2-client Local Server M1–M5/M7, 2v2, phone landscape, 4:3 lobby, PC orbit/move).
