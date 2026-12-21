# 0007: Skeletal Animation Pipeline via Packed CC0 Rig and Manual Beat Seek

Status: accepted

DumbMartial drives Fighter motion with a real **65-bone humanoid `Skeleton3D` (`assets/characters/fighter_rig.glb`)** and **`AnimationPlayer`** set to `ANIMATION_CALLBACK_MODE_PROCESS_MANUAL`, scrubbing clip timestamps directly against **Beat** ticks (`DecisionWindow` `0..1` and `Execution` `1..45`). The `.glb` asset is assembled reproducibly by `tools/pack-animations.py` in headless Blender from CC0 **Quaternius Universal Animation Library (UAL1 & UAL2)** plus Blender-authored combat clips (`Low_Sweep`, `Sidestep_Left`, `Sidestep_Right`), with horizontal root/pelvis drift clamped so `beat.gd` remains the sole authority for Arena `X/Z` positioning.

## Considered Options

- **Procedural primitive bone math in GDScript**: Rejected beyond initial whitebox because real skeletal clips deliver anatomical weight, silhouette clarity, and drop-in compatibility with Mixamo / `SkeletonProfileHumanoid` retargeting.
- **Unclamped root-motion clips driving world position**: Rejected because glTF animation root drift would desynchronize visual meshes from `Area3D` Hurtboxes and `beat.gd` spatial resolution.

## Consequences

- `main.gd` and `beat.gd` remain unchanged across visual rig upgrades; swapping in Mixamo or custom Blender animations only requires updating `tools/pack-animations.py` and `fighter.gd`'s clip timing map.
- Every strike Move maps its active contact tick (`18` for `Straight Jab`, `26` for `Low Sweep`) directly to the clip's peak extension timestamp.
