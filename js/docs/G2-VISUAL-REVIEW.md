# G2 — Visual review and presentation gate

## Evidence reviewed
GitHub Actions run #86, commit `c1f93c8825f80ace50e61121ff88e0fc07afb929`, completed successfully.
- Main Vite build: PASS.
- Dedicated native Canvas 2D build: PASS.
- Forbidden-module graph guard: PASS.
- Playwright Chromium browser suite: PASS.
- Native page starts and plays with WebGL context creation blocked.
- Captured evidence: `aurora-native-2d-menu.png` and `aurora-native-2d-gameplay.png` in artifact `aurora-squadron-g0-browser-evidence`.

## Visual assessment — NOT ACCEPTABLE FOR USER PREVIEW
The automated checks establish bootability and renderer isolation, not art quality. The captured native 2D screenshots were inspected and do not meet the approved G1 art bible or the requested premium presentation bar. A follow-up code change adds a temporary Canvas 2D Hangar silhouette, pending the next browser run.

Observed defects:
1. Main-menu hero typography and account/header region collide at the tested viewport; the title composition is oversized and visually crowded.
2. The menu background reads as a small flat vector illustration, not a cinematic, materially credible aviation scene.
3. Gameplay terrain is procedural and repetitive; coastlines, foliage and sea lack the depth, material definition and environmental storytelling required.
4. Aircraft in the native fallback are tiny, pale procedural silhouettes with insufficient aircraft-specific shape language and markings.
5. The HUD's lower controls/text sit too close to the viewport edge and appear clipped in the captured composition.
6. The native Hangar initially had no aircraft when WebGL was disabled. A temporary authored Canvas 2D vector inspection silhouette has now been added, with distinct wing/boom profiles for the six current aircraft families; this is a functional bridge, not final production art.

## Required work before a user-facing visual preview
- Rework the menu composition at 360×640 logical size and verify responsive scaling at 390×844 and desktop widths; no overlapping text, clipped controls or unsafe-area collisions.
- Produce a coherent, art-directed 2D scene kit: historically grounded aircraft silhouettes/sprites, ocean/coast/island tiles, clouds, carrier/airfield details, terrain shading and atmospheric depth. Use licensed/provenance-tracked assets or authored originals.
- Replace generic white arrow-like aircraft fallbacks with distinct aircraft silhouettes, readable orientation, markings, engine/exhaust cues and damage states.
- Bring gameplay composition to a stable visual hierarchy: readable player/enemy aircraft, projectile scale, terrain contrast and restrained VFX.
- Validate the new native Hangar aircraft silhouettes in Chromium with WebGL blocked, then replace the temporary vector bridge with final G3 aircraft sprites and inspection assets; no blank aircraft stage and no hidden WebGL.
- Capture fresh menu, Hangar and active-combat screenshots on mobile and desktop. Inspect them manually against G1 art bible before calling the visual milestone ready.
- Keep gameplay simulation and existing G0 regression coverage intact.

## Release / preview policy
Do not present the current native build as a visual preview or release candidate. It is an engineering proof that the native entry boots and runs without WebGL. G2 remains **IN PROGRESS** until renderer parity and technical checks are met; G3 owns the art production, but G2 must provide a viable 2D asset contract and a non-degraded fallback.

## Gate state
**G2 IN PROGRESS — native runtime technical smoke test passed; visual acceptance explicitly failed and is carried as a blocking issue.**

## Follow-up verification — run #94
GitHub Actions push run #94 (`49379594753`), commit `fa05f60789994dbd0bd7b58387a8a53390f178ad`, completed SUCCESS:
- Main Vite build: PASS.
- Native Canvas 2D build: PASS.
- Forbidden 3D module graph guard: PASS.
- Playwright Chromium: PASS (workflow summary reports 6/6).
- Native entry runs with WebGL context creation blocked; Hangar, launch and pause/resume paths are covered.
- Evidence artifact: `16804710270` (9 screenshots).

Manual screenshot inspection:
- Hangar now shows a visible aircraft and pilot panel; the no-WebGL blank-stage defect is fixed functionally.
- The Hangar is still provisional stylized vector art, not final historically grounded aircraft production art.
- The main menu still uses a composition sized poorly for a small letterboxed game stage inside a wide desktop browser. This revealed that viewport media queries do not reliably reflect the actual game-stage dimensions.
- Active gameplay has a stronger ocean/island read than the menu, but aircraft remain too small/low-contrast and the bottom control labels are crowded against the stage edge.

## Responsive menu correction in progress
A stage-sized CSS container query has been added so the carrier menu scales against `#stage` itself rather than the outer browser viewport. The compact layout reduces header/account footprint, hero typography and vertical gaps, and hides nonessential footer metadata at narrow stage widths. This is a targeted layout correction, not a visual acceptance claim. It must be confirmed by a fresh CI screenshot before the issue can be closed.

## Updated gate state
**G2 IN PROGRESS.** Native renderer isolation and smoke coverage are verified; Hangar no longer blanks under no-WebGL. Visual acceptance remains blocked by provisional art, menu composition (new stage-container correction awaiting evidence), aircraft readability and lower HUD safe-area spacing.
## HUD bottom-safe-area correction in progress
The two special-weapon controls were anchored at `H-46`; their label and hint baselines extended to the logical canvas bottom and were visibly clipped in the captured 640px scene. Their shared `BTN` coordinates have been moved upward to `H-60`. Rendering and pointer hit-testing both consume this same constant, so the visual and interactive targets remain aligned. This is awaiting the next browser evidence run.
## Final G2 verification — run #102
GitHub Actions run #102 (ID 49498845481), commit 63133f38dc92378be8f1bc1dfbf12d73d74d07ed, completed SUCCESS across every job step:
- Main Vite build, native Canvas 2D build, forbidden-module graph guard: PASS.
- Playwright Chromium browser smoke suite: PASS.
- Both isolated preview servers and all browser evidence uploads: PASS.
- Artifacts: browser 16858737456; native build 16858294098; main build 16858897272.

Manual inspection of the nine screenshots:
- The stage-container responsive menu correction is confirmed: the narrow game stage now fits the header, hero copy, pilot card and three primary actions without the former crowding/overlap.
- Native Hangar displays the pilot panel, aircraft, stats and actions with WebGL unavailable. Its current aircraft remains a temporary vector bridge.
- Gameplay displays ocean/coast/island terrain, HUD, player aircraft, hostile units/projectiles and weapon controls. The controls are now lifted from the canvas edge and remain visible in the mobile-emulated capture.
- Mobile capture is an emulated viewport, not a physical-device test.

## Gate decision
**G2 SUPERATO.** The gate covers native renderer architecture and runtime isolation, not final asset production. The technical acceptance criteria and browser verification are complete. Remaining art-quality issues (aircraft identity/detail, pilot portraits, environment art, VFX polish) are explicitly transferred to G3 and remain blockers for the user-facing preview. Hardware/performance and real-hosting verification remain in G9/G10.

See G2-CLOSURE.md for the signed-off scope and G3-ASSET-PRODUCTION-START.md for the next gate.