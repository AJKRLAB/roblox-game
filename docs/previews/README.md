# BALL HUNT — Visual Previews & Approval Record

Captured from the working tree built as `build/BALL_HUNT.rbxlx` on **2026-12-27** (502,890 bytes, SHA-256 `6225923648A080E58B5C9FC1BCF19D6636E7BE7E8ABA66ED4569A24F1B74298E`) in Roblox Studio 0.751 Play Solo, PC, single client, 1366×768.

Reference images live in `docs/reference/updated_pdf/` (`p09_ref1_asset_sheet.png`, `p12_ref4_sprite_set_hud.png`, `p13_ref5_roblox_journey.png`, `p14_ref6_logo.png`, `p16_s15_goal_celebration_preview.png`).

| Preview | Screen | Follows | What it shows |
|---|---|---|---|
| `p1_main_menu.png` | Main menu | Ref 5 top-left, Ref 6 logo | Bright green checker pitch + blue sky backdrop, blue "BALL" / cream "HUNT" pixel wordmark with ball + blue/red paw marks, tagline "Team up • Play • Score!", big Blue/Red cats, green Play, navy Settings / Profile. Version watermark and Roblox PlayerList removed. Captured in an 824-wide Studio window (viewport 793×492). |
| `p2_lobby.png` | Waiting lobby | Ref 5 top-right | Pastel tiled plaza, cherry-blossom trees, paw banners, BALL HUNT billboard, glowing blue PLAY portal, top pill "Waiting for players... 1/10" + caption "Walk into the glowing PLAY portal!", local cat under "YOU" with ring. No PlayerList overlay. |
| `p3_hall.png` | Matchmaking Hall | Ref 5 bottom-left | Navy "Select Match Mode" header with trophy, five bordered mode cards (1v1–5v5, Duel / Double Up / Triple Threat / Quad Squad / Full House, cat faces, counts), JOIN QUEUE buttons, red Back. No 3D signage behind overlay. |
| `p3_hall_queued.png` | Hall, 1v1 queued | Ref 5 bottom-left | Card 1 highlighted gold "1/2", "Waiting for players - bots fill in 8s [BOT]", red LEAVE QUEUE; other cards dimmed "IN ANOTHER QUEUE"; Back clear. |
| `p4_match_hud.png` | Match HUD | Ref 5 bottom-right, §15 preview | Split blue-left / red-right scoreboard "Blue 0 - 0 Red" with cat faces, score dash centred, possession pips on the top edge, separate navy timer capsule "1v1 2:00" hanging below. Teal paw Pass button left of larger Kick (rugby ball) button, key captions SPACE / E, hint bar. |
| `p6_goal_overlay.png` | Goal celebration + kickoff reset | §15 preview (p.16) | Gold "GOAL!" wordmark under the timer capsule (no blocky sprite burst), top-right navy toast "Goal! / Red Scored!", cyan "3s" chip + "No one can reach the ball!" caption, cyan centre shield ring, confetti, score updated 0–1. |
| `p7_result.png` | Result screen | Ref 4/5 HUD style, spec §4 step 6 | Navy gold-rimmed panel "RED TEAM WINS!", Blue/Red cat faces + 0 : 3, "1v1 - First to 3 goals", "Replay or return to lobby - auto in 5s", green REPLAY and blue BACK TO LOBBY with padded labels. |

## Approval record

- **Preview set presented:** 2026-12-27 (session report accompanying commit on `3d-redesign`).
- **References named:** as listed per row above; no new art direction was introduced.
- **Owner response:** pending at time of writing — logged in `PROGRESS_LOG.md` (2026-12-27 session). If no reply within the 10-minute rule window, the build stays as the closest faithful interpretation of the six references + §15 preview; any owner change request is logged in `PROGRESS_LOG.md` and applied in a follow-up commit.

## Not yet previewed / not verified in this build

- Replay button click (server handler added; click path not yet exercised in Studio).
- Back to Lobby button click (auto-return to lobby was observed).
- Settings / Profile panels on the new menu.
- Mobile/touch layouts (phone landscape, portrait, tablet) — code exists, not yet run.
- Multi-client Local Server (M1–M7) and profiling (P1).
- Published private place (owner-only publish).
