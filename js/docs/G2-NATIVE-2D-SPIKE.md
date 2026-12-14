# G2 — Native Canvas 2D runtime spike

## Purpose
Provide an isolated, independently buildable entry point for the approved native 2D architecture while preserving the existing default renderer and gameplay simulation.

## Added
- `native2d.html` and `src/main-2d.js`: dedicated runtime entry.
- `vite.native2d.config.js`: build-only aliases replace the legacy Three.js model, scene and helper modules.
- `src/models2d.js`: compatibility contract with no model baking and no GPU dependency.
- `src/render3d2d.js`: no-op scene adapter; Canvas 2D remains the only gameplay renderer.
- `src/tre2d.js`: inert compatibility shim for the legacy Hangar module.

## Scope and known limitations
This is an architectural isolation milestone, not a visual-completion claim. The existing Canvas 2D drawing paths are reused for aircraft, enemies, terrain, projectiles, HUD and effects. The legacy 3D Hangar preview is deliberately unavailable in this isolated build until its aircraft inspection view is migrated to a proper 2D asset pipeline (G3). The current gameplay fallback aircraft are procedural silhouettes and do not yet meet the final art-bible quality bar.

The default production entry remains unchanged. No simulation, combat, campaign, scoring, account or save logic was intentionally rewritten. The Three.js renderer remains available to the legacy entry only.

## Verification required before G2 can pass
- Dedicated native build succeeds.
- Build graph guard proves no Three.js, WebGL scene, or 3D landscape module is included.
- Browser test confirms the native page boots and completes menu, campaign, launch, pause/resume and game-over flows with WebGL unavailable.
- Inspect screenshots for layout regressions and confirm all 2D gameplay layers remain visible.
- Confirm existing default entry and G0 tests remain green.

## Gate state
**G2 IN PROGRESS — architecture spike committed; visual parity and browser verification pending.**
