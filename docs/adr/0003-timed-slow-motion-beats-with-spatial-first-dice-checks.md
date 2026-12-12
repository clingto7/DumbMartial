# 0003: Timed Slow-Motion Beats with Spatial-First Dice Checks

Status: accepted

Each combat **Beat** opens a **brief, time-limited slow-motion Decision Window** (rather than an unlimited full pause), resolves **spatial reach first** via real 3D Hitbox/Hurtbox collision, and applies tabletop-style **Checks** (dice + Fighter attributes) to determine contact quality and physical aftermath (clean hit, clash, graze, or parry/off-balance) while **preserving Posture across Beats**. Combo chaining is explicitly deferred out of the initial Whitebox Prototype.

## Considered Options

- **Unlimited full pause (like *YOMI Hustle*)**: Rejected because the lack of time pressure softens real-time fighting tension.
- **Dice-decides-hit-or-miss before spatial contact**: Rejected because missing at point-blank range due to RNG breaks combat intuition and makes spatial positioning meaningless.
- **Resetting Fighters to neutral Idle after every Beat**: Rejected because it erases the tactical continuity of weight, facing, and momentum.

## Consequences

- A low Check roll never erases the Move animation; it produces a readable physical consequence (e.g., parried forward into an off-balance Posture).
- Whitebox testing must tune Decision Window duration and slow-motion timescale so players feel urgency without losing readability.
- Combo systems will be layered only after single-Beat choice → Check → aftermath attribution is proven fun.
