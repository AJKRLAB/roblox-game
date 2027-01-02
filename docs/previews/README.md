# BALL HUNT — Visual Previews & Approval Record

All 9 previews last recaptured from the working tree built as `build/BALL_HUNT.rbxlx` on **2027-01-01 (Session 5 — the 2026-12-28 edits finished)** (516,415 bytes, SHA-256 `8A30EED54FD44F2EABA43579EB12CC26F5C63F006CFE4E978A28550E5ECD9BB4`) in Roblox Studio 0.751.0.7511608 Play Solo, PC, single client, 896×463 viewport crop of the 1366×768 window. **Session 6 (2027-01-02)** changed only the transient Notice toast (now on a dedicated top-most ScreenGui, placed below the hall header — see `docs/media/session6_phone_hall_toast.png`); the previews were not recaptured and `p3_hall_queued.png` therefore does not show that transient toast. Current build: 517,666 bytes, SHA-256 `137F7E4E0F4816441ACF12CBA638F3B8BE86D2B9033FB5E3573492155D82992A`.

Reference images live in `docs/reference/updated_pdf/` (`p09_ref1_asset_sheet.png`, `p12_ref4_sprite_set_hud.png`, `p13_ref5_roblox_journey.png`, `p14_ref6_logo.png`, `p16_s15_goal_celebration_preview.png`).

| Preview | Screen | Follows | What it shows |
|---|---|---|---|
| `p1_main_menu.png` | Main menu | Ref 5 top-left, Ref 6 logo | Bright green checker pitch + blue sky backdrop, blue "BALL" / yellow→orange "HUNT" pixel wordmark with ball + blue/red paw marks, tagline "Team up • Play • Score!", big Blue/Red cats **fully visible incl. paws**, green Play pill, royal-blue Settings / Profile. Version watermark and Roblox PlayerList removed. Captured 2027-01-01 Session 5. |
| `p1b_settings.png` | Settings panel | Ref 5/6 UI style | Navy panel over hidden menu wash; Sound = On and Camera speed = Medium rows; Back button clear. Captured 2027-01-01 Session 5. |
| `p1c_profile.png` | Profile panel | Ref 5/6 UI style | Navy panel over hidden menu: cat faces, "3mk_Infinity", stats (Matches/Wins/Losses/Goals 0), note, Back clear, no overlap. Captured 2027-01-01 Session 5. |
| `p2_lobby.png` | Waiting lobby | Ref 5 top-right | Pastel tiled plaza, cherry-blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, waiting pill "Waiting for players... 1/10" + caption "Walk into the glowing PLAY portal!", local cat under "YOU" with inlaid spawn ring, **5 ambient blue/red plaza cats**, closer lobby camera (spawn z=6). No PlayerList overlay. Captured 2027-01-01 Session 5. |
| `p3_hall.png` | Matchmaking Hall | Ref 5 bottom-left | Navy "Select Match Mode" header with trophy, five **royal-blue cyan-edged** mode cards (1v1–5v5, Duel / Double Up / Triple Threat / Quad Squad / Full House, cat faces, counts), JOIN QUEUE buttons, red Back; brighter blue window frames/panes behind. No 3D signage behind overlay text. Captured 2027-01-01 Session 5. |
| `p3_hall_queued.png` | Hall, 1v1 queued | Ref 5 bottom-left | Card 1 highlighted "1/2" with "Waiting for players - bots fill in 4s [BOT]", red LEAVE QUEUE; other cards dimmed "IN ANOTHER QUEUE"; Back clear. Captured 2027-01-01 Session 5. |
| `p4_match_hud.png` | Match HUD | Ref 5 bottom-right, §15 preview | Split blue-left / red-right scoreboard "Blue 0 - 0 Red" with cat faces, navy score pill, possession pips on the top edge, centred navy timer capsule `01:57` fully visible below the bar (mode hidden). Darker teal paw Pass button left of larger rugby-ball Kick button, SPACE / E captions, hint bar. Captured 2027-01-01 Session 5. |
| `p6_goal_overlay.png` | Goal celebration + kickoff reset | §15 preview (p.16) | Yellow/orange "GOAL!" with blue streak fan, flanking navy paw chips, top-right navy toast "Goal! / Red Scored!", timer `01:55` **no longer covered**, **cyan outer ring + flattened translucent cyan dome** around the centre ball, cyan "1s" clock capsule + "No one can reach the ball!" caption, confetti, score updated 0–1; set-piece reset-shot camera framing the centre. Captured 2027-01-01 Session 5. |
| `p7_result.png` | Result screen | Ref 4/5 HUD style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red cat faces + 0 : 3, "1v1 - First to 3 goals", "Replay or return to lobby - auto in 3s", green REPLAY and blue BACK TO LOBBY with padded labels. Captured 2027-01-01 Session 5. |

## Supporting evidence (not previews)

- `docs/media/session5_settings_sound_off.png` — Sound row after click: On → Off (Sound toggle working).
- `docs/media/session5_settings_camera_high.png` — Camera speed row after click: Medium → High.
- `docs/media/session5_back_to_lobby_before.png` / `session5_back_to_lobby_after.png` — result frame ("auto in 6s") before clicking BACK TO LOBBY and the lobby 1.4 s after.

## Approval record

- **Preview set presented:** 2027-01-01 (Session 5 report accompanying commit on `3d-redesign`); all 9 PNG recaptured on the final Session 5 build (`p1`–`p7`).
- **References named:** as listed per row above (Ref 3/4/5/6 + §15 p.16 preview); no new art direction was introduced.
- **Owner response:** pending at time of writing — logged in `PROGRESS_LOG.md` (2027-01-01 Session 5). If no reply within the 10-minute rule window, the build stays as the closest faithful interpretation of the six references + §15 preview; any owner change request is logged in `PROGRESS_LOG.md` and applied in a follow-up commit.

## Not yet verified in this build (as of Session 6, 2027-01-02)

- Individual PC inputs: Space pass, E kick, in-match right-drag (K-16; lobby right-drag orbit yaw/pitch now verified Session 6 — `docs/media/session6_pc_rmb_orbit.png`, `session6_pc_rmb_pitch.png`).
- Audio audibility.
- Mobile/touch: PASS tap on phone landscape, phone portrait layout (D3), 4:3 hall/match (D4), real phone (D5). Session 6 emulated iPhone 17 Pro landscape covered menu/lobby/hall/HUD/result fit, joystick drag, camera drag and KICK tap (`docs/media/session6_phone_*.png`).
- Local Server multi-client: M1–M5 PASS, M7 auto-return PASS, M6 PARTIAL (no join-in-progress path — "Stadium busy"); multi-client Replay click and 3v3–5v5 runtime not run.
- Profiling (P1/P4), forced-fallback recheck on current build (S12).
- Published private place (owner-only publish, U1–U3).
- Remaining visual refinements: hall backdrop depth, stadium perimeter fence/blossom density/crowd styling, menu backdrop foreground, carrier swirl trails, cat expression rows (K-05).
