# 0008: Relics, Full-Speed Replay, Procedural Audio, and Camera-Quad 3D Pixel Pass

Status: accepted

DumbMartial expands combat depth and presentation while keeping core simulation (`beat.gd`) deterministic and zero-budget:

1. **Rule-Bending Relics (`relics.gd`) & Reactive Dojo AI (`enemy_ai.gd`)**: Relics hook cleanly into `Beat` Checks, Posture carryover, and aftermath without altering RNG calls when unequipped. Fight 3–5 opponents (`IRON MASTER`, `SHADOW DANCER`, `GRAND CHAMPION`) use `enemy_ai.gd` with an isolated `ai_rng` so `beat.rng` determinism is never perturbed.
2. **Post-Fight Full-Speed Replay (`replay.gd`)**: Records Beat snapshots during live play and scrubs them continuously at `1.0×` without touching `Run` or `Beat` state.
3. **Zero-Asset Procedural Audio (`sfx.gd`)**: Synthesizes all `AudioStreamWAV` clips once into a static bank via a local deterministic LCG and pools fixed `AudioStreamPlayer`s (`0` orphans, headless no-op).
4. **Camera-Quad 3D Pixel Pass (`pixel_stage.gd` + `shaders/pixel_dojo.gdshader`)**: Attaches a toggleable (`[P]`) Forward+ spatial post-process quad (`640×360` snapping + Sobel depth/normal ink outlines + Bayer dither) directly to `arena.camera`, leaving `hud.gd` crisp at `1280×720` and physics in the root `World3D`.

## Consequences

- No external audio files or SubViewport physics splits are required; every presentation layer resets cleanly on `restart()` with zero orphan nodes.
- Fight 1–2 baseline behavior remains bit-identical for all earlier whitebox regression tests.
