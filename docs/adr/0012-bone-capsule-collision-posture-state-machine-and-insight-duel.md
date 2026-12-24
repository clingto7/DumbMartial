# 0012: Offline-Baked 3D Bone-Capsule Collision, 4-Axis Posture State Machine, Large Move Library, and Insight Neutral Mind-Games

Status: accepted

Supersedes flat 2D rectangle hitboxes (`ADR-0005`) and visual Motion Warping (`ADR-0011`) to deliver surgical, readable turn-based martial-arts mind-games:

1. **Offline-Baked 3D Bone-Capsule Collision (`capsule_solver.gd`, `tools/bake-capsules.gd`, `assets/moves/capsules.json`)**:
   - Every animation clip on `fighter_rig.glb` is sampled headlessly on the real 65-bone `Skeleton3D` into normalized root-relative 3D bone capsules covering 7 anatomical hurtbox zones (`head`, `torso_upper`, `torso_lower`, `arm_l`, `arm_r`, `leg_l`, `leg_r`) plus limb hitbox segments (`hand_l/r`, `elbow_l/r`, `foot_l/r`, `knee_l/r`).
   - `beat.gd` evaluates pure deterministic 3D segment-to-segment capsule intersection in world space. Geometry solely decides **hit vs miss + exact anatomical zone + forearm/shin guard interception** (no hardcoded `if move == SLIDE` hacks and zero Godot physics nondeterminism).
   - **Motion Warping is removed**: Honest distance, angle, and head-slip clearance are the core tactical currency.
   - **2d6 Check Boundary**: Once anatomical contact occurs, 2d6 checks (modified by anatomical vital bonuses such as Head/Liver `+2`) govern penetration and Aftermath Tier. Geometric evasions are 100% absolute misses.

2. **4-Axis Anatomical Posture State Machine (`beat.gd`)**:
   - Replaces the 3-string posture field with orthogonal physical axes that gate every legal Move:
     - **Support**: `TWO_FEET`, `SINGLE_LEG_L`, `SINGLE_LEG_R`, `CROUCHED`, `GROUNDED_BACK`, `GROUNDED_FACE` (mid-kick or checked enters `SINGLE_LEG`, where taking a low sweep triggers Knockdown; Structure 100 or Wall-Splat also triggers Grounded with 5 ground-only options).
     - **Stance**: `ORTHODOX` vs `SOUTHPAW` (governs lead vs rear hand/leg speed and power).
     - **Guard Zone**: `HIGH_SHELL`, `MID_BODY`, `LOW_CHECK`, `PARRY_L`, `PARRY_R`, `OPEN`.
     - **Balance / Structure**: Preserved momentum (`Stable`, `Forward`, `Off-Balance`, `structure 0..100`).

3. **50–60+ Fine-Grained Move Catalog & External Mocap Cache**:
   - Raw downloaded FBX/BVH files (Adobe Mixamo + KinemIQ/ACCAD CC BY 3.0/4.0) live outside Git at `/Users/m1zu/Downloads/dumbmartial-mocap/`.
   - `tools/retarget-mixamo.py` preserves existing clips, supports X-axis Left↔Right mirroring to double clip coverage cleanly, and packs 30Hz animations into `fighter_rig.glb` with full provenance in `assets/characters/ATTRIBUTION.md`.
   - 24–28 fundamental moves are open from Fight 1; 25–35 advanced style techniques unlock via roguelike post-fight drafts.

4. **Insight Neutral Duel & 5-Category Ink-Lantern Tactical HUD (`hud.gd`, `main.gd`, `arena.gd`)**:
   - **Committed Physical Fact**: When the opponent is mid-action or in hitstun, their exact frozen state is 100% visible for surgical counter-play.
   - **Neutral Mind-Game (Option A)**: When both fighters are `READY`, low Insight reveals 2–3 candidate intents and lets the player toggle "Assume Enemy Does X" in the 1.5x looping Ghost preview; passing the silent Insight read locks onto the true enemy move.
   - Keyboard-only 5-category posture-filtered HUD (`Q/E` categories, `1-6` / `←/→` moves, `Tab` opponent assumption toggle) with bold selected-card focus, anatomical counter readouts, and 3D crimson/cyan trajectory arcs + target rings.

## Consequences

- Head slips, body leans, forearm shells, leg checks, and ground scrambles work through genuine 3D anatomy rather than ad-hoc flags.
- Adding new moves or future UGC animations only requires retargeting/authoring a clip, running `tools/bake-capsules.gd`, and adding a `MoveCatalog` entry.
