# 0009: Ink-Lantern Dojo Art Direction and Default-On Pixel Pass

Status: accepted
Supersedes (in part): [ADR-0002](0002-2-5d-depth-arena-with-3d-to-pixel-rendering.md) (default pixel pass state)

DumbMartial establishes its cohesive **3D-pixel-pseudo-2D "Ink-Lantern Dojo"** visual identity using 100% procedural, zero-budget Godot 4.7 rendering layers:

1. **Built-in Toon + Rim Materials (`fighter.gd`, `stage_art.gd`)**: All fighters, martial-arts accessories (hand wraps, headband tails, waist sash ends), and dojo architecture use `StandardMaterial3D` with `DIFFUSE_TOON`, `SPECULAR_DISABLED`, `roughness = 1.0`, and rim lighting (`rim = 0.55`) configured once in `_ready()`. Theme and profile switches mutate colors only, avoiding mid-fight shader variant recompilation.
2. **Five Procedural Stage Themes (`stage_art.gd`, `arena.gd`)**: Each Fight (`0..4`: `TRAINING HALL`, `STONE COURTYARD · DUSK`, `EMBER FORGE`, `MOONLIT BAMBOO`, `SUMMIT TEMPLE · NIGHT`) recolors shared plank floor, tatami mat, shoji screens, scrolls, hanging lanterns (`OmniLight3D`, no shadows), atmospheric fog, and directional key/rim lighting, while toggling pre-built architectural groups (`braziers`, `bamboo`, `gold_trim`).
3. **Default-On Graded Pixel Pass (`pixel_stage.gd`, `shaders/pixel_dojo.gdshader`)**: Updates ADR-0002 by enabling the camera-attached `640×360` pixelization + Sobel outline + Bayer dither pass by default (`[P]` toggles back to crisp native 3D). Adds per-stage `outline_color`, `grade_shadow`, and `grade_light` uniforms prior to 20-level color quantization.
4. **Transparent Overlay Compatibility (`RENDER_PRIORITY_MIN`) & Opaque Pixelized VFX (`vfx.gd`)**: Setting `_mat.render_priority = Material.RENDER_PRIORITY_MIN` ensures the post-process quad renders before alpha combat overlays (telegraph danger corridors, posture rings, contact shadows, dust puffs, shockwaves) so spatial readability is preserved. Opaque unshaded strike trails and pooled hit sparks render into the opaque pass and are crisply pixelized and outlined.
5. **No Post-Pixel Glow (`glow_enabled = false`)**: Environment bloom is deliberately disabled because Forward+ glow runs after the spatial quad and blurs crisp pixel edges; lantern warmth is delivered via emissive albedo, `OmniLight3D`, and palette grading instead.

## Considered Options

- **External art packs / paid assets**: Rejected per ADR-0001 (strict zero-budget local open-source toolchain).
- **Splitting 3D rendering into a low-res `SubViewport`**: Rejected because duplicating worlds/cameras complicates physics/unprojection and breaks simple camera-quad toggling (`ADR-0008`).
- **Custom spatial toon `.gdshader` on every mesh**: Rejected because `StandardMaterial3D`'s built-in `DIFFUSE_TOON` + `rim_enabled` preserves direct `albedo_color` updates, shadow reception, and zero shader-maintenance overhead.
- **Enabling Environment Glow/Bloom**: Rejected because post-quad bloom smears the `640×360` pixel grid and washes out 1px ink outlines.

## Consequences

- Players immediately see the stylized 3D-pixel dojo aesthetic on launch while retaining `[P]` to inspect crisp 3D geometry.
- Zero runtime node or material allocations during combat or theme swaps, preserving deterministic `beat.rng` and tight Decision Window frame timing across headless and `--display` runs.
