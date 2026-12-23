# BALL HUNT — Work Log

Chronological record. Newest entries are appended at the bottom. Every meaningful task records: date, files changed, what changed, why, checks/tests actually performed, results and errors.

## 2026-12-23 — Baseline: inspection and planning (Phase 0)

**Goal:** Understand existing work and environment, extract the brief, write the plan and initial docs before coding.

**Actions**
1. Read the agent prompt text and extracted all 5 pages from `BALL_HUNT_Project_Brief_and_AI_Prompt.pdf` with Python `pypdf`; extracted the page-1 reference image to `docs/reference/`.
2. Inspected `C:\Users\pcuse\roblox game` — empty. Checked git, python, node, Roblox Studio versions, CLI tool availability and GitHub reachability.
3. Initialised a local git repository with `main` branch and created the source/doc/tool folders.
4. Wrote `PROJECT_PLAN.md`, `README.md`, `PROJECT_STATUS.md`, `DECISIONS.md`, `TESTING.md`, `WORK_LOG.md`, `HANDOFF.md` and `.gitignore`.

**Why:** The brief's non-negotiable workflow requires an audit, a plan and honest 0% baseline documentation before implementation. The workspace was empty, so no existing user work was overwritten.

**Checks performed**
- PDF extracted: 5 pages, one embedded image; text confirmed core rules and open decisions.
- Tool/env inspection only; no game code, build or runtime tests yet.

**Errors / caveats**
- The built-in `read` tool could not parse the PDF directly (model input limitation); used `pypdf` successfully instead.
- Initial `npm --version` call hit PowerShell execution policy for `npm.ps1`; npm is not needed for this build.
- Studio is installed but BALL HUNT has not yet been opened or tested in Studio.

**Next task:** Finish Phase 0 project/tooling setup, then Phase 1 map-first prototype.
