# BALL HUNT — Visual Previews & Approval Record

Captured from the working tree built as `build/BALL_HUNT.rbxlx` on **2026-12-27 (Session 4)** (511,597 bytes, SHA-256 `77388DAF2478DAC686BC4BE44AEBBDAF0A3250D2AE17E1BE9DCC31767012552B`) in Roblox Studio 0.751 Play Solo, PC, single client, 1366×768 window (viewport 902×454).

Reference images live in `docs/reference/updated_pdf/` (`p09_ref1_asset_sheet.png`, `p12_ref4_sprite_set_hud.png`, `p13_ref5_roblox_journey.png`, `p14_ref6_logo.png`, `p16_s15_goal_celebration_preview.png`).

| Preview | Screen | Follows | What it shows |
|---|---|---|---|
| `p1_main_menu.png` | Main menu | Ref 5 top-left, Ref 6 logo | Bright green checker pitch + blue sky backdrop, blue "BALL" / yellow→orange "HUNT" pixel wordmark with ball + blue/red paw marks, tagline "Team up • Play • Score!", big Blue/Red cats, orange Play, orange-accent Settings / Profile. Version watermark and Roblox PlayerList removed. Captured 2026-12-27 Session 4. |
| `p1b_settings.png` | Settings panel | Ref 5/6 UI style | Navy 470-tall panel over hidden menu wash; Sound = On and Camera speed = Medium rows; Back button clear. Captured 2026-12-27 Session 4. |
| `p1c_profile.png` | Profile panel | Ref 5/6 UI style | Navy panel over hidden menu: cat faces, "3mk_Infinity", stats, note, Back clear, no overlap. Captured 2026-12-27 Session 4. |
| `p2_lobby.png` | Waiting lobby | Ref 5 top-right | Pastel tiled plaza (richer palette), cherry-blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, waiting pill "Waiting for players... 1/10" + caption "Walk into the glowing PLAY portal!", local cat under "YOU" with ring. No PlayerList overlay. Captured 2026-12-27 Session 4. |
| `p3_hall.png` | Matchmaking Hall | Ref 5 bottom-left | Navy "Select Match Mode" header with trophy, five brighter bordered mode cards (1v1–5v5, Duel / Double Up / Triple Threat / Quad Squad / Full House, cat faces, counts), JOIN QUEUE buttons, red Back. No 3D signage behind overlay. Captured 2026-12-27 Session 4. |
| `p3_hall_queued.png` | Hall, 1v1 queued | Ref 5 bottom-left | Card 1 highlighted "1/2", "Waiting for players - bots fill in 8s [BOT]", red LEAVE QUEUE; other cards dimmed "IN ANOTHER QUEUE"; Back clear. **Session 3 capture (not recaptured Session 4).** |
| `p4_match_hud.png` | Match HUD | Ref 5 bottom-right, §15 preview | Split blue-left / red-right scoreboard "Blue 0 - 0 Red" with cat faces, navy score pill, possession pips on the top edge, centred navy timer capsule `01:57` hanging below (mode hidden). Darker teal paw Pass button left of larger rugby-ball Kick button, SPACE / E captions, hint bar. Captured 2026-12-27 Session 4. |
| `p6_goal_overlay.png` | Goal celebration + kickoff reset | §15 preview (p.16) | Yellow/orange "GOAL!" with blue streak fan, flanking navy paw chips, top-right navy toast "Goal! / Red Scored!", cyan "3s" clock capsule + "No one can reach the ball!" caption, centre shield ring, confetti, score updated 0–1. **Gap:** shield outer ring renders bright white dashed segments; dome skin not visibly cyan (K-20). Captured 2026-12-27 Session 4. |
| `p7_result.png` | Result screen | Ref 4/5 HUD style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red cat faces + 0 : 3, "1v1 - First to 3 goals", "Replay or return to lobby - auto in 5s", green REPLAY and blue BACK TO LOBBY with padded labels. **Session 3 capture (not recaptured Session 4; result overlay re-observed and Replay click verified on Session 4 build).** |

## Approval record

- **Preview set presented:** 2026-12-27 (Session 3) and refreshed 2026-12-27 (Session 4 report accompanying commit on `3d-redesign`).
- **References named:** as listed per row above; no new art direction was introduced.
- **Owner response:** pending at time of writing — logged in `PROGRESS_LOG.md` (2026-12-27 sessions). If no reply within the 10-minute rule window, the build stays as the closest faithful interpretation of the six references + §15 preview; any owner change request is logged in `PROGRESS_LOG.md` and applied in a follow-up commit.

## Not yet previewed / not verified in this build

- Back to Lobby button click (auto-return to lobby was observed).
- Settings toggle clicks (panels opened/closed + captured).
- Shield ring/dome colour fix (ring renders white dashed; dome skin not visibly cyan).
- Mobile/touch layouts (phone landscape, portrait, tablet) — code exists, not yet run.
- Multi-client Local Server (M1–M7) and profiling (P1).
- Published private place (owner-only publish).
