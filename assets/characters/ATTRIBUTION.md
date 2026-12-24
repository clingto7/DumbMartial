# Character & Animation Assets Attribution

- `fighter_rig.glb` combines the humanoid mannequin rig and curated combat clips from **Quaternius Universal Animation Library (UAL1 & UAL2 Standard)**, licensed under **CC0 1.0 Universal (Public Domain)**:
  - Source: https://quaternius.com/packs/universalanimationlibrary.html
- Additional combat clips (`Low_Sweep`, `Sidestep_Left`, `Sidestep_Right`) were authored directly on the same CC0 humanoid armature in Blender via `tools/pack-animations.py` (project license).
- Martial-arts motion-capture clips (`Mixamo_*`, 43 retargeted and X-axis mirrored clips covering boxing, Muay Thai, MMA kicks, knees, sweeps, head slips, ducking, blocks, parries, knockdown, technical stand-up, and kip-up) were retargeted from **Adobe Mixamo** via `tools/retarget-mixamo.py` using `tools/mocap_manifest.json` (free commercial license for embedded game projects; raw FBX source files kept outside repository in `/Users/m1zu/Downloads/dumbmartial-mocap/`).
