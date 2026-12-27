# BALL HUNT — Known Issues

> Audit date: **2026-12-27 (Session 3)**. Severity = impact on the master prompt's goals. Status: OPEN / ACCEPTED / BLOCKED (owner) / MITIGATED / FIXED.
> "Visual" rows are fidelity gaps against the six references, not crashes.

| ID | Severity | Area | Issue | Workaround / plan | Status |
|---|---|---|---|---|---|
| K-01 | High (verification) | Publishing | Live published place not confirmed to run the current code (owner-only publish, O-18); the earlier "B" square fix is not yet confirmed live. | Owner: Studio → File → Publish to Roblox; join via Roblox client; check pixel cats + goal reset (`QA_CHECKLIST.md` U1–U3). | BLOCKED (owner) |
| K-02 | High (verification) | Multiplayer | No multi-client Local Server run yet for queues, team assignment, synced GOAL!/countdown/shield, disconnect during reset. | Run Test → Local Server with 2–3 clients (`QA_CHECKLIST.md` M1–M7). | OPEN |
| K-03 | High (verification) | Mobile | Touch joystick, PASS/KICK, camera drag in a match, phone portrait and tablet layouts never exercised at runtime. | Studio Test → Device on phone landscape/portrait + tablet (`QA_CHECKLIST.md` D2–D4). | OPEN |
| K-04 | Medium | Mobile UI | Touch layout branches exist and `setTouchVisible` blanks SPACE/E captions, but mobile layout has not been re-verified against the rebuilt split scoreboard / action buttons. | Covered by D2–D4. | OPEN |
| K-05 | Medium | Visual | Remaining visual gaps vs refs (reduced from High): hall 3D backdrop is minimal navy stripes (no windows/neon architecture); stadium perimeter fence/blossoms/crowd detail thinner than Ref 3; HUNT logo lettering cream rather than orange/yellow; carrier swirl trails not built; cat expression rows/palette polish pending. | Owner review of `docs/previews/`; refinement pass on `LobbyBuilder`/`StadiumBuilder`/`MenuGui`/`gen_sprites.py`/`Effects`. | OPEN |
| K-06 | High | Gameplay UI / verification | Replay button + `Replay` remote + server handler exist, but the click path was **not exercised** in Studio (automation interrupted). Back to Lobby click likewise not clicked; auto-return to lobby was observed. | Studio Play Solo quick pass (result → REPLAY → fresh match; result → BACK TO LOBBY); then Local Server M7. | OPEN |
| K-07 | Low | UX | Loading screen `BallHuntLoading` added and seen; no reconnect/retry UI if server never answers (boot-error label remains). | Optional retry copy; low priority. | MITIGATED |
| K-08 | Low (verification) | Settings/Profile | Settings and Profile panels exist on the rebuilt menu but were not re-opened/screenshotted this session. | Quick Play Solo capture. | OPEN |
| K-09 | Low (verification) | Audio | Built-in sounds created without errors in logs; audibility never checked; no music. | Listen/verify on PC + phone (`QA_CHECKLIST.md` F8). | OPEN |
| K-10 | Medium (verification) | Performance | No Studio profile of a full match; world grew to **2729 instances** (from 2107). No smoothness claim. | Profile in Studio (`QA_CHECKLIST.md` P1); record numbers; optimize if needed. | OPEN |
| K-11 | Medium | Gameplay | Only one match room at a time; other queues show "Stadium busy" / wait. | Accepted limitation (D-07); clear waiting text; reopen only if owner asks. | ACCEPTED |
| K-12 | Low | UX/scope | Shop button hidden; no third "Up" touch button; stats/settings session-only (no DataStores). | Documented deferrals (D-10 etc.); not shown as fake buttons; reopen on request. | ACCEPTED |
| K-13 | Low | Code hygiene | Part-I modules `src/server/ArenaBuilder.luau`, `CatFactory.luau`, `BallFactory.luau` remain un-booted; legacy palette in `Theme.luau` unused. | Leave untouched; not referenced by init scripts. | ACCEPTED |
| K-14 | Low | Docs/build | `build/BALL_HUNT.rbxlx` is gitignored; Studio saves change its byte size. Current fresh build is 502,890 B. | Rebuild with `scripts/build.ps1` before test sessions; archive Studio-saved copies in `backups/`. | MITIGATED |
| K-15 | Low | Balance | Bot pace/tackle and provisional constants not tuned by human playtests. Observed in 1v1 Play Solo: idle player lost 0–3 in ~33 s; bot fills in 8 s. | Human playtest; tune `Config.luau` only with test updates. | OPEN |
| K-16 | Low (verification) | PC controls | Right-drag camera orbit and Space/E inputs not individually asserted in evidence (W movement + camera follow seen). | Explicit quick PC test (`QA_CHECKLIST.md` S11). | OPEN |
| K-17 | Medium | Reliability | Goal-reset edge cases (leave/rejoin, lag, duplicate events) unit-tested only; runtime multi-client unproven. | M3–M6 Local Server run. | OPEN |
| K-18 | Low | UI polish | Timer capsule text (`1v1 2:00`) is small at 1366×768 (~21 px) though legible; capsule could widen (e.g. 148s/34s). | Optional sizing tweak in `Hud:relayout`. | OPEN |

## Old notes (still valid)
- `AssetService:CreateEditableImage` is blocked in published places unless the owner enables *Allow Mesh / Image APIs*. Workaround: pooled GUI pixel fallback (D-16). Reverify after next publish.
- `GuiService:GetGuiInset()` returns `0,0` in Studio Play Solo; hall header uses a fixed 70 px top strip (D-17).
- Studio 0.751 has `WritePixelsBuffer` but not `WritePixels`/`ReadPixels` (D-13).
- Publishing and live-place checks need the owner's Roblox account (O-18).
- Core GUI PlayerList/Backpack are disabled client-side via `StarterGui:SetCoreGuiEnabled` in `init.client.luau`.
