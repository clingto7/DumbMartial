# DumbMartial — Whitebox Design Brief

## 1. Vision & Benchmark

- **Target craft**: Mid-to-long-term indie game with distinct mechanical and sensory identity (tonal benchmarks: *Animal Well*, *Skate Story*, *Inscryption*). Mechanics-first; worldbuilding and narrative are intentionally deferred until the core combat loop is proven fun.
- **Core fantasy**: A roguelike martial arts fighter that fuses **tabletop-RPG skill/dice tension** (inspired by *Disco Elysium*) with **real-time 3D martial arts clash spectacle** via brief slow-motion **Decision Windows**.

## 2. Settled Design Pillars (from Discussion + 3-Model Brainstorm)

| Dimension | Settled Direction | Reference ADR |
| --- | --- | --- |
| **Engine & Budget** | Godot 4.7.2 + zero-budget local open-source stack | [ADR-0001](../adr/0001-godot-4-7-and-zero-budget-open-source-toolchain.md) |
| **Space & Visual Target** | 2.5D depth Arena; 3D-pixel-pseudo-2D target (native crisp resolution during Whitebox) | [ADR-0002](../adr/0002-2-5d-depth-arena-with-3d-to-pixel-rendering.md) |
| **Pacing & Resolution** | Timed slow-motion Decision Window; spatial-first Hitbox/Hurtbox + Check aftermath; Posture preserved across Beats; no combos in Whitebox v1 | [ADR-0003](../adr/0003-timed-slow-motion-beats-with-spatial-first-dice-checks.md) |
| **Motion Execution** | Keyframed/animation-driven Moves + explicit Hitbox/Hurtbox; ragdoll reserved for KO/knockback tails | [ADR-0004](../adr/0004-animation-driven-combat-with-ragdoll-tail.md) |
| **Whitebox Fighting Style** | Pure unarmed hand-to-hand martial arts (punches, kicks/sweeps, guard, depth sidestep) | — |

## 3. Multi-Agent Brainstorm Synthesis (Codex / CodeBuddy / Reasonix)

- **The Single Falsifiable Whitebox Hypothesis**:
  > With zero art and zero audio (using only geometric 3D mannequins on a 2.5D Arena), a playtester can read the opponent's Telegraph, commit to a Move inside the timed slow-motion Decision Window, understand *why* the Beat produced its physical outcome, attribute it to their choice + Check, and want to play another fight.
- **Top 3 Must-Do in Whitebox**:
  1. 1v1 geometric 3D mannequins in a 2.5D Arena with 3 preserved Postures (`Stable`, `Forward/Committed`, `Off-Balance`) and a small flat pool of unarmed Moves.
  2. Tight Beat loop: read Telegraph → timed slow-motion Decision Window → spatial Hitbox/Hurtbox + Check resolution (≤2.5s execution) → preserve Posture → next opening, backed by a single-screen causal combat log.
  3. Spatial-first resolution where Checks modify *contact quality & Posture aftermath* rather than turning point-blank strikes into empty whiffs.
- **Top 2 Must-Cut in Whitebox**:
  1. Deep skill trees, multi-weapon classes, combo chaining, multiple enemy archetypes, narrative framing, and meta-progression.
  2. Early low-res `320×180` pixelization shaders and full ragdoll physics during initial readability validation.

## 4. Initial Whitebox MVP Scope

- **Scene**: 1 flat 2.5D Arena + camera framing both Fighters with clear depth cues (ground grid + cast shadows).
- **Fighters**: Player + 1 scripted AI opponent built from color-coded geometric limbs/capsules so Telegraph wind-ups and Hitbox/Hurtbox overlaps are unmistakable.
- **Postures (3)**: `Stable`, `Forward` (committed/exposed), `Off-Balance`.
- **Unarmed Moves (4–5)**: Straight Jab, Low Sweep, Guard/Parry, Depth Sidestep (left/right), Advance/Step-In.
- **Minimal HUD**: Move selector + countdown ring during Decision Window, live Check roll breakdown, HP/Posture bars, and a 1-line causal Beat log.

## 5. Open Micro-Decisions Before Day-1 Combat Coding

These 4 parameters do not block scaffolding the Godot project, and should be confirmed (or accepted at recommended defaults) before implementing the Beat state machine:

1. **Decision Window timeout behavior**: What happens when the slow-motion timer expires before input? *(Recommended: auto-commit to a hasty defensive brace with minor Posture penalty.)*
2. **Move availability**: Fixed 4–5 unarmed Moves always available vs. random 3-card draw per Beat? *(Recommended: fixed Move bar in Whitebox v1 to isolate spatial + Check attribution before layering deck RNG.)*
3. **Minimal Check formula**: Exact dice & attributes for Whitebox v1? *(Recommended: opposed `2d6 + Attribute` across two starter attributes—`Force` / `Agility`—mapping margin to Clean Hit / Clash / Graze / Parried Off-Balance.)*
4. **2.5D depth movement**: Discrete `Sidestep` Move committed inside the Decision Window vs. free real-time WASD movement between Decision Windows? *(Recommended: discrete `Sidestep` Move in Whitebox v1 so every Beat remains cleanly attributable.)*
