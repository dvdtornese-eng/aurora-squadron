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
