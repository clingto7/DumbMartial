# 0005: Contact Order, Posture and Guard in Whitebox v1

Status: accepted

## Context

[ADR-0003](0003-timed-slow-motion-beats-with-spatial-first-dice-checks.md) establishes spatial contact before a Check. Whitebox v1 also needs consistent rules when both Fighters attack, when a Beat ends in a vulnerable Posture, and when the Decision Window expires.

## Decisions

1. Resolve attacks in order of actual contact. If both Fighters make valid contact on the same physics tick, allow both strikes to land. Evaluate both contacts against the state before either outcome is applied. Player identity and callback order grant no priority.
2. Carry Posture into the next Beat. Stable is the baseline. Forward represents commitment to an attack and exposes the Fighter defensively. Off-Balance puts the Fighter at a defensive disadvantage. All five Moves remain available in every Posture.
3. Choosing Guard gives more reliable protection and a better opportunity to counter than timing out. Hasty Guard automatically mitigates incoming impact on timeout and incurs a minor Posture penalty. A deliberate Guard should remain preferable to waiting out the Decision Window.

## Consequences

Test simultaneous contact with the Fighters reversed, carry each Posture through the next Decision Window, and compare Guard with Hasty Guard under identical incoming contact and dice. Numerical modifiers and damage values remain tuning parameters.
