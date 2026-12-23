# 0010: Freeze-Frame Turn-Based Combat, Explicit 2d6 Dice Roll, and Result-Bound Choreography

Status: accepted
Supersedes (in part): [ADR-0003](0003-timed-slow-motion-beats-with-spatial-first-dice-checks.md)

Based on playtest feedback, DumbMartial transitions from timed `1.8s` slow-motion + dual `Area3D` collision to a cleaner **YOMI Hustle × Disco Elysium** loop:

1. **True Freeze-Frame Decision Window**: Removes the `1.8s` countdown timer and `Hasty Guard` panic penalty. Combat freezes cleanly on each Beat while the player freely orbits the captured camera (`MOUSE_MODE_CAPTURED`, `3×` sensitivity), previews Move landing points via a 3D **Ghost Preview**, and reads exact `2d6` Check odds (`DC`, attribute, `%`).
2. **Discrete Pip HP & 4 Attributes**: Replaces `100 HP` with readable discrete **Pip HP** (`6` for Player, `3–8` across opponents). Expands attributes to **Force** (heavy power/DC), **Agility** (evasion/defense/DC), **Insight** (guard/counter/DC), and **Grit** (extra pip at ≥4 + once-per-fight poise against Guard Break).
3. **Explicit Disco-Elysium 2d6 Execution Check & Animated Dice Widget**: Committing a Move triggers a visible, tumbling 2d6 dice animation (`CRITICAL` nat 12, `PASS`, `PARTIAL`, `FUMBLE` nat 2 / `<= DC-3`). Fumbles produce physical comedy (stumbling Off-Balance, or flipping into a drunken surge with `Drunken Stance`).
4. **Single-Truth Resolution + Result-Bound Choreography**: Removes live `Area3D` collision boxes. `beat.simulate_beat()` resolves the entire Beat deterministically first, returning an `outcome_code` (`KO`, `GUARD_BREAK`, `CLEAN_HIT`, `PARRIED`, `DUCK_COUNTER`, `TRADE`, `GRAZE`, `FUMBLE`, `WHIFF`, `NEUTRAL`), which drives per-outcome camera cuts, FOV kicks, hitstop, sparks, and shockwaves before freezing for the next Beat.

## Consequences

- Zero split-brain between simulation math and rendered collisions.
- Every Beat delivers clear dramatic anticipation (odds → animated dice slam → result-bound clash → freeze).
- Post-fight `Full-Speed Replay` stitches recorded choreography cleanly into a continuous `1.0×` fight sequence.
