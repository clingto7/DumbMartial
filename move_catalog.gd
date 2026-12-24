extends RefCounted
## Single source of truth for DumbMartial's fine-grained martial-arts move catalog,
## 4-axis posture legality, anatomical capsule metadata, and base vs roguelike-draft tiers.

const CATEGORIES := ["PUNCH", "KICK", "EVADE", "GUARD", "FOOTWORK"]
const GROUND_CATEGORY := "GROUND"

const SUPPORT_STANDING := ["TWO_FEET", "CROUCHED", "SINGLE_LEG_L", "SINGLE_LEG_R"]
const SUPPORT_BALANCED := ["TWO_FEET", "CROUCHED"]
const SUPPORT_GROUNDED := ["GROUNDED_BACK", "GROUNDED_FACE"]

# Core & expanded move definitions (Stage 1: 28 anatomically distinct moves; Stage 2 expands to 55-60+)
const CATALOG := {
	# === PUNCH / ELBOW ===
	"Straight Jab": {
		"short": "JAB L", "category": "PUNCH", "tier": "BASE",
		"clip": "Punch_Jab", "windup": 0.11, "contact": 0.24, "end": 0.66,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 18, "active_end": 21, "iasa": 27, "total": 34,
		"force_mod": 0, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.42, 0.0],
		"tag": "HIGH · LEFT · 18F",
	},
	"Heavy Cross": {
		"short": "CROSS R", "category": "PUNCH", "tier": "BASE",
		"clip": "Punch_Cross", "windup": 0.14, "contact": 0.375, "end": 0.95,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 22, "active_end": 25, "iasa": 33, "total": 40,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "HIGH · RIGHT · BREAK",
	},
	"Wide Hook": {
		"short": "HOOK R", "category": "PUNCH", "tier": "BASE",
		"clip": "Melee_Hook", "windup": 0.14, "contact": 0.286, "end": 0.458,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 21, "active_end": 24, "iasa": 31, "total": 38,
		"force_mod": 1, "risky": true, "stat": "insight", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.38, 0.08],
		"tag": "WIDE · ANTI-STEP",
	},
	"Liver Hook L": {
		"short": "LIVER L", "category": "PUNCH", "tier": "BASE",
		"clip": "Punch_Jab", "windup": 0.10, "contact": 0.25, "end": 0.66,
		"limb": "hand_l", "zone": "MID", "side": "L",
		"active_start": 17, "active_end": 21, "iasa": 28, "total": 35,
		"force_mod": 2, "risky": false, "stat": "force", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.40, -0.10],
		"posture_mod": {"drop_y": 0.34, "body_shift": Vector3(-0.14, 0.0, 0.0)},
		"tag": "BODY · LIVER · DUCKS",
	},
	"Uppercut R": {
		"short": "UPPER R", "category": "PUNCH", "tier": "BASE",
		"clip": "Punch_Cross", "windup": 0.12, "contact": 0.36, "end": 0.90,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 18, "active_end": 22, "iasa": 31, "total": 38,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.42, 0.04],
		"posture_mod": {"drop_y": 0.24},
		"tag": "CHIN · PIERCES CROUCH",
	},
	"Elbow Strike": {
		"short": "ELBOW R", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Elbow", "windup": 0.20, "contact": 0.56, "end": 1.12,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 16, "active_end": 19, "iasa": 25, "total": 31,
		"force_mod": 1, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.76, 0.0],
		"tag": "CLOSE · FAST 16F",
	},
	"Flurry Combo": {
		"short": "FLURRY", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_PunchCombo", "windup": 0.18, "contact": 0.72, "end": 1.46,
		"limb": "hand_l", "zone": "HIGH", "side": "C",
		"active_start": 19, "active_end": 23, "iasa": 29, "total": 35,
		"force_mod": 1, "risky": true, "stat": "insight", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.42, 0.0],
		"tag": "MULTI-HIT · PRESSURE",
	},
	"Shoulder Rush": {
		"short": "RUSH", "category": "PUNCH", "tier": "STYLE",
		"clip": "Shield_Dash", "windup": 0.22, "contact": 0.56, "end": 1.08,
		"limb": "hand_l", "zone": "MID", "side": "C",
		"active_start": 20, "active_end": 23, "iasa": 30, "total": 36,
		"force_mod": 1, "risky": true, "stat": "force", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "MID_BODY", "step": [0.85, 0.0],
		"tag": "GAP CLOSER · BODY",
	},

	# === KICK / KNEE ===
	"Low Sweep": {
		"short": "SWEEP R", "category": "KICK", "tier": "BASE",
		"clip": "Low_Sweep", "windup": 0.0, "contact": 0.46, "end": 1.0,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 26, "active_end": 29, "iasa": 35, "total": 42,
		"force_mod": 0, "risky": true, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.48, 0.0],
		"tag": "LOW · TRIPS 1-LEG",
	},
	"Roundhouse Kick": {
		"short": "ROUND R", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_Roundhouse", "windup": 0.36, "contact": 0.86, "end": 1.62,
		"limb": "foot_r", "zone": "HIGH", "side": "R",
		"active_start": 25, "active_end": 28, "iasa": 35, "total": 42,
		"force_mod": 2, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.44, 0.0],
		"tag": "HIGH · 1-LEG · +2F",
	},
	"Low Slide": {
		"short": "SLIDE", "category": "KICK", "tier": "STYLE",
		"clip": "Slide_Start", "windup": 0.18, "contact": 0.48, "end": 0.833,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 24, "active_end": 27, "iasa": 33, "total": 39,
		"force_mod": 0, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.78, 0.0],
		"posture_mod": {"drop_y": 0.56},
		"tag": "DUCKS HIGH · LOW HIT",
	},
	"Front Teep": {
		"short": "TEEP L", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_Roundhouse", "windup": 0.24, "contact": 0.68, "end": 1.32,
		"limb": "foot_l", "zone": "MID", "side": "L",
		"active_start": 17, "active_end": 21, "iasa": 29, "total": 35,
		"force_mod": 1, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.35, 0.0],
		"tag": "MID · PUSH KICK",
	},

	# === EVADE / SLIP (Anatomical Geometry Evasion!) ===
	"Slip Left": {
		"short": "SLIP L", "category": "EVADE", "tier": "BASE",
		"clip": "Crouch_Idle", "windup": 0.05, "contact": 0.30, "end": 0.60,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.16, -0.34],
		"posture_mod": {"head_shift": Vector3(-0.34, -0.26, -0.06), "body_shift": Vector3(-0.22, 0.0, 0.0), "drop_y": 0.24},
		"tag": "EVADE HEAD-R · +ADV",
	},
	"Slip Right": {
		"short": "SLIP R", "category": "EVADE", "tier": "BASE",
		"clip": "Crouch_Idle", "windup": 0.05, "contact": 0.30, "end": 0.60,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.16, 0.34],
		"posture_mod": {"head_shift": Vector3(0.34, -0.26, -0.06), "body_shift": Vector3(0.22, 0.0, 0.0), "drop_y": 0.24},
		"tag": "EVADE HEAD-L · +ADV",
	},
	"Bob & Weave": {
		"short": "DUCK", "category": "EVADE", "tier": "BASE",
		"clip": "Crouch_Idle", "windup": 0.08, "contact": 0.40, "end": 0.70,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 17, "total": 23,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.22, 0.0],
		"posture_mod": {"drop_y": 0.62, "head_shift": Vector3(0.0, -0.18, -0.08)},
		"tag": "DUCKS ALL HIGH · CROUCH",
	},
	"Pull-Back Lean": {
		"short": "LEAN BK", "category": "EVADE", "tier": "BASE",
		"clip": "Idle", "windup": 0.05, "contact": 0.35, "end": 0.70,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [-0.36, 0.0],
		"posture_mod": {"head_shift": Vector3(0.0, -0.06, 0.34), "body_shift": Vector3(0.0, 0.0, 0.20)},
		"tag": "PULL HEAD BACK · COUNTER",
	},
	"Evasive Roll": {
		"short": "ROLL", "category": "EVADE", "tier": "BASE",
		"clip": "Roll", "windup": 0.18, "contact": 0.72, "end": 1.458,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 23, "total": 28,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.0, 0.95],
		"posture_mod": {"drop_y": 0.68},
		"tag": "EVADE · CLEANSE",
	},

	# === GUARD / PARRY ===
	"Guard": {
		"short": "HIGH GRD", "category": "GUARD", "tier": "BASE",
		"clip": "Idle_Shield", "windup": 0.18, "contact": 0.90, "end": 2.20,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 21, "total": 26,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "HIGH_SHELL", "step": [0.0, 0.0],
		"tag": "BLOCKS HEAD/CHEST",
	},
	"Body Cover": {
		"short": "BODY GRD", "category": "GUARD", "tier": "BASE",
		"clip": "Idle_Shield", "windup": 0.14, "contact": 0.75, "end": 1.80,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "MID_BODY", "step": [0.0, 0.0],
		"posture_mod": {"drop_y": 0.18},
		"tag": "BLOCKS LIVER/MID",
	},
	"Low Leg Check": {
		"short": "LEG CHK", "category": "GUARD", "tier": "BASE",
		"clip": "Idle_Shield", "windup": 0.10, "contact": 0.55, "end": 1.40,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "LOW_CHECK", "step": [0.0, 0.0],
		"tag": "CHECKS LOW SWEEPS",
	},
	"Inside Parry L": {
		"short": "PARRY L", "category": "GUARD", "tier": "BASE",
		"clip": "Punch_Jab", "windup": 0.04, "contact": 0.16, "end": 0.50,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 25,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "PARRY_L", "step": [0.08, 0.0],
		"tag": "DEFLECTS RIGHT STRIKES",
	},
	"Outside Parry R": {
		"short": "PARRY R", "category": "GUARD", "tier": "BASE",
		"clip": "Punch_Cross", "windup": 0.04, "contact": 0.18, "end": 0.52,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 25,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "PARRY_R", "step": [0.08, 0.0],
		"tag": "DEFLECTS LEFT STRIKES",
	},

	# === FOOTWORK ===
	"Step-In": {
		"short": "STEP IN", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Jog_Fwd", "windup": 0.18, "contact": 0.46, "end": 0.917,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.68, 0.0],
		"tag": "CLOSE POCKET · 18F",
	},
	"Backstep": {
		"short": "BACKSTEP", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Jog_Fwd", "windup": 0.10, "contact": 0.42, "end": 0.85,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [-0.68, 0.0],
		"tag": "CREATE SPACE · WHIFF",
	},
	"Left": {
		"short": "STEP L", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Sidestep_Left", "windup": 0.34, "contact": 0.68, "end": 1.167,
		"limb": "", "zone": "MOVE", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, -0.82],
		"tag": "CIRCLE DEPTH Z-",
	},
	"Right": {
		"short": "STEP R", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Sidestep_Right", "windup": 0.34, "contact": 0.68, "end": 1.167,
		"limb": "", "zone": "MOVE", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, 0.82],
		"tag": "CIRCLE DEPTH Z+",
	},

	# === GROUNDED RECOVERY & SCRAMBLE (Only legal when GROUNDED!) ===
	"Ground Roll L": {
		"short": "G-ROLL L", "category": "GROUND", "tier": "BASE",
		"clip": "Roll", "windup": 0.12, "contact": 0.62, "end": 1.35,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, -0.95],
		"posture_mod": {"grounded": true},
		"tag": "ROLL AWAY · CROUCH",
	},
	"Ground Roll R": {
		"short": "G-ROLL R", "category": "GROUND", "tier": "BASE",
		"clip": "Roll", "windup": 0.12, "contact": 0.62, "end": 1.35,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, 0.95],
		"posture_mod": {"grounded": true},
		"tag": "ROLL AWAY · CROUCH",
	},
	"Up-Kick": {
		"short": "UP-KICK", "category": "GROUND", "tier": "BASE",
		"clip": "Slide_Start", "windup": 0.12, "contact": 0.44, "end": 0.80,
		"limb": "foot_r", "zone": "MID", "side": "R",
		"active_start": 16, "active_end": 21, "iasa": 28, "total": 34,
		"force_mod": 1, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "GROUNDED_BACK",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.22, 0.0],
		"posture_mod": {"grounded": true},
		"tag": "ANTI-PRESSURE KICK",
	},
	"Ankle Sweep": {
		"short": "ANKLE SWP", "category": "GROUND", "tier": "BASE",
		"clip": "Low_Sweep", "windup": 0.25, "contact": 0.68, "end": 1.15,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 18, "active_end": 23, "iasa": 30, "total": 36,
		"force_mod": 0, "risky": true, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.30, 0.0],
		"posture_mod": {"grounded": true},
		"tag": "TRIPS STANDING FOE",
	},
	"Kip-Up": {
		"short": "KIP-UP", "category": "GROUND", "tier": "BASE",
		"clip": "Roll", "windup": 0.15, "contact": 0.55, "end": 1.10,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_GROUNDED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.18, 0.0],
		"tag": "FAST RISE · TWO FEET",
	},
}


static func get_move(move_name: String) -> Dictionary:
	return CATALOG.get(move_name, {})


static func is_strike(move_name: String) -> bool:
	var m: Dictionary = CATALOG.get(move_name, {})
	return not str(m.get("limb", "")).is_empty()


static func base_moves() -> Array[String]:
	var out: Array[String] = []
	for k in CATALOG.keys():
		if str(CATALOG[k].get("tier", "BASE")) == "BASE":
			out.append(str(k))
	return out


static func style_moves() -> Array[String]:
	var out: Array[String] = []
	for k in CATALOG.keys():
		if str(CATALOG[k].get("tier", "BASE")) == "STYLE":
			out.append(str(k))
	return out


static func moves_for_category(category: String, support: String, unlocked: Array = []) -> Array[String]:
	var out: Array[String] = []
	var is_grounded := support in SUPPORT_GROUNDED
	var target_cat := GROUND_CATEGORY if is_grounded else category
	for k in CATALOG.keys():
		var m: Dictionary = CATALOG[k]
		if str(m.get("category", "")) != target_cat:
			continue
		if str(m.get("tier", "BASE")) != "BASE" and not (str(k) in unlocked):
			continue
		var req: Array = m.get("req_support", SUPPORT_STANDING)
		if support in req:
			out.append(str(k))
	return out


static func anim_u_for_tick(move_name: String, state_tick: float, eff_contact_tick: float = -1.0) -> float:
	var m: Dictionary = CATALOG.get(move_name, {})
	if m.is_empty():
		return 0.0
	var clip_name: String = str(m.get("clip", "Idle"))
	var windup: float = float(m.get("windup", 0.1))
	var contact: float = float(m.get("contact", 0.4))
	var end_t: float = float(m.get("end", 1.0))
	var c_tick: float = eff_contact_tick if eff_contact_tick > 1.0 else float(m.get("active_start", 18))
	if c_tick < 2.0:
		c_tick = float(m.get("iasa", 18))
	var total_t: float = float(m.get("total", 34))
	var anim_t := 0.0
	if state_tick <= c_tick:
		var frac := clampf((state_tick - 1.0) / maxf(c_tick - 1.0, 1.0), 0.0, 1.0)
		if is_strike(move_name):
			frac = pow(frac, 2.2)
		anim_t = lerpf(windup, contact, frac)
	else:
		var frac := clampf((state_tick - c_tick) / maxf(total_t - c_tick, 1.0), 0.0, 1.0)
		if is_strike(move_name):
			frac = 1.0 - pow(1.0 - frac, 3.0)
		anim_t = lerpf(contact, end_t, frac)
	var clip_len := maxf(end_t, 0.001)
	# Use real clip length from baked capsules when available
	var solver = preload("res://capsule_solver.gd")
	if solver.has_clip(clip_name):
		clip_len = maxf(solver.clip_length(clip_name), 0.001)
	return clampf(anim_t / clip_len, 0.0, 1.0)
