extends RefCounted
## Single-truth deterministic Beat simulation with Pip HP, 4 attributes, and Disco-Elysium 2d6 execution Checks.

const Relics = preload("res://relics.gd")

const JAB = "Straight Jab"
const SWEEP = "Low Sweep"
const GUARD = "Guard"
const HASTY = "Hasty Guard"
const STEP = "Step-In"
const CROSS = "Heavy Cross"
const HOOK = "Wide Hook"
const RUSH = "Shoulder Rush"
const SLIDE = "Low Slide"
const ROLL = "Evasive Roll"
const ROUNDHOUSE = "Roundhouse Kick"
const ELBOW = "Elbow Strike"
const FLURRY = "Flurry Combo"

const MOVES = [JAB, SWEEP, GUARD, "Left", "Right", STEP]
const EXPANDED_MOVES = [CROSS, HOOK, RUSH, SLIDE, ROLL, ROUNDHOUSE, ELBOW, FLURRY]
const RISKY_MOVES = [CROSS, HOOK, SWEEP, RUSH, SLIDE, ROUNDHOUSE, FLURRY]

const MOVE_FRAMES := {
	JAB: {"active": 18, "iasa": 27, "total": 34},
	ELBOW: {"active": 16, "iasa": 25, "total": 31},
	FLURRY: {"active": 19, "iasa": 29, "total": 35},
	HOOK: {"active": 21, "iasa": 31, "total": 38},
	CROSS: {"active": 22, "iasa": 33, "total": 40},
	RUSH: {"active": 20, "iasa": 30, "total": 36},
	SLIDE: {"active": 24, "iasa": 33, "total": 39},
	ROUNDHOUSE: {"active": 25, "iasa": 35, "total": 42},
	SWEEP: {"active": 26, "iasa": 35, "total": 42},
	STEP: {"active": 14, "iasa": 18, "total": 22},
	"Left": {"active": 14, "iasa": 19, "total": 24},
	"Right": {"active": 14, "iasa": 19, "total": 24},
	ROLL: {"active": 16, "iasa": 23, "total": 28},
	GUARD: {"active": 16, "iasa": 21, "total": 26},
	HASTY: {"active": 16, "iasa": 22, "total": 28},
}

const MOVE_TAGS := {
	JAB: "HIGH · FAST",
	SWEEP: "LOW · WIDE",
	GUARD: "DEF · PARRY",
	"Left": "DEPTH Z-",
	"Right": "DEPTH Z+",
	STEP: "CLOSE IN",
	CROSS: "+2F · BREAK",
	HOOK: "ANTI-STEP",
	RUSH: "DASH · +1F",
	SLIDE: "DUCKS HIGH",
	ROLL: "EVADE · CLEANSE",
	ROUNDHOUSE: "HIGH · HEAVY",
	ELBOW: "FAST · CLOSE",
	FLURRY: "COMBO · +1F",
}

const MOVE_CHECKS := {
	JAB: {"stat": "force", "dc": 6},
	SWEEP: {"stat": "agility", "dc": 7},
	GUARD: {"stat": "insight", "dc": 6},
	HASTY: {"stat": "grit", "dc": 5},
	STEP: {"stat": "agility", "dc": 5},
	"Left": {"stat": "agility", "dc": 6},
	"Right": {"stat": "agility", "dc": 6},
	CROSS: {"stat": "force", "dc": 8},
	HOOK: {"stat": "insight", "dc": 8},
	RUSH: {"stat": "force", "dc": 7},
	SLIDE: {"stat": "agility", "dc": 8},
	ROLL: {"stat": "agility", "dc": 7},
	ROUNDHOUSE: {"stat": "agility", "dc": 8},
	ELBOW: {"stat": "force", "dc": 6},
	FLURRY: {"stat": "insight", "dc": 8},
}

const LIMIT = Vector2(5, 2.4)
const STRIKES = {
	JAB: {"reach": 1.96, "width": 0.44, "tick": 18, "high": true, "force_mod": 0, "dmg_bonus": 0},
	SWEEP: {"reach": 2.1, "width": 1.16, "tick": 26, "high": false, "force_mod": 0, "dmg_bonus": 0},
	CROSS: {"reach": 2.04, "width": 0.48, "tick": 22, "high": true, "force_mod": 2, "dmg_bonus": 0},
	HOOK: {"reach": 1.98, "width": 1.24, "tick": 21, "high": false, "force_mod": 1, "dmg_bonus": 0},
	RUSH: {"reach": 2.12, "width": 0.62, "tick": 20, "high": false, "force_mod": 1, "dmg_bonus": 0},
	SLIDE: {"reach": 2.12, "width": 0.72, "tick": 24, "high": false, "force_mod": 0, "dmg_bonus": 0},
	ROUNDHOUSE: {"reach": 2.18, "width": 0.96, "tick": 25, "high": true, "force_mod": 2, "dmg_bonus": 0},
	ELBOW: {"reach": 1.88, "width": 0.56, "tick": 16, "high": true, "force_mod": 1, "dmg_bonus": 0},
	FLURRY: {"reach": 2.04, "width": 0.62, "tick": 19, "high": true, "force_mod": 1, "dmg_bonus": 0},
}

const MAX_STRUCTURE := 100
const DEFENSE = {"Stable": 0, "Forward": -1, "Off-Balance": -3}

# [min_margin, tier_name, pip_damage, resulting_defender_posture]
const TIERS = [
	[5, "Guard Break", 2, "Off-Balance"],
	[1, "Clean Hit", 1, "Forward"],
	[-2, "Graze/Exchange", 0, "Forward"],
	[-1000, "Parried Off-Balance", 0, "Stable"],
]

var units := []
var rng := RandomNumberGenerator.new()
var contacts := []
var elapsed := 0
var resolved := [false, false]
var last_exec := [{}, {}]
var last_outcome_code := "NEUTRAL"
var hit_cancel_ready := false
var combo_moves_used := [[], []]


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	for i in 2:
		units.append({
			"hp": 6,
			"max_hp": 6,
			"structure": 0,
			"max_structure": MAX_STRUCTURE,
			"force": 3,
			"agility": 3,
			"insight": 2,
			"grit": 2,
			"poise_used": false,
			"posture": "Stable",
			"stance": "ORTHODOX",
			"pos": Vector2(-0.86 if i == 0 else 0.86, 0),
			"knockback_vel": Vector2.ZERO,
			"kb_offset": Vector2.ZERO,
			"wall_splatted": false,
			"move": "",
			"state": "READY",
			"state_tick": 0,
			"move_total": 0,
			"move_iasa": 0,
			"hitstun": 0,
			"hit_cancel_at": -1,
			"move_resolved": false,
			"anim_reaction": "",
			"combo_count": 0,
			"bonus": 0,
			"move_bonuses": {},
			"relics": [],
			"evaded_last": false,
			"evaded_next": false,
			"ducked_high": false,
		})
	begin()


static func is_risky_move(move_name: String) -> bool:
	return move_name in RISKY_MOVES


static func move_frame_data(move_name: String) -> Dictionary:
	return MOVE_FRAMES.get(move_name, {"active": 18, "iasa": 26, "total": 34})


static func pass_chance_pct(dc: int, mod: int) -> int:
	var success := 0
	for a in range(1, 7):
		for b in range(1, 7):
			if (a == 6 and b == 6) or (a + b + mod >= dc and not (a == 1 and b == 1)):
				success += 1
	return int(round(100.0 * float(success) / 36.0))


static func move_check_info(unit: Dictionary, move_name: String) -> Dictionary:
	var cfg: Dictionary = MOVE_CHECKS.get(move_name, {"stat": "force", "dc": 6})
	var stat_name: String = str(cfg.stat)
	var stat_val: int = int(unit.get(stat_name, 2))
	var bonuses: Dictionary = unit.get("move_bonuses", {})
	var bonus: int = int(bonuses.get(move_name, 0))
	if move_name == SWEEP:
		bonus += int(unit.get("bonus", 0))
	var dc: int = int(cfg.dc)
	var mod: int = stat_val + bonus
	return {
		"stat": stat_name,
		"stat_val": stat_val,
		"bonus": bonus,
		"mod": mod,
		"dc": dc,
		"pct": pass_chance_pct(dc, mod),
	}


func reset_continuous_state() -> void:
	for i in 2:
		var u: Dictionary = units[i]
		u.state = "READY"
		u.state_tick = 0
		u.move_total = 0
		u.move_iasa = 0
		u.hitstun = 0
		u.hit_cancel_at = -1
		u.move_resolved = false
		u.anim_reaction = ""
		u.combo_count = 0
		u.knockback_vel = Vector2.ZERO
		u.kb_offset = Vector2.ZERO
		u.wall_splatted = false


func _assign_unit_move(i: int, move_name: String, force_pass: bool = false) -> Dictionary:
	var u: Dictionary = units[i]
	var opp: Dictionary = units[1 - i]
	u.move = move_name if not move_name.is_empty() else HASTY
	u.before = u.posture
	u.start = u.pos
	u.kb_offset = Vector2.ZERO
	u.wall_splatted = false
	u.facing = u.pos.direction_to(opp.pos)
	if u.facing == Vector2.ZERO:
		u.facing = Vector2.RIGHT if i == 0 else Vector2.LEFT
	var fdata := move_frame_data(u.move)
	u.state = "ACTION"
	u.state_tick = 0
	u.move_total = int(fdata.total)
	u.move_iasa = int(fdata.iasa)
	u.hit_cancel_at = -1
	u.move_resolved = false
	u.anim_reaction = ""
	resolved[i] = false
	match u.move:
		HASTY:
			u.posture = "Forward" if u.before == "Stable" else "Off-Balance"
			u.stance = "OFF-BALANCE"
		GUARD, "Left", "Right", ROLL:
			u.posture = "Stable"
			u.stance = "ORTHODOX"
		SWEEP, SLIDE:
			u.posture = "Forward"
			u.stance = "CROUCH"
		CROSS, HOOK, ROUNDHOUSE:
			u.posture = "Forward"
			u.stance = "SOUTHPAW" if str(u.get("stance", "ORTHODOX")) == "ORTHODOX" else "ORTHODOX"
		_:
			u.posture = "Forward"
	if force_pass:
		var pass_res := {"move": u.move, "dice": [4, 3], "sum": 7, "tier": "PASS", "clash_mod": 0, "mod": 0, "dc": 6, "total": 7, "pct": 100, "stat": "force"}
		last_exec[i] = pass_res
		return pass_res
	var exec := roll_execution(i)
	# Fundamental basic moves never fumble-trip on startup (still roll 2d6 for clash strength & crits).
	if not is_risky_move(u.move) and str(exec.tier) == "FUMBLE":
		exec.tier = "PASS"
		exec.clash_mod = 0
		u.posture = "Forward" if u.move in STRIKES else "Stable"
		last_exec[i] = exec
	return exec


func _advance_continuous_unit(i: int, opp_start_dist: float) -> void:
	var u: Dictionary = units[i]
	if str(u.get("state", "READY")) == "KO":
		u.state_tick = int(u.get("state_tick", 0)) + 1
	elif str(u.get("state", "READY")) == "HITSTUN":
		u.state_tick = int(u.get("state_tick", 0)) + 1
		u.hitstun = maxi(0, int(u.get("hitstun", 0)) - 1)
		if int(u.hitstun) <= 0:
			u.state = "READY"
			u.anim_reaction = ""
			u.move_resolved = true
	elif str(u.get("state", "READY")) == "ACTION":
		u.state_tick = int(u.get("state_tick", 0)) + 1
		var st := int(u.state_tick)
		var delta := Vector2.ZERO
		var exec_tier: String = str(last_exec[i].get("tier", "PASS")) if last_exec[i] is Dictionary else "PASS"
		var move_scale := 0.35 if exec_tier == "FUMBLE" else 1.0
		if u.move in ["Left", "Right"]:
			delta.y = (-0.95 if u.move == "Left" else 0.95) * move_scale
		elif u.move == ROLL:
			var roll_dir := -1.0 if u.start.y >= 0.0 else 1.0
			delta.y = roll_dir * 1.15 * move_scale
		elif u.move == STEP:
			delta = u.facing * clampf((opp_start_dist - 1.2) * 0.5, 0, 1.5) * move_scale
		elif u.move in [RUSH, SLIDE]:
			delta = u.facing * clampf((opp_start_dist - 1.15) * 0.72, 0.25, 1.35) * move_scale
		elif u.move in STRIKES and opp_start_dist > 1.12:
			var opp_stunned := str(units[1 - i].get("state", "READY")) == "HITSTUN"
			var max_lunge := 0.95 if opp_stunned else 0.45
			delta = u.facing * clampf((opp_start_dist - 1.05) * 0.55, 0.0, max_lunge) * move_scale
		var prev_t := smoothstep(0.0, 14.0, float(maxi(0, st - 1)))
		var cur_t := smoothstep(0.0, 14.0, float(st))
		u.pos = (u.pos + delta * (cur_t - prev_t)).clamp(-LIMIT, LIMIT)
		if st >= int(u.get("move_total", 34)):
			u.state = "READY"
			u.move_resolved = true

	# Integrate real knockback velocity regardless of state
	var kb_vel: Vector2 = u.get("knockback_vel", Vector2.ZERO)
	if kb_vel.length_squared() > 0.00001:
		var next_pos: Vector2 = (u.pos + kb_vel).clamp(-LIMIT, LIMIT)
		kb_vel *= 0.78
		if kb_vel.length() < 0.004:
			kb_vel = Vector2.ZERO
		if kb_vel.length() > 0.035 and not bool(u.get("wall_splatted", false)) and is_wall_splat_zone(next_pos):
			u.wall_splatted = true
			u.hp = maxi(0, int(u.hp) - 1)
			u.posture = "Off-Balance"
			var bounce := -kb_vel.normalized()
			next_pos = (next_pos + bounce * 0.42).clamp(-LIMIT, LIMIT)
			kb_vel = bounce * 0.11
			if not contacts.is_empty():
				contacts[-1]["wall_splat"] = true
		u.pos = next_pos
		u.knockback_vel = kb_vel


func _continuous_active(i: int) -> bool:
	var u: Dictionary = units[i]
	if str(u.get("state", "READY")) != "ACTION" or bool(u.get("move_resolved", false)):
		return false
	var move: String = str(u.move)
	var exec_tier: String = str(last_exec[i].get("tier", "PASS")) if last_exec[i] is Dictionary else "PASS"
	if exec_tier == "FUMBLE":
		return false
	return move in STRIKES and int(u.state_tick) == effective_tick(i, move)


func _continuous_can_hit(i: int) -> bool:
	if not _continuous_active(i):
		return false
	var a: Dictionary = units[i]
	var d: Dictionary = units[1 - i]
	var d_exec: String = str(last_exec[1 - i].get("tier", "PASS")) if last_exec[1 - i] is Dictionary else "PASS"
	if str(d.get("state", "READY")) == "ACTION":
		if d.move == ROLL and d_exec != "FUMBLE":
			return false
		var shape_check: Dictionary = STRIKES[a.move]
		if shape_check.get("high", false) and d.move == SLIDE and d_exec != "FUMBLE":
			return false
	var shape: Dictionary = STRIKES[a.move]
	var gap: Vector2 = d.pos - a.pos
	var distance := gap.dot(a.facing)
	return distance >= 0 and distance <= shape.reach and absf(gap.cross(a.facing)) <= shape.width


func simulate_segment(player_move: String, enemy_move: String, force_pass: bool = false, max_ticks: int = 45) -> Dictionary:
	# YOMI-style continuous actionable-frame simulation:
	# Enemy mid-action or in hitstun stays frozen on entry and resumes from its exact state_tick!
	elapsed = 0
	contacts = []
	hit_cancel_ready = false
	last_outcome_code = "NEUTRAL"
	var p_was_combo := int(units[0].get("combo_count", 0))

	var exec0 := _assign_unit_move(0, player_move, force_pass)
	var exec1: Dictionary = last_exec[1] if (last_exec.size() > 1 and last_exec[1] is Dictionary and not last_exec[1].is_empty()) else {}
	var enemy_busy := str(units[1].get("state", "READY")) in ["ACTION", "HITSTUN"]
	if not enemy_busy:
		exec1 = _assign_unit_move(1, enemy_move, force_pass)
	else:
		# Keep enemy facing/state intact while mid-motion!
		resolved[1] = bool(units[1].get("move_resolved", false))

	var start_positions := [units[0].pos, units[1].pos]
	var facing_dirs := [units[0].facing, units[1].facing]
	var opp_dist: float = units[0].pos.distance_to(units[1].pos)
	var trace := []
	var prev_splatted := [bool(units[0].get("wall_splatted", false)), bool(units[1].get("wall_splatted", false))]
	var ko_tail := -1

	for _step in max_ticks:
		elapsed += 1
		_advance_continuous_unit(0, opp_dist)
		_advance_continuous_unit(1, opp_dist)
		var hits := []
		for i in 2:
			if _continuous_can_hit(i):
				hits.append(i)
		# Note evasions on continuous timeline
		for i in 2:
			if _continuous_active(i) and not (i in hits):
				var attacker: Dictionary = units[i]
				var defender: Dictionary = units[1 - i]
				if str(defender.get("state", "READY")) == "ACTION" and defender.move in ["Left", "Right", ROLL, SLIDE]:
					defender.evaded_next = true
					defender.structure = maxi(0, int(defender.get("structure", 0)) - 18)
					if STRIKES[attacker.move].get("high", false) and defender.move == SLIDE:
						defender.ducked_high = true
		if hits:
			var batch := []
			for i in 2:
				if i in hits and _continuous_active(i):
					batch.append(_check(i))
					units[i].move_resolved = true
					resolved[i] = true
			for hit in batch:
				var i: int = hit.attacker
				var attacker: Dictionary = units[i]
				var defender: Dictionary = units[1 - i]
				var dmg: int = int(hit.damage)
				defender.hp = maxi(0, int(defender.hp) - dmg)
				var heal := int(hit.get("heal", 0))
				if heal > 0:
					attacker.hp = mini(int(attacker.get("max_hp", 6)), int(attacker.hp) + heal)
				var counter_dmg := int(hit.get("counter_damage", 0))
				if counter_dmg > 0:
					attacker.hp = maxi(0, int(attacker.hp) - counter_dmg)
				if hit.tier == "Parried Off-Balance":
					attacker.posture = "Off-Balance"
					attacker.structure = int(attacker.get("structure", 0)) + 40
					defender.structure = maxi(0, int(defender.get("structure", 0)) - 15)
					attacker.knockback_vel = -attacker.facing * 0.105
					attacker.state = "HITSTUN"
					attacker.hitstun = 20
					attacker.state_tick = 0
					attacker.anim_reaction = "Parried Off-Balance"
					attacker.combo_count = 0
					if int(attacker.structure) >= MAX_STRUCTURE:
						attacker.structure = 0
						attacker.hp = maxi(0, int(attacker.hp) - 1)
						hit["structure_break"] = true
				else:
					var used: Array = combo_moves_used[i]
					var repeats := used.count(hit.move)
					used.append(hit.move)
					var stale_push := pow(1.25, float(repeats))
					var stale_struct := maxf(0.55, 1.0 - 0.15 * float(repeats))
					hit["stale_push"] = stale_push
					hit["stale_repeats"] = repeats

					var base_kb := float({"Guard Break": 0.24, "Clean Hit": 0.135, "Graze/Exchange": 0.045}.get(hit.tier, 0.045))
					var push_dir_2d: Vector2 = attacker.pos.direction_to(defender.pos)
					if push_dir_2d == Vector2.ZERO:
						push_dir_2d = attacker.facing
					defender.knockback_vel = push_dir_2d * (base_kb * stale_push)

					var s_gain := 22
					if hit.tier == "Guard Break":
						s_gain = 45
					elif hit.tier == "Clean Hit":
						s_gain = 28
					elif defender.move == GUARD:
						s_gain = 18
					s_gain = int(round(float(s_gain) * stale_struct))
					defender.structure = int(defender.get("structure", 0)) + s_gain
					if int(defender.structure) >= MAX_STRUCTURE:
						defender.structure = 0
						defender.posture = "Off-Balance"
						defender.hp = maxi(0, int(defender.hp) - 1)
						hit["structure_break"] = true
						defender.knockback_vel = push_dir_2d * (0.26 * stale_push)
					elif defender.move != HASTY and defender.posture != "Off-Balance":
						if not (defender.move == GUARD and "iron_root" in defender.get("relics", [])):
							if hit.posture == "Off-Balance" and int(defender.get("grit", 2)) >= 4 and not bool(defender.get("poise_used", false)):
								defender.poise_used = true
								defender.posture = "Forward"
							else:
								defender.posture = hit.posture

					# Apply real hitstun frames to defender so attacker gets real frame advantage!
					var stun_f := int({"Guard Break": 26, "Clean Hit": 18, "Graze/Exchange": 8}.get(hit.tier, 8))
					if hit.tier in ["Clean Hit", "Guard Break"] or bool(hit.get("structure_break", false)):
						var def_was_striking: bool = str(defender.get("state", "READY")) == "ACTION" and defender.move in STRIKES and not bool(defender.get("move_resolved", false))
						var def_rem := effective_tick(1 - i, str(defender.move)) - int(defender.get("state_tick", 0))
						if def_was_striking and def_rem >= 3:
							hit["interrupted"] = true
						defender.state = "HITSTUN"
						defender.hitstun = stun_f
						defender.state_tick = 0
						defender.move_resolved = true
						defender.anim_reaction = "Guard Break" if hit.tier == "Guard Break" else "Clean Hit"
						defender.combo_count = 0
						attacker.combo_count = int(attacker.get("combo_count", 0)) + 1
						hit["combo_count"] = int(attacker.combo_count)
						if i == 0 and int(defender.hp) > 0:
							hit_cancel_ready = true
							attacker.hit_cancel_at = int(attacker.state_tick) + 8
					elif hit.tier == "Graze/Exchange":
						defender.anim_reaction = "Graze/Exchange"

					if hit.tier in ["Clean Hit", "Guard Break"] and not bool(defender.get("wall_splatted", false)) and is_wall_splat_zone(defender.pos):
						defender.wall_splatted = true
						hit["wall_splat"] = true
						defender.hp = maxi(0, int(defender.hp) - 1)
						defender.posture = "Off-Balance"
						defender.hitstun = maxi(int(defender.hitstun), 24)
						var bounce_dir: Vector2 = -push_dir_2d
						defender.knockback_vel = bounce_dir * 0.11
						defender.pos = (defender.pos + bounce_dir * 0.55).clamp(-LIMIT, LIMIT)

				if int(defender.hp) == 0:
					defender.state = "KO"
					defender.anim_reaction = "KO"
					defender.move_resolved = true
					resolved[1 - i] = true
				if int(attacker.hp) == 0:
					attacker.state = "KO"
					attacker.anim_reaction = "KO"
					attacker.move_resolved = true
					resolved[i] = true
				contacts.append(hit)

		var splat_now := -1
		for i in 2:
			var sp := bool(units[i].get("wall_splatted", false))
			if sp and not prev_splatted[i]:
				splat_now = i
				prev_splatted[i] = true
		trace.append({
			"tick": elapsed,
			"pos": [units[0].pos, units[1].pos],
			"postures": [units[0].posture, units[1].posture],
			"states": [str(units[0].state), str(units[1].state)],
			"state_ticks": [int(units[0].state_tick), int(units[1].state_tick)],
			"moves": [str(units[0].move), str(units[1].move)],
			"reactions": [str(units[0].anim_reaction), str(units[1].anim_reaction)],
			"hitstun": [int(units[0].hitstun), int(units[1].hitstun)],
			"kb_speed": [units[0].knockback_vel.length(), units[1].knockback_vel.length()],
			"wall_splat": splat_now,
			"hit_count": contacts.size(),
		})

		# End segment when KO aftermath plays out OR when player reaches an actionable frame!
		if int(units[0].hp) == 0 or int(units[1].hp) == 0:
			if ko_tail < 0:
				ko_tail = 14
			else:
				ko_tail -= 1
				if ko_tail <= 0:
					break
			continue

		var p0 := units[0] as Dictionary
		var p0_actionable: bool = (
			str(p0.state) == "READY"
			or (str(p0.state) == "ACTION" and int(p0.state_tick) >= int(p0.move_iasa))
			or (int(p0.hit_cancel_at) > 0 and int(p0.state_tick) >= int(p0.hit_cancel_at))
		)
		if p0_actionable and elapsed >= 6:
			p0.state = "READY"
			p0.hit_cancel_at = -1
			break

	last_outcome_code = classify_outcome()
	if contacts.is_empty():
		combo_moves_used = [[], []]
		if int(units[1].get("hitstun", 0)) <= 0:
			units[0].combo_count = 0
	elif int(units[0].get("combo_count", 0)) == p_was_combo and int(units[1].get("hitstun", 0)) <= 0:
		units[0].combo_count = 0

	var enemy_rem := 0
	if str(units[1].state) == "HITSTUN":
		enemy_rem = int(units[1].hitstun)
	elif str(units[1].state) == "ACTION":
		enemy_rem = maxi(0, int(units[1].move_iasa) - int(units[1].state_tick))

	return {
		"outcome_code": last_outcome_code,
		"player_exec": exec0,
		"enemy_exec": exec1,
		"contacts": contacts.duplicate(true),
		"start_pos": start_positions,
		"end_pos": [units[0].pos, units[1].pos],
		"facing": facing_dirs,
		"moves": [str(units[0].move), str(units[1].move)],
		"follow_clips": ["", ""],
		"frame_adv": enemy_rem,
		"enemy_state": str(units[1].state),
		"enemy_hitstun": int(units[1].hitstun),
		"trace": trace,
	}


func simulate_ghost_preview(player_move: String, enemy_move: String, max_ticks: int = 36) -> Dictionary:
	# Pure deterministic animated preview (1.5x looping Ghost) — NEVER touches live rng or units!
	var tmp = get_script().new(1)
	tmp.units = [units[0].duplicate(true), units[1].duplicate(true)]
	tmp.combo_moves_used = [combo_moves_used[0].duplicate(), combo_moves_used[1].duplicate()]
	var seg: Dictionary = tmp.simulate_segment(player_move, enemy_move, true, max_ticks)
	var frames: Array = seg.get("trace", [])
	var first_hit_tick := -1
	var p_hits := false
	var e_hits := false
	var p_hit_tick := -1
	var e_hit_tick := -1
	for c in seg.contacts:
		var a_idx := int(c.attacker)
		var ct := int(c.tick)
		if first_hit_tick < 0:
			first_hit_tick = ct
		if a_idx == 0 and not p_hits:
			p_hits = true
			p_hit_tick = ct
		elif a_idx == 1 and not e_hits:
			e_hits = true
			e_hit_tick = ct

	var adv := int(seg.get("frame_adv", 0))
	var label := "NEUTRAL"
	var kind := "neutral"
	var enemy_stunned := str(units[1].get("state", "READY")) == "HITSTUN"
	if p_hits and not e_hits:
		if enemy_stunned:
			label = "COMBO HIT @%dF · +%dF" % [p_hit_tick, adv]
		elif bool(tmp.units[0].get("ducked_high", false)):
			label = "DUCK COUNTER @%dF" % p_hit_tick
		elif enemy_move == GUARD and not enemy_busy_check(units[1]):
			label = "VS GUARD @%dF" % p_hit_tick
			kind = "trade"
		else:
			label = "HIT @%dF · +%dF" % [p_hit_tick, adv]
		if kind != "trade":
			kind = "win"
	elif e_hits and not p_hits:
		if player_move == GUARD:
			label = "BLOCK / PARRY @%dF" % e_hit_tick
			kind = "neutral"
		else:
			label = "HIT BY FOE @%dF" % e_hit_tick
			kind = "danger"
	elif p_hits and e_hits:
		var diff := e_hit_tick - p_hit_tick
		if diff >= 3:
			label = "INTERRUPT @%dF · +%dF" % [p_hit_tick, adv]
			kind = "win"
		elif diff <= -3:
			label = "OUTSPED @%dF" % e_hit_tick
			kind = "danger"
		else:
			label = "TRADE @%dF" % first_hit_tick
			kind = "trade"
	elif bool(tmp.units[0].get("ducked_high", false)):
		label = "DUCKS HIGH · +%dF" % adv
		kind = "win"
	elif bool(tmp.units[0].get("evaded_next", false)):
		label = "EVADES · +%dF" % adv
		kind = "win"
	elif adv > 0:
		label = "ADVANTAGE · +%dF" % adv
		kind = "win"
	elif player_move in STRIKES:
		label = "WHIFF · OUT OF REACH"

	var hold_idx := mini(maxi(0, (first_hit_tick + 5 if first_hit_tick > 0 else frames.size() - 1)), maxi(0, frames.size() - 1))
	var contact_pos: Array = frames[hold_idx].pos if not frames.is_empty() else [units[0].pos, units[1].pos]
	return {
		"label": label,
		"kind": kind,
		"p_hits": p_hits,
		"e_hits": e_hits,
		"first_hit_tick": first_hit_tick,
		"hold_idx": hold_idx,
		"frame_adv": adv,
		"contact_tick": first_hit_tick if first_hit_tick > 0 else maxi(1, hold_idx + 1),
		"contact_pos": contact_pos,
		"p_facing": seg.facing[0],
		"e_facing": seg.facing[1],
		"frames": frames,
		"moves": seg.moves,
	}


static func enemy_busy_check(u: Dictionary) -> bool:
	return str(u.get("state", "READY")) in ["ACTION", "HITSTUN"]


func begin() -> void:
	elapsed = 0
	resolved = [false, false]
	contacts = []
	last_exec = [{}, {}]
	last_outcome_code = "NEUTRAL"
	hit_cancel_ready = false
	for i in 2:
		var u: Dictionary = units[i]
		u.start = u.pos
		u.knockback_vel = Vector2.ZERO
		u.kb_offset = Vector2.ZERO
		u.wall_splatted = false
		u.evaded_last = bool(u.get("evaded_next", false))
		u.evaded_next = false
		u.ducked_high = false
		u.facing = u.pos.direction_to(units[1 - i].pos)
		if u.facing == Vector2.ZERO:
			u.facing = Vector2.RIGHT if i == 0 else Vector2.LEFT


func commit(player: String, enemy: String) -> void:
	for i in 2:
		var u: Dictionary = units[i]
		u.move = [player, enemy][i]
		if u.move == "":
			u.move = HASTY
		u.before = u.posture
		match u.move:
			HASTY:
				u.posture = "Forward" if u.before == "Stable" else "Off-Balance"
				u.stance = "OFF-BALANCE"
			GUARD, "Left", "Right", ROLL:
				u.posture = "Stable"
				u.stance = "ORTHODOX"
			SWEEP, SLIDE:
				u.posture = "Forward"
				u.stance = "CROUCH"
			CROSS, HOOK, ROUNDHOUSE:
				u.posture = "Forward"
				u.stance = "SOUTHPAW" if str(u.get("stance", "ORTHODOX")) == "ORTHODOX" else "ORTHODOX"
			_:
				u.posture = "Forward"


func roll_execution(i: int) -> Dictionary:
	var u: Dictionary = units[i]
	var info := move_check_info(u, u.move)
	var roll := Relics.roll_2d6(rng, "loaded_bones" in u.get("relics", []))
	var dice: Array = roll[1]
	var sum_2d6: int = int(roll[0])
	var total: int = sum_2d6 + int(info.mod)
	var is_nat12: bool = int(dice[0]) == 6 and int(dice[1]) == 6
	var is_nat2: bool = int(dice[0]) == 1 and int(dice[1]) == 1
	var dc: int = int(info.dc)

	var tier := "PASS"
	var clash_mod := 0
	if is_nat12:
		tier = "CRITICAL"
		clash_mod = 3
		u.posture = "Stable"
	elif is_nat2 or total <= dc - 3:
		if "drunken_stance" in u.get("relics", []):
			tier = "CRITICAL"
			clash_mod = 2
		else:
			tier = "FUMBLE"
			clash_mod = -3
			u.posture = "Off-Balance"
	elif total < dc:
		tier = "PARTIAL"
		clash_mod = -1
		if u.posture == "Stable":
			u.posture = "Forward"

	var result := {
		"move": u.move,
		"dice": dice,
		"sum": sum_2d6,
		"stat": info.stat,
		"stat_val": info.stat_val,
		"bonus": info.bonus,
		"mod": info.mod,
		"total": total,
		"dc": dc,
		"pct": info.pct,
		"tier": tier,
		"clash_mod": clash_mod,
	}
	last_exec[i] = result
	return result


func advance() -> void:
	elapsed += 1
	var t := smoothstep(0, 14, elapsed)
	var distance: float = units[0].start.distance_to(units[1].start)
	for i in 2:
		var u: Dictionary = units[i]
		var delta := Vector2.ZERO
		var exec_tier: String = str(last_exec[i].get("tier", "PASS")) if last_exec[i] is Dictionary else "PASS"
		var move_scale := 0.35 if exec_tier == "FUMBLE" else 1.0
		if u.move in ["Left", "Right"]:
			delta.y = (-0.95 if u.move == "Left" else 0.95) * move_scale
		elif u.move == ROLL:
			var roll_dir := -1.0 if u.start.y >= 0.0 else 1.0
			delta.y = roll_dir * 1.15 * move_scale
		elif u.move == STEP:
			delta = u.facing * clampf((distance - 1.2) * 0.5, 0, 1.5) * move_scale
		elif u.move in [RUSH, SLIDE]:
			delta = u.facing * clampf((distance - 1.15) * 0.72, 0.25, 1.35) * move_scale
		var kb_vel: Vector2 = u.get("knockback_vel", Vector2.ZERO)
		var kb_off: Vector2 = u.get("kb_offset", Vector2.ZERO)
		if kb_vel.length_squared() > 0.00001:
			kb_off += kb_vel
			kb_vel *= 0.78
			if kb_vel.length() < 0.004:
				kb_vel = Vector2.ZERO
		var next_pos: Vector2 = (u.start + delta * t + kb_off).clamp(-LIMIT, LIMIT)
		# Dynamic Wall-Splat during knockback slide into arena boundary
		if kb_vel.length() > 0.035 and not bool(u.get("wall_splatted", false)) and is_wall_splat_zone(next_pos):
			u.wall_splatted = true
			u.hp = maxi(0, int(u.hp) - 1)
			u.posture = "Off-Balance"
			var bounce := -kb_vel.normalized()
			kb_off += bounce * 0.42
			kb_vel = bounce * 0.11
			next_pos = (u.start + delta * t + kb_off).clamp(-LIMIT, LIMIT)
			if not contacts.is_empty():
				contacts[-1]["wall_splat"] = true
		u.kb_offset = kb_off
		u.knockback_vel = kb_vel
		u.pos = next_pos


func preview_endpoint(i: int, move_name: String) -> Vector2:
	var u: Dictionary = units[i]
	var opp: Dictionary = units[1 - i]
	var distance: float = u.pos.distance_to(opp.pos)
	var facing: Vector2 = u.pos.direction_to(opp.pos)
	if facing == Vector2.ZERO:
		facing = Vector2.RIGHT if i == 0 else Vector2.LEFT
	var delta := Vector2.ZERO
	if move_name in ["Left", "Right"]:
		delta.y = -0.95 if move_name == "Left" else 0.95
	elif move_name == ROLL:
		var roll_dir := -1.0 if u.pos.y >= 0.0 else 1.0
		delta.y = roll_dir * 1.15
	elif move_name == STEP:
		delta = facing * clampf((distance - 1.2) * 0.5, 0, 1.5)
	elif move_name in [RUSH, SLIDE]:
		delta = facing * clampf((distance - 1.15) * 0.72, 0.25, 1.35)
	return (u.pos + delta).clamp(-LIMIT, LIMIT)


func preview_spatial_matchup(player_move: String, enemy_move: String) -> Dictionary:
	# Pure spatial & frame-speed preview (never touches rng or leaks dice rolls).
	var p_copy: Dictionary = units[0].duplicate(true)
	var e_copy: Dictionary = units[1].duplicate(true)
	var tmp = get_script().new(1)
	tmp.units = [p_copy, e_copy]
	tmp.begin()
	tmp.commit(player_move, enemy_move)
	# Force clean PASS execution so preview strictly represents spatial + speed matchup.
	tmp.last_exec = [{"tier": "PASS"}, {"tier": "PASS"}]

	var first_hit_tick := -1
	var p_hits := false
	var e_hits := false
	var p_hit_tick := -1
	var e_hit_tick := -1
	var p_ducked := false
	var p_evaded := false
	var e_evaded := false
	var contact_pos := [tmp.units[0].pos, tmp.units[1].pos]
	var peak_tick := 20

	if player_move in STRIKES:
		peak_tick = int(STRIKES[player_move].tick)
	elif enemy_move in STRIKES:
		peak_tick = int(STRIKES[enemy_move].tick)

	for _t in 36:
		tmp.advance()
		var h0: bool = tmp.can_hit(0)
		var h1: bool = tmp.can_hit(1)
		if h0 and not p_hits:
			p_hits = true
			p_hit_tick = tmp.elapsed
			if first_hit_tick < 0:
				first_hit_tick = tmp.elapsed
				contact_pos = [tmp.units[0].pos, tmp.units[1].pos]
		if h1 and not e_hits:
			e_hits = true
			e_hit_tick = tmp.elapsed
			if first_hit_tick < 0:
				first_hit_tick = tmp.elapsed
				contact_pos = [tmp.units[0].pos, tmp.units[1].pos]
		if tmp.elapsed == peak_tick and first_hit_tick < 0:
			contact_pos = [tmp.units[0].pos, tmp.units[1].pos]
		if tmp.active(0) and not h0 and e_copy.move in ["Left", "Right", ROLL, SLIDE]:
			e_evaded = true
		if tmp.active(1) and not h1 and p_copy.move in ["Left", "Right", ROLL, SLIDE]:
			p_evaded = true
			if STRIKES[enemy_move].get("high", false) and p_copy.move == SLIDE:
				p_ducked = true

	var p_spd := effective_tick(0, player_move)
	var e_spd := effective_tick(1, enemy_move)
	var label := "NEUTRAL"
	var kind := "neutral"
	if p_hits and e_hits:
		var delta_f := e_hit_tick - p_hit_tick
		if delta_f >= 3:
			label = "INTERRUPT · FASTER %dF" % delta_f
			kind = "win"
		elif delta_f <= -3:
			label = "OUTSPED · SLOWER %dF" % (-delta_f)
			kind = "danger"
		else:
			label = "TRADE · SIMULTANEOUS"
			kind = "trade"
	elif p_hits and not e_hits:
		if p_ducked:
			label = "DUCK COUNTER · HIGH EVADED"
			kind = "win"
		elif p_evaded:
			label = "EVADE + HIT"
			kind = "win"
		elif enemy_move == GUARD:
			label = "VS GUARD · BREAK TEST"
			kind = "trade"
		else:
			label = "CLEAN OPENING · HIT"
			kind = "win"
	elif e_hits and not p_hits:
		if player_move in ["Left", "Right"] and enemy_move == HOOK:
			label = "CAUGHT BY WIDE HOOK"
			kind = "danger"
		elif player_move == GUARD:
			label = "BLOCK / PARRY CHECK"
			kind = "neutral"
		else:
			label = "DANGER · OPPONENT HITS"
			kind = "danger"
	elif p_ducked:
		label = "DUCKS HIGH · NO HIT"
		kind = "win"
	elif p_evaded:
		label = "EVADES · NO HIT"
		kind = "win"
	elif player_move in STRIKES or enemy_move in STRIKES:
		label = "OUT OF REACH · WHIFF"
		kind = "neutral"

	return {
		"label": label,
		"kind": kind,
		"p_hits": p_hits,
		"e_hits": e_hits,
		"p_tick": p_spd,
		"e_tick": e_spd,
		"contact_tick": first_hit_tick if first_hit_tick > 0 else peak_tick,
		"contact_pos": contact_pos,
		"p_facing": tmp.units[0].facing,
		"e_facing": tmp.units[1].facing,
		"p_height": ("HIGH" if STRIKES[player_move].get("high", false) else "LOW/MID") if player_move in STRIKES else "NONE",
		"e_height": ("HIGH" if STRIKES[enemy_move].get("high", false) else "LOW/MID") if enemy_move in STRIKES else "NONE",
	}


func effective_tick(i: int, move_name: String) -> int:
	if not (move_name in STRIKES):
		return 0
	var base := int(STRIKES[move_name].tick)
	# Off-Balance fighters lose 4 frames of startup speed (clear tactical carryover).
	if str(units[i].get("before", units[i].get("posture", "Stable"))) == "Off-Balance":
		return base + 4
	return base


func active(i: int) -> bool:
	var move: String = units[i].move
	var exec_tier: String = str(last_exec[i].get("tier", "PASS")) if last_exec[i] is Dictionary else "PASS"
	if exec_tier == "FUMBLE":
		return false
	return move in STRIKES and elapsed == effective_tick(i, move) and not resolved[i]


func can_hit(i: int) -> bool:
	if not active(i):
		return false
	var a: Dictionary = units[i]
	var d: Dictionary = units[1 - i]
	var d_exec: String = str(last_exec[1 - i].get("tier", "PASS")) if last_exec[1 - i] is Dictionary else "PASS"
	if d.move == ROLL and d_exec != "FUMBLE":
		return false
	var shape: Dictionary = STRIKES[a.move]
	if shape.get("high", false) and d.move == SLIDE and d_exec != "FUMBLE":
		return false
	var gap: Vector2 = d.pos - a.pos
	var distance := gap.dot(a.facing)
	return distance >= 0 and distance <= shape.reach and absf(gap.cross(a.facing)) <= shape.width


func note_evasions(hits: Array) -> void:
	for i in 2:
		if active(i) and not (i in hits):
			var attacker: Dictionary = units[i]
			var defender: Dictionary = units[1 - i]
			if defender.move in ["Left", "Right", ROLL, SLIDE]:
				defender.evaded_next = true
				defender.structure = maxi(0, int(defender.get("structure", 0)) - 18)
				if STRIKES[attacker.move].get("high", false) and defender.move == SLIDE:
					defender.ducked_high = true


func _drop_posture(posture: String) -> String:
	match posture:
		"Stable":
			return "Forward"
		"Forward":
			return "Off-Balance"
		_:
			return "Off-Balance"


func _check(i: int) -> Dictionary:
	var a: Dictionary = units[i]
	var d: Dictionary = units[1 - i]
	var shape: Dictionary = STRIKES[a.move]
	var guard: bool = d.move == GUARD
	var hasty: bool = d.move == HASTY
	var move_mod: int = int(shape.get("force_mod", 0))
	if a.move == SWEEP:
		move_mod += int(a.bonus)
	var bonuses: Dictionary = a.get("move_bonuses", {})
	move_mod += int(bonuses.get(a.move, 0))
	var exec_a: Dictionary = last_exec[i] if last_exec[i] is Dictionary else {}
	var exec_d: Dictionary = last_exec[1 - i] if last_exec[1 - i] is Dictionary else {}
	var atk_exec_mod: int = int(exec_a.get("clash_mod", 0))
	var def_exec_mod: int = int(exec_d.get("clash_mod", 0))
	var atk_mod: int = int(a.force) + move_mod + atk_exec_mod + Relics.attack_mod(a, d, DEFENSE)
	var def_mod: int = int(d.agility) + def_exec_mod + Relics.defense_mod(d, guard, DEFENSE)

	var atk_sum: int = int(exec_a.get("sum", 7))
	var def_sum: int = int(exec_d.get("sum", 7))
	var atk_dice: Array = exec_a.get("dice", [4, 3])
	var def_dice: Array = exec_d.get("dice", [4, 3])
	var atk_total: int = atk_sum + atk_mod
	var def_total: int = def_sum + def_mod
	var margin: int = atk_total - def_total

	var tier := TIERS.back() as Array
	for row in TIERS:
		if margin >= row[0]:
			tier = row
			break
	var tier_name: String = str(tier[1])
	var pip_dmg: int = int(tier[2])
	var next_posture: String = str(tier[3])

	# Discrete Pip HP rules
	if tier_name == "Graze/Exchange":
		if str(d.get("before", "Stable")) == "Off-Balance":
			pip_dmg = 1
			next_posture = "Off-Balance"
		else:
			next_posture = _drop_posture(str(d.get("posture", "Stable")))
	elif guard and not ("glass_fang" in d.get("relics", [])):
		if tier_name == "Guard Break":
			pip_dmg = 1
		elif tier_name == "Clean Hit":
			pip_dmg = 0
			tier_name = "Graze/Exchange"
			next_posture = _drop_posture(str(d.get("posture", "Stable")))
	elif hasty and tier_name == "Clean Hit":
		next_posture = "Off-Balance"

	var hit := {
		"attacker": i,
		"move": a.move,
		"margin": margin,
		"tier": tier_name,
		"damage": pip_dmg,
		"posture": next_posture,
		"tick": elapsed,
		"math": "%d+%d%+d vs %d+%d%+d" % [atk_dice[0], atk_dice[1], atk_mod, def_dice[0], def_dice[1], def_mod],
		"atk_dice": atk_dice,
		"def_dice": def_dice,
		"atk_mod": atk_mod,
		"def_mod": def_mod,
	}
	Relics.apply_aftermath(hit, a, d)
	return hit


static func is_wall_splat_zone(pos: Vector2) -> bool:
	return absf(pos.x) >= 3.85 or absf(pos.y) >= 1.45


func resolve_tick(hits: Array) -> void:
	var batch := []
	for i in 2:
		if i in hits and active(i):
			batch.append(_check(i))
			resolved[i] = true
	for hit in batch:
		var i: int = hit.attacker
		var attacker: Dictionary = units[i]
		var defender: Dictionary = units[1 - i]
		var dmg: int = int(hit.damage)
		defender.hp = maxi(0, int(defender.hp) - dmg)
		var heal := int(hit.get("heal", 0))
		if heal > 0:
			attacker.hp = mini(int(attacker.get("max_hp", 6)), int(attacker.hp) + heal)
		var counter_dmg := int(hit.get("counter_damage", 0))
		if counter_dmg > 0:
			attacker.hp = maxi(0, int(attacker.hp) - counter_dmg)
		if hit.tier == "Parried Off-Balance":
			attacker.posture = "Off-Balance"
			attacker.structure = int(attacker.get("structure", 0)) + 40
			defender.structure = maxi(0, int(defender.get("structure", 0)) - 15)
			attacker.knockback_vel = -attacker.facing * 0.105
			if int(attacker.structure) >= MAX_STRUCTURE:
				attacker.structure = 0
				attacker.hp = maxi(0, int(attacker.hp) - 1)
				hit["structure_break"] = true
		else:
			# YOMI-style stale move scaling: repeating the same move boosts pushback 1.25x and trims pressure.
			var used: Array = combo_moves_used[i]
			var repeats := used.count(hit.move)
			used.append(hit.move)
			var stale_push := pow(1.25, float(repeats))
			var stale_struct := maxf(0.55, 1.0 - 0.15 * float(repeats))
			hit["stale_push"] = stale_push
			hit["stale_repeats"] = repeats

			var base_kb := float({"Guard Break": 0.24, "Clean Hit": 0.135, "Graze/Exchange": 0.045}.get(hit.tier, 0.045))
			var push_dir_2d: Vector2 = attacker.pos.direction_to(defender.pos)
			if push_dir_2d == Vector2.ZERO:
				push_dir_2d = attacker.facing
			defender.knockback_vel = push_dir_2d * (base_kb * stale_push)

			var s_gain := 22
			if hit.tier == "Guard Break":
				s_gain = 45
			elif hit.tier == "Clean Hit":
				s_gain = 28
			elif defender.move == GUARD:
				s_gain = 18
			s_gain = int(round(float(s_gain) * stale_struct))
			defender.structure = int(defender.get("structure", 0)) + s_gain
			if int(defender.structure) >= MAX_STRUCTURE:
				defender.structure = 0
				defender.posture = "Off-Balance"
				defender.hp = maxi(0, int(defender.hp) - 1)
				hit["structure_break"] = true
				defender.knockback_vel = push_dir_2d * (0.26 * stale_push)
			elif defender.move != HASTY and defender.posture != "Off-Balance":
				if not (defender.move == GUARD and "iron_root" in defender.get("relics", [])):
					if hit.posture == "Off-Balance" and int(defender.get("grit", 2)) >= 4 and not bool(defender.get("poise_used", false)):
						defender.poise_used = true
						defender.posture = "Forward"
					else:
						defender.posture = hit.posture
			# Hit-Cancel window opens on Clean Hit / Guard Break so attacker can chain immediately!
			if i == 0 and hit.tier in ["Clean Hit", "Guard Break"] and int(defender.hp) > 0:
				hit_cancel_ready = true
			# Wall-Splat: knocking a foe already at the arena boundary deals +1 Pip and bounces back.
			if hit.tier in ["Clean Hit", "Guard Break"] and not bool(defender.get("wall_splatted", false)) and is_wall_splat_zone(defender.pos):
				defender.wall_splatted = true
				hit["wall_splat"] = true
				defender.hp = maxi(0, int(defender.hp) - 1)
				defender.posture = "Off-Balance"
				var bounce_dir: Vector2 = -push_dir_2d
				defender.kb_offset = defender.get("kb_offset", Vector2.ZERO) + bounce_dir * 0.55
				defender.knockback_vel = bounce_dir * 0.11
				defender.pos = (defender.pos + bounce_dir * 0.55).clamp(-LIMIT, LIMIT)
		if int(defender.hp) == 0:
			resolved[1 - i] = true
		if int(attacker.hp) == 0:
			resolved[i] = true
		# Scheme B: Faster Clean Hit / Guard Break interrupts a slower opponent strike (>=3F later).
		if hit.tier in ["Clean Hit", "Guard Break"] and defender.move in STRIKES and not resolved[1 - i]:
			var def_tick := effective_tick(1 - i, defender.move)
			if def_tick - elapsed >= 3:
				hit["interrupted"] = true
				resolved[1 - i] = true
		contacts.append(hit)


func classify_outcome() -> String:
	if int(units[0].hp) == 0 or int(units[1].hp) == 0:
		return "KO"
	if contacts.size() >= 2:
		return "TRADE"
	if contacts.size() == 1:
		var h: Dictionary = contacts[0]
		if h.tier == "Guard Break":
			return "GUARD_BREAK"
		if h.tier == "Parried Off-Balance":
			return "PARRIED"
		if bool(units[h.attacker].get("ducked_high", false)):
			return "DUCK_COUNTER"
		if h.tier == "Clean Hit":
			return "CLEAN_HIT"
		return "GRAZE"
	if str(last_exec[0].get("tier", "PASS")) == "FUMBLE":
		return "FUMBLE"
	if units[0].move in STRIKES or units[1].move in STRIKES:
		return "WHIFF"
	return "NEUTRAL"


func simulate_beat(player_move: String, enemy_move: String) -> Dictionary:
	begin()
	commit(player_move, enemy_move)
	var exec0 := roll_execution(0)
	var exec1 := roll_execution(1)
	var start_positions := [units[0].pos, units[1].pos]
	var facing_dirs := [units[0].facing, units[1].facing]
	var trace := []
	var prev_splatted := [false, false]
	for _t in 45:
		advance()
		var hits := []
		for i in 2:
			if can_hit(i):
				hits.append(i)
		note_evasions(hits)
		if hits:
			resolve_tick(hits)
		var splat_now := -1
		for i in 2:
			var sp := bool(units[i].get("wall_splatted", false))
			if sp and not prev_splatted[i]:
				splat_now = i
				prev_splatted[i] = true
		trace.append({
			"tick": elapsed,
			"pos": [units[0].pos, units[1].pos],
			"postures": [units[0].posture, units[1].posture],
			"kb_speed": [units[0].knockback_vel.length(), units[1].knockback_vel.length()],
			"wall_splat": splat_now,
			"hit_count": contacts.size(),
		})
	last_outcome_code = classify_outcome()
	# Reset combo move scaling when no hit lands on the Exchange.
	if contacts.is_empty():
		combo_moves_used = [[], []]
	# Real combo follow-ups belong to Hit-Cancel / Continuous Timeline rather than fake visual-only clips.
	var follow_clips := ["", ""]
	return {
		"outcome_code": last_outcome_code,
		"player_exec": exec0,
		"enemy_exec": exec1,
		"contacts": contacts.duplicate(true),
		"start_pos": start_positions,
		"end_pos": [units[0].pos, units[1].pos],
		"facing": facing_dirs,
		"moves": [units[0].move, units[1].move],
		"follow_clips": follow_clips,
		"trace": trace,
	}


func simulate(player: String, enemy: String) -> Array:
	return simulate_beat(player, enemy).contacts
