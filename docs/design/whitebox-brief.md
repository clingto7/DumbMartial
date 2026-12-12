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
| **Whitebox Fighting Style** | Pure unarmed hand-to-hand martial arts (jab, low sweep, guard, depth sidestep, step-in) | — |

## 3. Multi-Agent Brainstorm Synthesis (Codex / CodeBuddy / Reasonix)

- **The Single Falsifiable Whitebox Hypothesis**:
  > With zero art and zero audio (using only geometric 3D mannequins on a 2.5D Arena), a playtester can read the opponent's open-hand Telegraph, commit to a Move inside the timed slow-motion Decision Window, understand *why* the Beat produced its physical outcome, attribute it to their choice + Check, and want to play another fight.
- **Top 3 Must-Do in Whitebox**:
  1. 1v1 geometric 3D mannequins in an enclosed 2.5D Arena with 3 preserved Postures (`Stable`, `Forward`, `Off-Balance`) and a fixed pool of 5 unarmed Moves.
  2. Tight Beat loop: read open-hand Telegraph → timed slow-motion Decision Window → spatial Hitbox/Hurtbox + Check resolution → preserve Posture → next opening, backed by a single-screen causal Beat log.
  3. Spatial-first resolution where Checks modify *contact quality & Posture aftermath* rather than turning point-blank strikes into empty whiffs.
- **Top 2 Must-Cut in Whitebox**:
  1. Deep skill trees, multi-weapon classes, combo chaining, multiple enemy archetypes, narrative framing, and meta-progression.
  2. Early low-res `320×180` pixelization shaders and full ragdoll physics during initial readability validation.

## 4. Initial Whitebox MVP Scope

- **Scene**: 1 enclosed rectangular 2.5D Arena with ground grid, corner/wall boundaries, and camera framing both Fighters with clear depth cues.
- **Fighters**: Player + scripted AI opponents built from color-coded geometric limbs/capsules so Telegraph wind-ups and Hitbox/Hurtbox overlaps are unmistakable.
- **Postures (3)**: `Stable`, `Forward` (committed/exposed), `Off-Balance`.
- **Unarmed Moves (5)**: `Straight Jab`, `Low Sweep`, `Guard`, `Depth Sidestep` (left/right), `Step-In`.
- **Minimal HUD**: Countdown indicator + Move selector during Decision Window, Check roll breakdown, 100 HP & Posture bars, and a 1-line causal Beat log.

## 5. Locked Whitebox v1 Rules & Testing Seams

For simultaneous strikes, defensive Posture effects and timeout trade-offs, see [ADR-0005](../adr/0005-whitebox-contact-posture-and-guard.md). For the shared resolution contract between headless simulation and live 3D contact, see [ADR-0006](../adr/0006-shared-beat-resolution.md).

All initial design parameters are locked for Whitebox Prototype v1 implementation:

1. **Timed Decision Window & Timeout Fallback**: Each Beat slows time (e.g., ~1.5–2.0s real-time window at ~0.08× timescale) while the opponent's open-hand **Telegraph** is visible. If the timer expires without player input, the player automatically executes **Hasty Guard**, absorbing impact with a minor **Posture** penalty.
2. **Fixed Move Pool**: All 5 unarmed **Moves** (`Straight Jab`, `Low Sweep`, `Guard`, `Depth Sidestep` L/R, `Step-In`) are available every **Beat** in Whitebox v1 so spatial + **Check** attribution can be isolated before deck/card RNG is layered on.
3. **Spatial-First Check Formula**: Spatial reach and Hitbox/Hurtbox overlap are resolved first. On contact, an opposed **`2d6 + Force` or `2d6 + Agility`** **Check** margin maps to one of four **Aftermath Tiers**: `Guard Break`, `Clean Hit`, `Graze/Exchange`, or `Parried Off-Balance`.
4. **2.5D Arena Rules & Match Loop**: `Depth Sidestep` is a discrete **Move** chosen inside the **Decision Window**; Fighters automatically align facing at each **Beat** onset; the **Arena** has enclosed walls (no ring-out, creating corner pressure); both Fighters start at **100 HP** with instant `R` restart on KO.
5. **Minimal Roguelike Progression**: Winning Fight 1 presents a lightweight **3-pick upgrade** (boosting `Force`, `Agility`, or a Move modifier) and transitions into Fight 2 against a stronger/differently tuned opponent to verify build choices alter Beat outcomes.
6. **Agreed Testing Seams**:
   - **Seam 1 (Headless Deterministic Simulation)**: `GdUnit4` test suites driving Beat/Check resolution with fixed RNG seeds to verify spatial-first reach, `2d6 + Force/Agility` tiers, `Hasty Guard` timeout, Posture continuity, Arena clamping, and KO/upgrade state.
   - **Seam 2 (Live Runtime E2E)**: Godot 4.7.2 live scene execution (`GdUnit4 SceneRunner` + `godot-ai` MCP screenshots/input smoke verification) followed by a human 2-minute playtest for combat feel.

## 6. Whitebox v1 playtest build

Run `godot --path .` from the repository root with Godot 4.7.2. The main scene starts immediately. Choose a Move with the HUD or keys 1–6 in display order. Keys 4 and 5 select the two directions of Depth Sidestep. Press R at any time to reset the entire run.

The initial Decision Window lasts 1.8 real seconds at 0.08× speed. The log shows each die plus the net Force (F) or Agility (A) modifier, including Posture and Move adjustments. A simultaneous double KO ends the run without an upgrade. Winning Fight 1 offers +2 Force, +2 Agility or +4 to Low Sweep Checks. The larger specialist bonus rewards committing to one Move. Fight 2 starts both Fighters at 100 HP with fresh positions and Stable Posture so the upgrade can be evaluated independently of prior damage. These values are initial playtest settings.

Run `tools/test.sh` for headless checks and `tools/test.sh --display` for the same suite with the native renderer. Run `tools/check-scripts.sh` separately to verify tracked GDScript and UID coverage including both vendored plugins. Run the timed tests without competing editor imports or bulk script checks.

For the two-minute trial, try identifying the opponent's next Move from the pose alone. Let one window expire, evade a Straight Jab, and compare the log with the physical outcome. After choosing an upgrade, check whether you can explain its effect on a Check and whether you want another fight.
