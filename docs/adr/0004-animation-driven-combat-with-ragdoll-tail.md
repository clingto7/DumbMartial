# 0004: Animation-Driven Combat Execution with Ragdoll Tail

Status: accepted

Combat execution is driven primarily by **keyframed/prefab 3D animation clips paired with explicit Hitbox/Hurtbox volumes and Posture continuity**, reserving physics/ragdoll (`PhysicalBoneSimulator3D`) strictly for knockback, fall, or KO tails.

## Considered Options

- **Pure physics-joint / muscle-torque combat (like *Toribash*)**: Rejected because authoring readable martial arts poses, tuning deterministic AI opponents, and keeping outcomes consistent as a solo developer is prohibitively fragile.
- **Pure animation without physics tail**: Retained as acceptable for the initial whitebox; physical ragdoll tails can be attached later to high-impact knockouts without changing combat rules.

## Consequences

- Fighters rely on clean pose transitions and frame-accurate Hitbox/Hurtbox windows rather than emergent ragdoll collisions for hit detection.
- Whitebox geometric mannequins can validate timing, reach, and camera framing immediately before real skeletal animations are imported.
