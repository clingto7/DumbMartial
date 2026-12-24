# DumbMartial Combat

The tactical slow-motion unarmed martial arts combat loop and roguelike run domain of DumbMartial.

## Language

**Beat（拍）**:
A single tactical combat exchange consisting of a timed Decision Window, Check resolution, and real-time physical execution until the next actionable opening.
_Avoid_: Turn, round, frame

**Decision Window（决策慢镜窗）**:
A brief, time-limited slow-motion interval in which the player reads the opponent's Telegraph and commits to a Move before time resumes.
_Avoid_: Full pause, bullet-time freeze, planning phase

**Move（招式）**:
A discrete unarmed martial arts action (e.g., jab, sweep, guard, sidestep, step-in) executed by a Fighter, carrying spatial reach, timing, and physical aftermath.
_Avoid_: Card, skill, combo

**Posture（姿态）**:
A Fighter's preserved physical state of balance, facing, and momentum carried across Beats (such as Stable, Forward/Committed, or Off-Balance), governing openings and risk.
_Avoid_: Idle reset, stance buff, status effect

**Check（检定）**:
A tabletop-style dice roll modified by a Fighter's attributes that resolves the execution quality and contact outcome of a Move once spatial reach is determined.
_Avoid_: Hit chance, pure RNG roll, accuracy check

**Telegraph（起手意图）**:
The open-hand, readable visual wind-up and spatial commitment signaling an opponent's incoming Move prior to and during the Decision Window.
_Avoid_: Hidden intent, intent icon, enemy plan

**Arena（擂台）**:
The enclosed rectangular 2.5D combat space with both lateral and depth axes (no ring-out), where distance, sidestepping, wall pressure, and automatic Beat-onset facing alignment govern Move reach.
_Avoid_: 2D lane, map, level

**Force（力道）**:
Fighter attribute governing strike impact and guard-breaking power in Checks.
_Avoid_: Strength, ATK, damage stat

**Agility（身法）**:
Fighter attribute governing evasive timing, sidestep precision, and balance recovery in Checks.
_Avoid_: Dexterity, speed, dodge stat

**Hasty Guard（仓促抱架）**:
Automatic defensive fallback Move executed when a Decision Window expires before player input, absorbing impact at the cost of Posture loss.
_Avoid_: Idle timeout, skipped turn, auto-block

**Aftermath Tier（接触后果档位）**:
One of four discrete physical outcomes resolved by a Check once spatial contact occurs: Guard Break（大胜破防）, Clean Hit（正常命中）, Graze/Exchange（擦伤换势）, or Parried Off-Balance（被架开失衡）.
_Avoid_: Crit tier, damage multiplier, hit grade

**Whitebox Prototype（白盒原型）**:
A zero-art, zero-audio playable build using geometric mannequins to verify whether Beat decisions and Check outcomes feel readable, attributable, and fun.
_Avoid_: Vertical slice, Game Jam demo

**Move Deck（招式牌库）**:
A Fighter's owned pool of combat Moves cycled through draw and discard piles across Beats to generate tactical hand choices each Decision Window.
_Avoid_: Hand limit, skill tree, loadout preset

**High/Low Duck（下潜闪避）**:
Physical height evasion in which a low crouched Move passes underneath high linear strikes without triggering contact or consuming a Check.
_Avoid_: Invulnerability frame, dodge stat

**Relic（遗物）**:
A run-scoped passive rule-bender modifying Check dice, Posture behavior, Arena wall pressure, or Guard payoffs to create distinct combat archetypes.
_Avoid_: Stat boost, trinket, equipment

**Full-Speed Replay（连续回放）**:
Continuous `1.0×` playback stitching every Beat of a finished duel back-to-back without Decision Window slow-motion pauses.
_Avoid_: Highlight reel, cutscene, video export

**Stage Theme（道场主题）**:
A Fight-indexed visual preset controlling dojo lighting, fog, architectural prop groups, lantern glow, and pixel-pass color grading across the 5-stage ladder.
_Avoid_: Biome, map skin, level pack

**Exchange（多拍交锋）**:
A single player-committed combat sequence executing 2–3 chained martial-arts moments (setup, deflection or clash, and payoff) before freezing again for the next decision.
_Avoid_: Cutscene, combo macro, single-hit turn

**Structure（架势条）**:
A continuous pressure gauge carried alongside Pip HP; blocked hits, grazes, and parries fill or drain Structure until it breaks, exposing the Fighter to a stagger, wall-splat, or finisher window.
_Avoid_: Stamina bar, mana, block HP

**Custom Move（自创招式）**:
A user-authored martial-arts Move defined with keyframed poses and combat properties (height, reach, timing, Structure impact), intended to plug cleanly into the same Exchange and Check loop as built-in Moves.
_Avoid_: Mod script, cosmetic skin

**Bone-Capsule Collision（骨骼胶囊碰撞）**:
Deterministic 3D segment-to-segment intersection between offline-baked limb hitboxes, anatomical hurtbox zones (head, upper torso, liver/lower torso, arms, legs), and active forearm/shin guard shields.
_Avoid_: Bounding box, ragdoll collision, magnetism

**Support State（支撑态）**:
The Fighter's physical contact with the dojo floor (`TWO_FEET`, `SINGLE_LEG_L/R`, `CROUCHED`, `GROUNDED_BACK/FACE`) that gates which strikes, evasions, guards, or ground recoveries are physically legal.
_Avoid_: Stun flag, status buff

**Insight Read（洞察读招）**:
The neutral-stance mental read governed by `Insight`: low Insight reveals 2–3 plausible enemy candidate Moves (allowing "Assume Enemy Does X" Ghost previews), while a successful Insight Read locks onto the opponent's exact intent.
_Avoid_: Omniscient telegraph, hidden RNG

**Threat Arc（威胁轨迹弧）**:
A 3D visual trajectory ribbon rendered during the Decision Window showing the predicted limb path of an incoming strike and either its anatomical impact target or geometric evasion clearance.
_Avoid_: Ground rectangle, danger cone
