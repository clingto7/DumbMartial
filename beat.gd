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

const MOVES = [JAB, SWEEP, GUARD, "Left", "Right", STEP]
const EXPANDED_MOVES = [CROSS, HOOK, RUSH, SLIDE, ROLL]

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
}

const LIMIT = Vector2(5, 2.4)
const STRIKES = {
	JAB: {"reach": 1.96, "width": 0.44, "tick": 18, "high": true, "force_mod": 0, "dmg_bonus": 0},
	SWEEP: {"reach": 2.1, "width": 1.16, "tick": 26, "high": false, "force_mod": 0, "dmg_bonus": 0},
	CROSS: {"reach": 2.04, "width": 0.48, "tick": 22, "high": true, "force_mod": 2, "dmg_bonus": 0},
	HOOK: {"reach": 1.98, "width": 1.24, "tick": 21, "high": false, "force_mod": 1, "dmg_bonus": 0},
	RUSH: {"reach": 2.12, "width": 0.62, "tick": 20, "high": false, "force_mod": 1, "dmg_bonus": 0},
	SLIDE: {"reach": 2.12, "width": 0.72, "tick": 24, "high": false, "force_mod": 0, "dmg_bonus": 0},
}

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


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	for i in 2:
		units.append({
			"hp": 6,
			"max_hp": 6,
			"force": 3,
			"agility": 3,
			"insight": 2,
			"grit": 2,
			"poise_used": false,
			"posture": "Stable",
			"pos": Vector2(-0.86 if i == 0 else 0.86, 0),
			"move": "",
			"bonus": 0,
			"move_bonuses": {},
			"relics": [],
			"evaded_last": false,
			"evaded_next": false,
			"ducked_high": false,
		})
	begin()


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


func begin() -> void:
	elapsed = 0
	resolved = [false, false]
	contacts = []
	last_exec = [{}, {}]
	last_outcome_code = "NEUTRAL"
	for i in 2:
		var u: Dictionary = units[i]
		u.start = u.pos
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
			GUARD, "Left", "Right", ROLL:
				u.posture = "Stable"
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
		u.pos = (u.start + delta * t).clamp(-LIMIT, LIMIT)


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


func active(i: int) -> bool:
	var move: String = units[i].move
	var exec_tier: String = str(last_exec[i].get("tier", "PASS")) if last_exec[i] is Dictionary else "PASS"
	if exec_tier == "FUMBLE":
		return false
	return move in STRIKES and elapsed == STRIKES[move].tick and not resolved[i]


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
		elif defender.move != HASTY and defender.posture != "Off-Balance":
			if not (defender.move == GUARD and "iron_root" in defender.get("relics", [])):
				if hit.posture == "Off-Balance" and int(defender.get("grit", 2)) >= 4 and not bool(defender.get("poise_used", false)):
					defender.poise_used = true
					defender.posture = "Forward"
				else:
					defender.posture = hit.posture
		if int(defender.hp) == 0:
			resolved[1 - i] = true
		if int(attacker.hp) == 0:
			resolved[i] = true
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
	for _t in 45:
		advance()
		var hits := []
		for i in 2:
			if can_hit(i):
				hits.append(i)
		note_evasions(hits)
		if hits:
			resolve_tick(hits)
		trace.append({
			"tick": elapsed,
			"pos": [units[0].pos, units[1].pos],
			"postures": [units[0].posture, units[1].posture],
			"hit_count": contacts.size(),
		})
	last_outcome_code = classify_outcome()
	return {
		"outcome_code": last_outcome_code,
		"player_exec": exec0,
		"enemy_exec": exec1,
		"contacts": contacts.duplicate(true),
		"start_pos": start_positions,
		"end_pos": [units[0].pos, units[1].pos],
		"facing": facing_dirs,
		"moves": [units[0].move, units[1].move],
		"trace": trace,
	}


func simulate(player: String, enemy: String) -> Array:
	return simulate_beat(player, enemy).contacts
