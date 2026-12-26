# BALL HUNT — Known Issues

| ID | Severity | Area | Issue | Workaround / plan | Status |
| --- | --- | --- | --- | --- | --- |
| K-01 | High (verification) | Publishing | Live published place may still run the old code until the owner republishes. | Owner: Studio → File → Publish to Roblox; then join via Roblox client and check the pixel cat + goal reset. | OPEN (owner) |
| K-02 | High (verification) | Multiplayer | Multi-client Local Server behaviour not tested for the goal reset and queues. | Run Test → Local Server with 2 clients (`QA_CHECKLIST.md` M1–M7). | OPEN |
| K-03 | High (verification) | Mobile | Touch joystick, KICK/PASS, camera drag in a match and phone portrait layout not tested in Studio Device. | Run Test → Device on phone landscapes/portrait (`QA_CHECKLIST.md` D2–D3). | OPEN |
| K-04 | Medium | Hall layout | Subtitle text overlaps the 3D wall sign behind it; readable but noisy. Portrait/list layout of the hall not re-checked after the header fix. | Optional subtitle backdrop; check portrait in Studio Device. | OPEN (cosmetic) |
| K-05 | Medium | Matchmaking | Only one match room at a time; other full queues wait with "Stadium busy". | By design (D-07). | Accepted |
| K-06 | Low | Gameplay | Bot-only pacing: goals arrive every ~20–25 s in 3v3, so bot matches end on the score limit around 67 s (wall time with pauses). Human balance not playtested. | Tune `Config.Bots.*`, `Config.Ball.*` after human playtest. | OPEN |
| K-07 | Low | Menu | Shop button and the reference third arrow-up touch button are not built (hidden). | By design (D-10). | Deferred |
| K-08 | Low | Persistence | Stats and settings are session-only (no DataStore). | By design (D-10). | Deferred |
| K-09 | Low | Audio | Built-in Studio sounds are configured and create without errors; audible output was not verified. | Verify on a device with sound. | NOT VERIFIED |
| K-10 | Low | Result flow | Result overlay → lobby was seen only in an earlier build, not re-captured in the newest build. | Re-check in next Studio run. | PARTIAL |
| K-11 | Medium (verification) | Performance | No Studio performance profile of a full match. | Use Studio performance tools during a full match. | NOT RUN |
| K-12 | Low | Code hygiene | Old Part I modules (`ArenaBuilder`, `CatFactory`, `BallFactory`) are still in `src/server/` but not booted. | Remove only after owner/regression check; left untouched to preserve history. | Accepted |
