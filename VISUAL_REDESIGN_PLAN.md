# BALL HUNT — VISUAL REDESIGN PLAN

> Phase 0 deliverable for the visual-redesign branch. This document records the
> audit of the existing project, the requirements taken from the two supplied
> reference images, the visual gaps, the files to change, the proposed work,
> risks and acceptance criteria. It is a living document: results are appended
> per phase and never overwritten.

- **Date:** 2026-12-23
- **Branch:** `visual-redesign` (development; `main` stays the protected delivered version)
- **Reference source:** `BALL_HUNT_Master_Development_Prompt.pdf` (2 reference images embedded, extracted and inspected)
- **Approval gate:** Phase 1 stops here for the owner's visual approval before Phase 2 (controls) begins.

---

## 1. Current implementation (audit)

BALL HUNT already exists and is playable: a server-authoritative Blue-vs-Red
cats match on an 80 × 45 stud pitch, 3–5 cats per team with bots, pass/steal/
score rules, HUD, effects and a 59-check Lune test suite. It was delivered on
`main` (`4b7e7e6`) with Studio evidence.

| Area | File | Current state |
| --- | --- | --- |
| Field, fence, goals, garden, lighting | `src/server/ArenaBuilder.luau` | Checkerboard 5-stud tiles, wooden rail fence, ball-lobe cherry/green trees, bushes, flowers, paths, paw goal pads, colour grade + bloom. ~1718 arena instances. |
| Cats | `src/server/CatFactory.luau`, `src/shared/Theme.luau` | 23 × 21 voxel-grid pixel cats (head, ears, eyes, muzzle, scarf, body, tail) in flat voxels, 4.6-stud footprint. |
| Ball | `src/server/BallFactory.luau` | Brown ellipsoid, cream end bands, laces, warm point light, shadow. |
| Camera | `src/client/CameraController.luau`, `src/shared/Config.luau` | Fixed straight-down scriptable camera, vertical FOV 38°, fitted to any aspect ratio via `HalfExtentX/Z`. |
| HUD | `src/client/Hud.luau` | Navy/gold panels, Blue/Red score panels, centre timer, possession chip, tip pill, announcements, result panel, mobile PASS button (lime) + joystick, PC hint. |
| Effects | `src/client/Effects.luau` | Built-in Studio sounds, confetti, goal flash, floating labels, pass trail. |

## 2. Reference image requirements

The two images define a bright, cheerful 2D pixel-art sports game:

- **Field:** vivid alternating green checkerboard squares, crisp white boundary
  and centre markings, compact pitch framed by the fence.
- **Scenery:** warm wooden fence around the field; pink cherry-blossom trees,
  green trees, bushes, small flowers; a cheerful outdoor atmosphere; scenery
  frames the pitch without hiding it.
- **Cats:** cute pixel cats with big white faces, dark outlines, blue or
  red/orange fur, matching scarf/clothing; identical proportions for both
  teams; readable from the top-down camera.
- **Ball:** clearly a rugby-style oval, visible against the grass, associated
  with the carrier.
- **Goals:** two opposing goals at the short ends, team coloured (blue left,
  red right in the reference gameplay shot).
- **UI:** deep-blue rounded panels, white text, bright green accents, gold
  details, cute icons; Blue/Red scoreboard pills ("Blue 0 – 0 Red"); a PASS
  button bottom-right and joystick bottom-left on mobile; "BALL HUNT
  Catch • Pass • Score" branding.

## 3. Visual differences (current vs reference)

1. **Pitch colour** is slightly yellow/desaturated compared with the reference's
   juicy green; checker contrast is low.
2. **Cats are small** on screen and their palette is muted; the white face and
   dark outline do not pop at gameplay distance.
3. **Ball** is small and low-contrast against the grass; it reads as a brown blob
   rather than a rugby oval.
4. **Fence** is thin and pale; the reference fence is a chunky warm wooden frame.
5. **Trees** read as smooth balloons; the reference has fluffy pixel canopies,
   and there is not enough pink around the pitch.
6. **Camera** is perfectly straight down, so vertical scenery (fence, trees,
   goals, cats) is flattened; the reference gameplay view has a slight 3/4
   perspective while still showing the whole field.
7. **HUD possession chip** is anchored off-centre and hangs over the Red panel;
   the centre column lacks the BALL HUNT / Catch • Pass • Score branding.
8. **PASS button** is bright green over the whole circle; the reference uses a
   dark button with light text.

## 4. Files to modify

- `src/shared/Theme.luau` — cat scale, brighter cat palettes, UI accent colours.
- `src/server/CatFactory.luau` — shadow scaled to the footprint, clearer cat build.
- `src/server/BallFactory.luau` — larger, brighter rugby ball with seams.
- `src/server/ArenaBuilder.luau` — pitch/garden colours, fence, trees, flowers,
  lighting.
- `src/shared/Config.luau` + `src/client/CameraController.luau` — optional small
  camera tilt (default tested value) with aspect-aware fitting.
- `src/client/Hud.luau` — centred possession chip, brand lock-up, PASS restyle.
- `tests/spec_config.luau` — camera-fit expectation updated for the tilt formula
  (only if the tilt is kept).
- New: `VISUAL_REDESIGN_PLAN.md`, `VISUAL_PREVIEW_REPORT.md`,
  `docs/media/visual_redesign/*`.

## 5. Proposed improvements

1. **Pitch:** brighter two-tone greens with more contrast, brighter white
   markings, warmer base/shoulder colours.
2. **Fence:** taller, chunkier posts and rails in warm wood tones with a cap
   rail and darker footing.
3. **Garden:** richer greens and pinks, more cherry trees nearest the pitch,
   flower clusters along the pitch shoulder, larger canopy highlights.
4. **Lighting:** brighter daylight, slightly higher saturation and exposure.
5. **Cats:** footprint 4.6 → ~5.6 studs, higher-contrast palettes, shadow sized
   from the footprint.
6. **Ball:** ~9% larger, brighter leather, cream end bands, white side seams and
   laces, stronger glow so it stays visible in a crowd.
7. **Camera (tested):** small downward tilt (≈12°) so the fence, trees, goals
   and cats read as standing pixel objects like the reference, while the whole
   pitch still fits at 16:9, 21:9, 4:3 and 9:16. Revert to 0° if the composition
   is worse.
8. **HUD:** centre the possession chip, add a compact "BALL HUNT /
   CATCH • PASS • SCORE" lock-up with a paw mark, restyle PASS as deep navy with
   a lime ring and white text.

## 6. Risks

- A camera tilt can crop the field edges or let foreground trees overlap play;
  the fit math and a Studio screenshot check must prove otherwise.
- More parts (fence pickets/flowers) increase instance count; keep additions
  modest and measure build size.
- Bigger cats could hide the ball; the ball glow/seams and the BALL marker are
  there to compensate, and this is checked visually.
- HUD edits can regress mobile layout; the existing responsive `relayout()` and
  UIScale approach is preserved and checked at several viewport sizes.
- Gameplay must not change in Phase 1: no edits to `MatchSim`, `BotBrain`,
  movement speeds, steal/pass radii or match rules.

## 7. Acceptance criteria (Phase 1)

- Rojo build succeeds and the Lune suite passes (59+ checks).
- Studio Play Solo runs with no runtime errors.
- The pitch, fence, garden, cats, ball, goals and HUD are visibly closer to the
  references than the delivered `main` build.
- Whole pitch visible at 16:9 with no important element cut off.
- Genuine Studio screenshots saved in `docs/media/visual_redesign/` for: full
  field, Blue and Red cats, ball, scoreboard/HUD, overall environment.
- `VISUAL_PREVIEW_REPORT.md` written; `PROJECT_STATUS.md`, `WORK_LOG.md` and
  `HANDOFF.md` updated.
- **Stop** for owner approval before Phase 2.

## 8. Task estimate

| # | Task | Est. |
| --- | --- | --- |
| 1 | Audit + this plan | done |
| 2 | Pitch, fence, garden and lighting pass | 1–2 h |
| 3 | Cat and ball pass | 0.5–1 h |
| 4 | Camera tilt experiment + fit math | 0.5–1 h |
| 5 | HUD brand/PASS pass | 1 h |
| 6 | Build + automated tests | 0.5 h |
| 7 | Studio screenshots | 1 h |
| 8 | Preview report + documentation | 0.5–1 h |
