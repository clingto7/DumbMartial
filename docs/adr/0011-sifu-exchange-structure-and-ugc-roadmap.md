# 0011: Sifu-Inspired Multi-Beat Exchanges, Structure Gauge, Procedural Hit-Reaction Layer, and UGC Move Direction

Status: accepted

To eliminate the stiff "punch once, stop, repeat" pacing of single-hit turn-based combat and prepare DumbMartial for future user-authored Moves:

1. **Multi-Beat Exchanges (`beat.gd`, `main.gd`)**: One player decision commits to a chained **2–3 beat Exchange** (setup, clash/deflection, and follow-through/payoff) rather than a single isolated swing. `beat.gd` remains the sole deterministic simulation source of truth.
2. **Explicit Structure Bar (`beat.gd`, `hud.gd`)**: Adds a continuous `structure` gauge (`0..100`) alongside discrete **Pip HP**. Guarding attacks absorbs HP loss but builds Structure; parries dump Structure onto the attacker; hitting `100` triggers **Structure Break** (`Off-Balance` + `+1` bonus Pip or wall pressure payoff).
3. **Motion Warping (`main.gd`)**: During each Exchange's windup, attacker and defender smoothly close small reach gaps along the facing axis so strikes visually connect instead of whiffing short by 0.2–0.4m.
4. **Directional Hit-Reaction Layer (`hit_reaction_modifier.gd`)**: A Godot 4.7 `SkeletonModifier3D` subclass overriding `_process_modification_with_delta()` applies directional spring-damped torso/neck/head impulses derived from the real incoming strike vector, layered cleanly *after* `AnimationPlayer` poses with zero full-body ragdoll jitter.
5. **UGC Move & Character Roadmap**: Built-in Moves and future community/player-created Moves (starting with a keyframe puppet editor and later optional video-to-mocap import) share the same declarative pose/timing/property schema so custom martial arts plug straight into the Exchange sequencer and Check engine.

## Considered Options

- **Full-time Active Ragdoll (`PhysicalBoneSimulator3D` on all 65 bones)**: Rejected due to instability, mushy feel, and tuning cost under zero-budget solo/indie constraints.
- **RL / Neural motion policies (DeepMimic, AMP, MaskedMimic, InterMimic)**: Rejected as infeasible without large-scale CUDA training pipelines and cleaned mocap corpora.
- **Staying strictly single-hit per turn**: Rejected because playtests showed it fails to convey martial-arts momentum and weight.

## Consequences

- Every Exchange reads as a fluid, weighty martial-arts sequence even with a compact clip library.
- Adding Mixamo FBX clips or user-authored keyframe Moves later only adds clip entries and schema rows without changing combat resolution.
