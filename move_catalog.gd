extends RefCounted
## Single source of truth for DumbMartial's 56-move fine-grained martial-arts catalog,
## 4-axis posture legality, baked 3D bone-capsule metadata, and BASE vs STYLE roguelike tiers.

const CATEGORIES := ["PUNCH", "KICK", "EVADE", "GUARD", "FOOTWORK"]
const CATEGORY_LABELS := {
	"PUNCH": "PUNCH",
	"KICK": "KICK",
	"EVADE": "SLIP",
	"GUARD": "GUARD",
	"FOOTWORK": "STEP",
	"GROUND": "GROUND",
}
const GROUND_CATEGORY := "GROUND"

const SUPPORT_STANDING := ["TWO_FEET", "CROUCHED", "SINGLE_LEG_L", "SINGLE_LEG_R"]
const SUPPORT_BALANCED := ["TWO_FEET", "CROUCHED"]
const SUPPORT_GROUNDED := ["GROUNDED_BACK", "GROUNDED_FACE"]

# 56 anatomically distinct martial-arts moves (29 BASE open Fight 1, 27 STYLE unlocked via roguelike drafts)
const CATALOG := {
	# ======================== PUNCH / ELBOW (18) ========================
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
	"Right Jab": {
		"short": "JAB R", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_LeadJab_R", "windup": 0.22, "contact": 0.62, "end": 1.35,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 17, "active_end": 20, "iasa": 27, "total": 34,
		"force_mod": 0, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "SOUTHPAW", "guard_zone": "OPEN", "step": [0.42, 0.0],
		"tag": "HIGH · RIGHT · 17F",
	},
	"Heavy Cross": {
		"short": "CROSS R", "category": "PUNCH", "tier": "BASE",
		"clip": "Punch_Cross", "windup": 0.14, "contact": 0.375, "end": 0.62,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 22, "active_end": 25, "iasa": 33, "total": 40,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "HIGH · RIGHT · BREAK",
	},
	"Southpaw Cross": {
		"short": "CROSS L", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Cross_L", "windup": 0.26, "contact": 0.72, "end": 1.55,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 21, "active_end": 25, "iasa": 32, "total": 39,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "HIGH · LEFT · BREAK",
	},
	"Wide Hook": {
		"short": "HOOK R", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Hook_R", "windup": 0.30, "contact": 0.82, "end": 1.65,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 21, "active_end": 24, "iasa": 31, "total": 38,
		"force_mod": 1, "risky": true, "stat": "insight", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.40, 0.08],
		"tag": "WIDE R · ANTI-STEP",
	},
	"Left Hook": {
		"short": "HOOK L", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Hook_L", "windup": 0.30, "contact": 0.82, "end": 1.65,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 20, "active_end": 23, "iasa": 30, "total": 37,
		"force_mod": 1, "risky": false, "stat": "insight", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.40, -0.08],
		"tag": "WIDE L · FAST HOOK",
	},
	"Liver Hook L": {
		"short": "LIVER L", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_BodyShot_L", "windup": 0.24, "contact": 0.78, "end": 1.60,
		"limb": "hand_l", "zone": "MID", "side": "L",
		"active_start": 17, "active_end": 21, "iasa": 28, "total": 35,
		"force_mod": 2, "risky": false, "stat": "force", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.44, -0.10],
		"posture_mod": {"drop_y": 0.34, "body_shift": Vector3(-0.14, 0.0, 0.0)},
		"tag": "BODY L · LIVER +2",
	},
	"Uppercut R": {
		"short": "UPPER R", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Uppercut_R", "windup": 0.18, "contact": 0.56, "end": 1.18,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 18, "active_end": 22, "iasa": 31, "total": 38,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.46, 0.04],
		"posture_mod": {"drop_y": 0.22},
		"tag": "CHIN R · ANTI-DUCK",
	},
	"Elbow Strike": {
		"short": "ELBOW R", "category": "PUNCH", "tier": "BASE",
		"clip": "Mixamo_Elbow", "windup": 0.20, "contact": 0.56, "end": 1.12,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 16, "active_end": 19, "iasa": 25, "total": 31,
		"force_mod": 1, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.76, 0.0],
		"tag": "CLOSE R · FAST 16F",
	},
	"Boxing Lead Jab": {
		"short": "SNAP L", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_LeadJab_L", "windup": 0.20, "contact": 0.58, "end": 1.32,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 14, "active_end": 17, "iasa": 24, "total": 30,
		"force_mod": 1, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "ULTRA-FAST 14F JAB",
	},
	"Power Cross R": {
		"short": "OVERHD R", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_Cross_R", "windup": 0.28, "contact": 0.74, "end": 1.60,
		"limb": "hand_r", "zone": "HIGH", "side": "R",
		"active_start": 23, "active_end": 26, "iasa": 34, "total": 41,
		"force_mod": 3, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.54, 0.0],
		"tag": "HEAVY +3F · GUARD CRUSH",
	},
	"Body Cross R": {
		"short": "BODY R", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_BodyShot_R", "windup": 0.24, "contact": 0.78, "end": 1.60,
		"limb": "hand_r", "zone": "MID", "side": "R",
		"active_start": 18, "active_end": 22, "iasa": 29, "total": 36,
		"force_mod": 2, "risky": false, "stat": "force", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "SOUTHPAW", "guard_zone": "OPEN", "step": [0.46, 0.10],
		"posture_mod": {"drop_y": 0.34, "body_shift": Vector3(0.14, 0.0, 0.0)},
		"tag": "BODY R · DUCKS HIGH",
	},
	"Uppercut L": {
		"short": "UPPER L", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_Uppercut_L", "windup": 0.18, "contact": 0.56, "end": 1.18,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 17, "active_end": 21, "iasa": 30, "total": 37,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.46, -0.04],
		"posture_mod": {"drop_y": 0.22},
		"tag": "CHIN L · ANTI-DUCK",
	},
	"Elbow Strike L": {
		"short": "ELBOW L", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_Elbow_L", "windup": 0.20, "contact": 0.56, "end": 1.15,
		"limb": "hand_l", "zone": "HIGH", "side": "L",
		"active_start": 15, "active_end": 18, "iasa": 24, "total": 30,
		"force_mod": 1, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.74, 0.0],
		"tag": "CLOSE L · FAST 15F",
	},
	"Flurry Combo": {
		"short": "FLURRY L", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_PunchCombo", "windup": 0.18, "contact": 0.72, "end": 1.46,
		"limb": "hand_l", "zone": "HIGH", "side": "C",
		"active_start": 19, "active_end": 23, "iasa": 29, "total": 35,
		"force_mod": 1, "risky": true, "stat": "insight", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "COMBO L · PRESSURE",
	},
	"Southpaw Flurry": {
		"short": "FLURRY R", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_PunchCombo_R", "windup": 0.18, "contact": 0.72, "end": 1.48,
		"limb": "hand_r", "zone": "HIGH", "side": "C",
		"active_start": 19, "active_end": 23, "iasa": 29, "total": 35,
		"force_mod": 2, "risky": true, "stat": "insight", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "SOUTHPAW", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "COMBO R · +2F",
	},
	"Clinch Headbutt": {
		"short": "HEADBUTT", "category": "PUNCH", "tier": "STYLE",
		"clip": "Mixamo_Headbutt", "windup": 0.25, "contact": 0.78, "end": 1.65,
		"limb": "hand_l", "zone": "HIGH", "side": "C",
		"active_start": 15, "active_end": 18, "iasa": 28, "total": 35,
		"force_mod": 3, "risky": true, "stat": "grit", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.64, 0.0],
		"tag": "CLINCH · +3F SHOCK",
	},
	"Shoulder Rush": {
		"short": "RUSH", "category": "PUNCH", "tier": "STYLE",
		"clip": "Shield_Dash", "windup": 0.22, "contact": 0.50, "end": 0.66,
		"limb": "hand_l", "zone": "MID", "side": "C",
		"active_start": 20, "active_end": 23, "iasa": 30, "total": 36,
		"force_mod": 1, "risky": true, "stat": "force", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "MID_BODY", "step": [0.85, 0.0],
		"tag": "GAP CLOSER · ARMORED",
	},

	# ======================== KICK / KNEE (18) ========================
	"Low Sweep": {
		"short": "SWEEP R", "category": "KICK", "tier": "BASE",
		"clip": "Low_Sweep", "windup": 0.0, "contact": 0.46, "end": 1.0,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 26, "active_end": 29, "iasa": 35, "total": 42,
		"force_mod": 0, "risky": true, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "TWO_FEET", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.48, 0.0],
		"tag": "LOW R · TRIPS 1-LEG",
	},
	"Left Sweep": {
		"short": "SWEEP L", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_Sweep_L", "windup": 0.22, "contact": 0.88, "end": 1.80,
		"limb": "foot_l", "zone": "LOW", "side": "L",
		"active_start": 24, "active_end": 28, "iasa": 34, "total": 41,
		"force_mod": 1, "risky": true, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.50, 0.0],
		"tag": "LOW L · TRIPS 1-LEG",
	},
	"Roundhouse Kick": {
		"short": "ROUND R", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_Roundhouse", "windup": 0.36, "contact": 0.86, "end": 1.62,
		"limb": "foot_r", "zone": "HIGH", "side": "R",
		"active_start": 25, "active_end": 28, "iasa": 35, "total": 42,
		"force_mod": 2, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "HIGH R · 1-LEG · +2F",
	},
	"Left Roundhouse": {
		"short": "ROUND L", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_Roundhouse_L", "windup": 0.36, "contact": 0.86, "end": 1.62,
		"limb": "foot_l", "zone": "HIGH", "side": "L",
		"active_start": 24, "active_end": 27, "iasa": 34, "total": 41,
		"force_mod": 2, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.46, 0.0],
		"tag": "HIGH L · 1-LEG · +2F",
	},
	"Front Teep": {
		"short": "TEEP L", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_BodyKick_L", "windup": 0.24, "contact": 0.72, "end": 1.55,
		"limb": "foot_l", "zone": "MID", "side": "L",
		"active_start": 17, "active_end": 21, "iasa": 29, "total": 35,
		"force_mod": 1, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.42, 0.0],
		"tag": "MID L · PUSH KICK",
	},
	"Low Calf Kick R": {
		"short": "CALF R", "category": "KICK", "tier": "BASE",
		"clip": "Mixamo_LowKick_R", "windup": 0.18, "contact": 0.56, "end": 1.25,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 18, "active_end": 21, "iasa": 28, "total": 34,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.44, 0.0],
		"tag": "FAST LOW R · 18F",
	},
	"Low Calf Kick L": {
		"short": "CALF L", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_LowKick_L", "windup": 0.18, "contact": 0.56, "end": 1.25,
		"limb": "foot_l", "zone": "LOW", "side": "L",
		"active_start": 18, "active_end": 21, "iasa": 28, "total": 34,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.44, 0.0],
		"tag": "FAST LOW L · 18F",
	},
	"Body Kick R": {
		"short": "BODY K R", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_BodyKick_R", "windup": 0.24, "contact": 0.72, "end": 1.55,
		"limb": "foot_r", "zone": "MID", "side": "R",
		"active_start": 20, "active_end": 24, "iasa": 31, "total": 38,
		"force_mod": 2, "risky": false, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.48, 0.0],
		"tag": "RIB KICK R · +2F",
	},
	"Side Kick R": {
		"short": "SIDE K R", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_SideKick_R", "windup": 0.28, "contact": 0.76, "end": 1.60,
		"limb": "foot_r", "zone": "MID", "side": "R",
		"active_start": 21, "active_end": 25, "iasa": 32, "total": 39,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.56, 0.0],
		"tag": "LONG REACH · HEAVY PUSH",
	},
	"Side Kick L": {
		"short": "SIDE K L", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_SideKick_L", "windup": 0.28, "contact": 0.76, "end": 1.60,
		"limb": "foot_l", "zone": "MID", "side": "L",
		"active_start": 20, "active_end": 24, "iasa": 31, "total": 38,
		"force_mod": 2, "risky": true, "stat": "force", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.56, 0.0],
		"tag": "LONG REACH L · PUSH",
	},
	"Clinch Knee R": {
		"short": "KNEE R", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_Knee_R", "windup": 0.22, "contact": 0.78, "end": 1.75,
		"limb": "knee_r", "zone": "MID", "side": "R",
		"active_start": 16, "active_end": 19, "iasa": 27, "total": 33,
		"force_mod": 2, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.64, 0.0],
		"tag": "CLOSE · GUT CRUSH 16F",
	},
	"Clinch Knee L": {
		"short": "KNEE L", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_Knee_L", "windup": 0.22, "contact": 0.78, "end": 1.75,
		"limb": "knee_l", "zone": "MID", "side": "L",
		"active_start": 16, "active_end": 19, "iasa": 27, "total": 33,
		"force_mod": 2, "risky": false, "stat": "force", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.64, 0.0],
		"tag": "CLOSE L · GUT CRUSH",
	},
	"Flying Knee R": {
		"short": "FLY KNEE", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_FlyingKnee_R", "windup": 0.30, "contact": 0.96, "end": 2.05,
		"limb": "knee_r", "zone": "HIGH", "side": "R",
		"active_start": 21, "active_end": 25, "iasa": 34, "total": 41,
		"force_mod": 3, "risky": true, "stat": "agility", "dc": 9,
		"req_support": SUPPORT_BALANCED, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.92, 0.0],
		"tag": "LEAP CLOSER · +3F",
	},
	"Flying Knee L": {
		"short": "FLY KN L", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_FlyingKnee_L", "windup": 0.30, "contact": 0.96, "end": 2.05,
		"limb": "knee_l", "zone": "HIGH", "side": "L",
		"active_start": 21, "active_end": 25, "iasa": 34, "total": 41,
		"force_mod": 3, "risky": true, "stat": "agility", "dc": 9,
		"req_support": SUPPORT_BALANCED, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.92, 0.0],
		"tag": "LEAP CLOSER L · +3F",
	},
	"Spin Back Kick R": {
		"short": "SPIN K R", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_SpinBackKick_R", "windup": 0.32, "contact": 0.92, "end": 1.80,
		"limb": "foot_r", "zone": "MID", "side": "R",
		"active_start": 23, "active_end": 27, "iasa": 35, "total": 42,
		"force_mod": 3, "risky": true, "stat": "agility", "dc": 9,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_L", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.58, 0.0],
		"tag": "SPINNING · GUARD BREAK",
	},
	"Spin Back Kick L": {
		"short": "SPIN K L", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_SpinBackKick_L", "windup": 0.32, "contact": 0.92, "end": 1.80,
		"limb": "foot_l", "zone": "MID", "side": "L",
		"active_start": 23, "active_end": 27, "iasa": 35, "total": 42,
		"force_mod": 3, "risky": true, "stat": "agility", "dc": 9,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.58, 0.0],
		"tag": "SPINNING L · +3F",
	},
	"Heavy Leg Sweep": {
		"short": "HVY SWP", "category": "KICK", "tier": "STYLE",
		"clip": "Mixamo_Sweep_R", "windup": 0.22, "contact": 0.88, "end": 1.80,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 24, "active_end": 28, "iasa": 34, "total": 41,
		"force_mod": 2, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.52, 0.0],
		"tag": "POWER SWEEP · KNOCKDOWN",
	},
	"Low Slide": {
		"short": "SLIDE", "category": "KICK", "tier": "STYLE",
		"clip": "Slide_Start", "windup": 0.14, "contact": 0.38, "end": 0.53,
		"limb": "foot_r", "zone": "LOW", "side": "R",
		"active_start": 24, "active_end": 27, "iasa": 33, "total": 39,
		"force_mod": 0, "risky": true, "stat": "agility", "dc": 8,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.78, 0.0],
		"posture_mod": {"drop_y": 0.56},
		"tag": "DUCKS HIGH · LOW HIT",
	},

	# ======================== EVADE / SLIP (7) ========================
	"Slip Left": {
		"short": "SLIP L", "category": "EVADE", "tier": "BASE",
		"clip": "Mixamo_Dodge_L", "windup": 0.10, "contact": 0.48, "end": 0.92,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.16, -0.34],
		"posture_mod": {"head_shift": Vector3(-0.34, -0.26, -0.06), "body_shift": Vector3(-0.22, 0.0, 0.0), "drop_y": 0.24},
		"tag": "SLIP HEAD L · +ADV",
	},
	"Slip Right": {
		"short": "SLIP R", "category": "EVADE", "tier": "BASE",
		"clip": "Mixamo_Dodge_R", "windup": 0.10, "contact": 0.48, "end": 0.92,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.16, 0.34],
		"posture_mod": {"head_shift": Vector3(0.34, -0.26, -0.06), "body_shift": Vector3(0.22, 0.0, 0.0), "drop_y": 0.24},
		"tag": "SLIP HEAD R · +ADV",
	},
	"Bob & Weave": {
		"short": "DUCK", "category": "EVADE", "tier": "BASE",
		"clip": "Mixamo_Duck", "windup": 0.14, "contact": 0.62, "end": 1.35,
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
		"clip": "Mixamo_Dodge_Back", "windup": 0.14, "contact": 0.65, "end": 1.40,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [-0.38, 0.0],
		"posture_mod": {"head_shift": Vector3(0.0, -0.06, 0.34), "body_shift": Vector3(0.0, 0.0, 0.20)},
		"tag": "PULL HEAD BACK · WHIFF",
	},
	"Evasive Roll": {
		"short": "ROLL", "category": "EVADE", "tier": "BASE",
		"clip": "Roll", "windup": 0.12, "contact": 0.48, "end": 0.90,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 23, "total": 28,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.0, 0.95],
		"posture_mod": {"drop_y": 0.68},
		"tag": "ROLL DEPTH · CLEANSE",
	},
	"Shoulder Roll": {
		"short": "SHLD ROLL", "category": "EVADE", "tier": "STYLE",
		"clip": "Mixamo_Dodge_L", "windup": 0.10, "contact": 0.48, "end": 0.92,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 17, "total": 23,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "HIGH_SHELL", "step": [-0.14, -0.22],
		"posture_mod": {"head_shift": Vector3(-0.24, -0.10, 0.14)},
		"tag": "SLIP + HIGH SHELL",
	},
	"Weave Inside": {
		"short": "WEAVE IN", "category": "EVADE", "tier": "STYLE",
		"clip": "Mixamo_Duck", "windup": 0.14, "contact": 0.62, "end": 1.35,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "CROUCHED",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.56, 0.18],
		"posture_mod": {"drop_y": 0.60, "head_shift": Vector3(0.18, -0.16, -0.10)},
		"tag": "DUCK + CLOSE ANGLE",
	},

	# ======================== GUARD / PARRY (6) ========================
	"Guard": {
		"short": "HIGH GRD", "category": "GUARD", "tier": "BASE",
		"clip": "Idle_Shield", "windup": 0.14, "contact": 0.72, "end": 1.55,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 21, "total": 26,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "HIGH_SHELL", "step": [0.0, 0.0],
		"tag": "BLOCKS HEAD/CHEST",
	},
	"Body Cover": {
		"short": "BODY GRD", "category": "GUARD", "tier": "BASE",
		"clip": "Mixamo_CenterBlock", "windup": 0.18, "contact": 0.72, "end": 1.45,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_BALANCED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "MID_BODY", "step": [0.0, 0.0],
		"posture_mod": {"drop_y": 0.16},
		"tag": "BLOCKS LIVER/MID",
	},
	"Low Leg Check": {
		"short": "LEG CHK", "category": "GUARD", "tier": "BASE",
		"clip": "Mixamo_LowKick_L", "windup": 0.10, "contact": 0.36, "end": 0.90,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "SINGLE_LEG_R", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "LOW_CHECK", "step": [0.0, 0.0],
		"tag": "CHECKS LOW SWEEPS",
	},
	"Inside Parry L": {
		"short": "PARRY L", "category": "GUARD", "tier": "BASE",
		"clip": "Mixamo_Parry_L", "windup": 0.24, "contact": 0.85, "end": 1.90,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 25,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "PARRY_L", "step": [0.08, 0.0],
		"tag": "DEFLECTS RIGHT STRIKES",
	},
	"Outside Parry R": {
		"short": "PARRY R", "category": "GUARD", "tier": "BASE",
		"clip": "Mixamo_Parry_R", "windup": 0.24, "contact": 0.85, "end": 1.90,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 25,
		"force_mod": 0, "risky": false, "stat": "insight", "dc": 7,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "PARRY_R", "step": [0.08, 0.0],
		"tag": "DEFLECTS LEFT STRIKES",
	},
	"Iron Shell": {
		"short": "IRON GRD", "category": "GUARD", "tier": "STYLE",
		"clip": "Mixamo_CenterBlock", "windup": 0.18, "contact": 0.72, "end": 1.45,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 22, "total": 28,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "HIGH_SHELL", "step": [-0.14, 0.0],
		"tag": "HIGH SHELL · BACKSTEP",
	},

	# ======================== FOOTWORK (5) ========================
	"Step-In": {
		"short": "STEP IN", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Jog_Fwd", "windup": 0.10, "contact": 0.30, "end": 0.56,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.68, 0.0],
		"tag": "CLOSE POCKET · 18F",
	},
	"Backstep": {
		"short": "BACKSTEP", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Mixamo_Dodge_Back", "windup": 0.14, "contact": 0.65, "end": 1.40,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 22,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [-0.72, 0.0],
		"tag": "CREATE SPACE · WHIFF",
	},
	"Left": {
		"short": "STEP L", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Sidestep_Left", "windup": 0.18, "contact": 0.44, "end": 0.72,
		"limb": "", "zone": "MOVE", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, -0.82],
		"tag": "CIRCLE DEPTH Z-",
	},
	"Right": {
		"short": "STEP R", "category": "FOOTWORK", "tier": "BASE",
		"clip": "Sidestep_Right", "windup": 0.18, "contact": 0.44, "end": 0.72,
		"limb": "", "zone": "MOVE", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 19, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, 0.82],
		"tag": "CIRCLE DEPTH Z+",
	},
	"Switch Pivot": {
		"short": "PIVOT", "category": "FOOTWORK", "tier": "STYLE",
		"clip": "Sidestep_Left", "windup": 0.14, "contact": 0.40, "end": 0.70,
		"limb": "", "zone": "MOVE", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 16, "total": 20,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_STANDING, "mid_support": "TWO_FEET", "end_support": "TWO_FEET",
		"end_stance": "FLIP", "guard_zone": "OPEN", "step": [0.34, -0.58],
		"tag": "ANGLE CUT · FLIP STANCE",
	},

	# ======================== GROUNDED (6: 5 BASE + 1 STYLE) ========================
	"Ground Roll L": {
		"short": "G-ROLL L", "category": "GROUND", "tier": "BASE",
		"clip": "Roll", "windup": 0.10, "contact": 0.46, "end": 0.90,
		"limb": "", "zone": "DEF", "side": "L",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, -0.95],
		"posture_mod": {"grounded": true},
		"tag": "ROLL AWAY L · CROUCH",
	},
	"Ground Roll R": {
		"short": "G-ROLL R", "category": "GROUND", "tier": "BASE",
		"clip": "Roll", "windup": 0.10, "contact": 0.46, "end": 0.90,
		"limb": "", "zone": "DEF", "side": "R",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 5,
		"req_support": SUPPORT_GROUNDED, "mid_support": "GROUNDED_BACK", "end_support": "CROUCHED",
		"end_stance": "KEEP", "guard_zone": "OPEN", "step": [0.0, 0.95],
		"posture_mod": {"grounded": true},
		"tag": "ROLL AWAY R · CROUCH",
	},
	"Up-Kick": {
		"short": "UP-KICK", "category": "GROUND", "tier": "BASE",
		"clip": "Slide_Start", "windup": 0.10, "contact": 0.34, "end": 0.52,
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
		"clip": "Mixamo_Sweep_R", "windup": 0.20, "contact": 0.80, "end": 1.65,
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
		"clip": "Mixamo_KipUp", "windup": 0.22, "contact": 1.02, "end": 1.95,
		"limb": "", "zone": "MOVE", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 18, "total": 24,
		"force_mod": 0, "risky": false, "stat": "agility", "dc": 6,
		"req_support": SUPPORT_GROUNDED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "OPEN", "step": [0.22, 0.0],
		"tag": "FAST KIP-UP · STAND",
	},
	"Tech Stand-Up": {
		"short": "STAND UP", "category": "GROUND", "tier": "STYLE",
		"clip": "Mixamo_GetUp", "windup": 0.30, "contact": 1.35, "end": 2.55,
		"limb": "", "zone": "DEF", "side": "C",
		"active_start": 0, "active_end": 0, "iasa": 20, "total": 26,
		"force_mod": 0, "risky": false, "stat": "grit", "dc": 5,
		"req_support": SUPPORT_GROUNDED, "mid_support": "CROUCHED", "end_support": "TWO_FEET",
		"end_stance": "ORTHODOX", "guard_zone": "HIGH_SHELL", "step": [-0.30, 0.0],
		"tag": "GUARDED STAND-UP",
	},
}


static func total_move_count() -> int:
	return CATALOG.size()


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


static func strike_ease(frac: float, is_recovery: bool = false) -> float:
	# Sakuga / fighting-game kinetic tension curve:
	# Startup: deep slow anticipation coil (0..56% -> 0..14%) -> accelerating whip-snap (56..95% -> 14..100%) peaking AT impact!
	# Recovery: immediate punch-through follow-through + crisp elastic recoil!
	var f := clampf(frac, 0.0, 1.0)
	if not is_recovery:
		if f <= 0.56:
			return lerpf(0.0, 0.14, pow(f / 0.56, 1.5))
		if f <= 0.95:
			var snap := (f - 0.56) / 0.39
			return lerpf(0.14, 1.0, pow(snap, 1.85))
		return 1.0
	return 1.0 - pow(1.0 - f, 3.2)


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
			frac = strike_ease(frac, false)
		anim_t = lerpf(windup, contact, frac)
	else:
		var frac := clampf((state_tick - c_tick) / maxf(total_t - c_tick, 1.0), 0.0, 1.0)
		if is_strike(move_name):
			frac = strike_ease(frac, true)
		anim_t = lerpf(contact, end_t, frac)
	var clip_len := maxf(end_t, 0.001)
	var solver = preload("res://capsule_solver.gd")
	if solver.has_clip(clip_name):
		clip_len = maxf(solver.clip_length(clip_name), 0.001)
	return clampf(anim_t / clip_len, 0.0, 1.0)
