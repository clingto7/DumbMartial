# 0001: Godot 4.7 and Zero-Budget Open-Source Toolchain

Status: accepted

We will build DumbMartial in **Godot 4.7.2** (GDScript primary) using exclusively zero-cost, local, open-source tooling: Godot's built-in adaptive audio (`AudioStreamInteractive` / `AudioStreamSynchronized` / `AudioStreamRandomizer`), Blender + Mixamo/UniRig for 3D character animation, GDShader/Material Maker for visuals, and `GdUnit4` for automated testing.

## Considered Options

- **Commercial engines / middleware (Unity, Unreal, FMOD, Wwise)**: Rejected due to licensing/royalty overhead and proprietary binary project formats that pair poorly with text-first AI-agent collaboration.
- **Paid generative SaaS MCPs (PixelLab, Retro Diffusion, ElevenLabs, Meshy)**: Rejected under our strict zero-extra-cost constraint.

## Consequences

- All gameplay logic, configs, and shaders live in plain-text files (`.gd`, `.tres`, `.gdshader`, `.md`), making Git diffs and coding-agent workflows clean.
- Visual and audio polish relies on custom shaders, Blender/Mixamo pipelines, and procedural/open-weight local tooling rather than turnkey paid APIs.
