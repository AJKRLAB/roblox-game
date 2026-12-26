# BALL HUNT — Known Issues

> Audit date: 2026-12-26 evening. Severity = impact on the master prompt's goals. Status: OPEN / ACCEPTED / BLOCKED (owner).
> "Visual" rows are fidelity gaps against the six references, not crashes.

| ID | Severity | Area | Issue | Workaround / plan | Status |
|---|---|---|---|---|---|
| K-01 | High (verification) | Publishing | Live published place has not been confirmed to run the current code (owner-only publish, O-18); prior live test showed a "B" square fixed by the pixel fallback, but the fix is not yet confirmed live. | Owner: Studio → File → Publish to Roblox; join via Roblox client; check pixel cats + goal reset (`QA_CHECKLIST.md` U1–U3). | BLOCKED (owner) |
| K-02 | High (verification) | Multiplayer | No multi-client Local Server run yet for queues, team assignment, synced GOAL!/countdown/shield, disconnect during reset. | Run Test → Local Server with 2–3 clients (`QA_CHECKLIST.md` M1–M7). | OPEN |
| K-03 | High (verification) | Mobile | Touch joystick, PASS/KICK, camera drag in a match, phone portrait and tablet layouts never exercised at runtime. | Studio Test → Device on phone landscape/portrait + tablet (`QA_CHECKLIST.md` D2–D4). | OPEN |
| K-04 | Medium | Mobile UI | Old phone-layout code paths exist, but with the planned HUD rebuild they must be re-verified; current button style/placement differs from Ref 5/§15 anyway. | Covered by Phase 6 rebuild + D2–D4. | OPEN |
| K-05 | High | Visual | Main menu, lobby, hall, stadium, HUD, goal overlay, logo are not faithful to Refs 1–6 / §15 preview (see `PROJECT_STATUS.md` §4 and `QA_CHECKLIST.md` V1–V12). | Phase 3 previews (P1–P8) then Phase 4–7 rebuilds. | OPEN |
| K-06 | High | Gameplay UI | Result screen has no **Replay / Play Again**; only Back to Lobby + 6 s auto-return. | Add Replay request (server-validated, only after MatchOver) + result redesign (Phase 2.3 / 5.4 / P7). | OPEN |
| K-07 | Medium | UX | No loading indicator while remotes/state are pending; only a boot-error label on failure. | Add loading overlay + timeout/retry-safe message (Phase 2.4). | OPEN |
| K-08 | Medium | Hall/result evidence | Result → lobby return was only seen in an older build (`act_result*.png`); hall 3D signage currently overlaps the overlay header/cards. | Rebuild hall overlay + result; re-capture in Studio (Phase 6, 9). | OPEN |
| K-09 | Low (verification) | Audio | Built-in sounds are created without errors in earlier logs, but audibility was never checked; no music. | Listen/verify on PC + phone (Phase 9, F8). | OPEN |
| K-10 | Medium (verification) | Performance | No Studio profile of a full match (frame time, memory, network) on PC or emulated phone. | Profile in Phase 8 (`QA_CHECKLIST.md` P1); record actual numbers; no smoothness claims meanwhile. | OPEN |
| K-11 | Medium | Gameplay | Only one match room at a time; adding a parallel queue while busy shows "Stadium busy" / cannot join until free. | Accepted limitation (D-07); clearly worded wait state; reopen only if owner requests multiple rooms. | ACCEPTED |
| K-12 | Low | UX/scope | Shop button hidden; no third "Up" touch button; stats/settings not persisted (session only, no DataStores). | Documented deferrals (D-10 etc.); do not show fake buttons; re-open on owner request. | ACCEPTED |
| K-13 | Low | Code hygiene | Part-I modules `src/server/ArenaBuilder.luau`, `CatFactory.luau`, `BallFactory.luau` remain but are not booted; unused legacy palette in `Theme.luau`. | Leave untouched until owner/regression approval; not referenced by current init scripts. | ACCEPTED |
| K-14 | Low | Docs/build | Working `build/BALL_HUNT.rbxlx` (543,270 B, Studio-saved) differs in size from a fresh Rojo build (463,265 B) of the same scripts; earlier docs quoted stale byte sizes. | Rebuild with `scripts/build.ps1` before a test session; archive Studio-saved copies under `backups/`; docs now record both. | MITIGATED |
| K-15 | Low | Balance | Bot pace/tackle values and provisional rule constants (O-01, O-02, O-11, O-14, O-15) not tuned by real human playtests. | Human playtest; tune `Config.luau` only with test updates; log values. | OPEN |
| K-16 | Low (verification) | PC controls | Right-drag camera orbit and individual Space/E/WASD inputs not separately documented in evidence. | Explicit PC control test in Phase 9 (S9). | OPEN |
| K-17 | Medium | Reliability | Goal-reset edge cases (leave/rejoin, lag, duplicate events) are unit-tested only; runtime multi-client behaviour unproven. | M3–M6 Local Server run; add a latency simulation test (5.7). | OPEN |

## Old notes (still valid)
- `AssetService:CreateEditableImage` is blocked in published places unless the owner enables *Allow Mesh / Image APIs*. Workaround: pooled GUI pixel fallback (D-16). Fixed the published "B" square once; reverify after the next publish.
- `GuiService:GetGuiInset()` returns `0,0` in Studio Play Solo; hall header uses a fixed 70 px top strip (D-17).
- Studio 0.751 has `WritePixelsBuffer` but not `WritePixels`/`ReadPixels` (D-13).
- Publishing and live-place checks need the owner's Roblox account (O-18).
