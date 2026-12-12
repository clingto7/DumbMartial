# 0006: Shared Beat Resolution Across Simulation and Runtime

Status: accepted

## Context

T2 needs deterministic spatial tests without a live scene. T3 needs real 3D contact during animation. Separate combat rules would allow tests to pass while the playable scene produces different outcomes.

## Decision

Use one deterministic Beat resolver with two sources of spatial evidence. Headless simulation derives contact from scripted movement, reach and attack corridors. Live execution uses actual Area3D Hitbox/Hurtbox overlap during active animation windows. A simulated prediction cannot override live overlap.

Both sources identify the attacking Fighter, target, Move and physics tick for each contact. The shared resolver applies [contact ordering, Posture and Guard rules](0005-whitebox-contact-posture-and-guard.md), opposed Checks, Aftermath Tiers and HP changes. A spatial miss consumes no Check roll. Animation and the HUD present the resulting outcome.

## Consequences

With the same starting state, Moves, contact history and RNG seed, both paths must yield the same combat outcome. Seam 1 tests rules and simulated reach. Seam 2 independently verifies actual overlap and evasion, including Depth Sidestep against Straight Jab, before comparing outcomes.
