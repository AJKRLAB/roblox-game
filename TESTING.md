# BALL HUNT — Testing Log

Rules: a test is only **PASS** if it was actually executed and its observed result matched the expectation. Static checks, Lune logic tests, Rojo builds and Studio runs are recorded separately. Nothing in this file should be inferred from code generation alone.

## Environment

| Item | Value |
|---|---|
| Date | 2026-12-23 |
| Workspace | `C:\Users\pcuse\roblox game` |
| OS | Windows (win32) |
| Roblox Studio | 0.751.0.7511598 (`version-f4c79f07a7ec40d0`) |
| Rojo | planned v7.8.1 |
| Lune | planned v0.11.2 |
| Python | 3.12.10 (PDF extraction, art previews) |
| Studio runtime tested? | Not yet |

## T-000 — Baseline audit (2026-12-23)

| Check | Expected | Actual | Result |
|---|---|---|---|
| Workspace contents | Know whether existing work exists | `Get-ChildItem` returned 0 entries. | PASS (inspection) |
| PDF readable | Extract specification text | 5 pages extracted with `pypdf`; page-1 image written to `docs/reference/pdf_page1_1_FormXob...png`. | PASS |
| Git status | Repository state known | Not a repo at inspection; initialized locally at baseline. | PASS (inspection) |
| Tool availability | Identify present/missing CLI | git/python/node/ffmpeg present; Rojo/Lune/Wally/Selene/Luau missing. | PASS (inspection) |
| Studio installed | Locate Studio binary | Found `version-f4c79f07a7ec40d0\RobloxStudioBeta.exe`. | PASS (inspection) |

## Test suites planned (results added as they run)

| Suite | Command | Status |
|---|---|---|
| U-01 Config invariants | `scripts/test.ps1` | NOT RUN |
| U-02 MatchSim movement / phases / scoring | `scripts/test.ps1` | NOT RUN |
| U-03 Passing / stealing / OOB | `scripts/test.ps1` | NOT RUN |
| U-04 Bot-only full match simulation (3v3, 5v5) | `scripts/test.ps1` | NOT RUN |
| S-01 Luau syntax compile of every source file | `scripts/test.ps1` | NOT RUN |
| B-01 Rojo place build | `scripts/build.ps1` | NOT RUN |
| ST-01 Open built place in Roblox Studio | manual/automation | NOT RUN |
| ST-02 Play session smoke test (map, HUD, movement, pass, steal, goal) | Studio | NOT RUN |
| ST-03 Device/aspect checks (mobile emulation, portrait) | Studio | NOT RUN |

## Bugs found

| ID | Date | Severity | Description | Status |
|---|---|---|---|---|
| — | — | — | None yet | — |
