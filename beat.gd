extends RefCounted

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
	GUARD: "+3 DEF",
	"Left": "DEPTH Z-",
	"Right": "DEPTH Z+",
	STEP: "CLOSE IN",
	CROSS: "+2F · +8 DMG",
	HOOK: "ANTI-STEP",
	RUSH: "DASH · +1F",
	SLIDE: "DUCKS HIGH",
	ROLL: "EVADE · CLEANSE",
}

const LIMIT = Vector2(5, 2.4)
const STRIKES = {
	JAB: {"reach": 1.96, "width": 0.44, "tick": 18, "high": true, "force_mod": 0, "dmg_bonus": 0},
	SWEEP: {"reach": 2.1, "width": 1.16, "tick": 26, "high": false, "force_mod": 0, "dmg_bonus": 0},
	CROSS: {"reach": 2.04, "width": 0.48, "tick": 22, "high": true, "force_mod": 2, "dmg_bonus": 8},
	HOOK: {"reach": 1.98, "width": 1.24, "tick": 21, "high": false, "force_mod": 1, "dmg_bonus": 4},
	RUSH: {"reach": 2.12, "width": 0.62, "tick": 20, "high": false, "force_mod": 1, "dmg_bonus": 4},
	SLIDE: {"reach": 2.12, "width": 0.72, "tick": 24, "high": false, "force_mod": 0, "dmg_bonus": 2},
}
const DEFENSE = {"Stable": 0, "Forward": -1, "Off-Balance": -3}
const TIERS = [
	[5, "Guard Break", 36, "Off-Balance"],
	[1, "Clean Hit", 24, "Forward"],
	[-2, "Graze/Exchange", 10, "Stable"],
	[-1000, "Parried Off-Balance", 0, "Stable"],
]

var units := []
var rng := RandomNumberGenerator.new()
var contacts := []
var elapsed := 0
var resolved := [false, false]


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	for i in 2:
		units.append({
			"hp": 100,
			"force": 3,
			"agility": 3,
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


func begin() -> void:
	elapsed = 0
	resolved = [false, false]
	contacts = []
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


func advance() -> void:
	elapsed += 1
	var t := smoothstep(0, 14, elapsed)
	var distance: float = units[0].start.distance_to(units[1].start)
	for u in units:
		var delta := Vector2.ZERO
		if u.move in ["Left", "Right"]:
			delta.y = -0.95 if u.move == "Left" else 0.95
		elif u.move == ROLL:
			var roll_dir := -1.0 if u.start.y >= 0.0 else 1.0
			delta.y = roll_dir * 1.15
		elif u.move == STEP:
			delta = u.facing * clampf((distance - 1.2) * 0.5, 0, 1.5)
		elif u.move in [RUSH, SLIDE]:
			delta = u.facing * clampf((distance - 1.15) * 0.72, 0.25, 1.35)
		u.pos = (u.start + delta * t).clamp(-LIMIT, LIMIT)


func active(i: int) -> bool:
	var move: String = units[i].move
	return move in STRIKES and elapsed == STRIKES[move].tick and not resolved[i]


func can_hit(i: int) -> bool:
	if not active(i):
		return false
	var a: Dictionary = units[i]
	var d: Dictionary = units[1 - i]
	if d.move == ROLL:
		return false
	var shape: Dictionary = STRIKES[a.move]
	if shape.get("high", false) and d.move == SLIDE:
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


func _check(i: int) -> Dictionary:
	var a: Dictionary = units[i]
	var d: Dictionary = units[1 - i]
	var shape: Dictionary = STRIKES[a.move]
	var guard: bool = d.move == GUARD
	var move_mod: int = int(shape.get("force_mod", 0))
	if a.move == SWEEP:
		move_mod += int(a.bonus)
	var bonuses: Dictionary = a.get("move_bonuses", {})
	move_mod += int(bonuses.get(a.move, 0))
	var atk_mod: int = a.force + move_mod + Relics.attack_mod(a, d, DEFENSE)
	var def_mod: int = d.agility + Relics.defense_mod(d, guard, DEFENSE)

	var atk_roll := Relics.roll_2d6(rng, "loaded_bones" in a.get("relics", []))
	var def_roll := Relics.roll_2d6(rng, "loaded_bones" in d.get("relics", []))
	var atk_dice: Array = atk_roll[1]
	var def_dice: Array = def_roll[1]
	var atk_total: int = int(atk_roll[0]) + atk_mod
	var def_total: int = int(def_roll[0]) + def_mod
	var margin: int = atk_total - def_total
	var tier := TIERS.back() as Array
	for row in TIERS:
		if margin >= row[0]:
			tier = row
			break
	var damage: int = tier[2]
	if damage > 0:
		damage += int(shape.get("dmg_bonus", 0))
	if guard or d.move == HASTY:
		damage = roundi(damage * Relics.guard_multiplier(d, guard, d.move == HASTY))
	var hit := {
		"attacker": i,
		"move": a.move,
		"margin": margin,
		"tier": tier[1],
		"damage": damage,
		"posture": tier[3],
		"tick": elapsed,
		"math": "F %d+%d%+d vs A %d+%d%+d" % [atk_dice[0], atk_dice[1], atk_mod, def_dice[0], def_dice[1], def_mod],
		"atk_dice": atk_dice,
		"def_dice": def_dice,
		"atk_mod": atk_mod,
		"def_mod": def_mod,
	}
	Relics.apply_aftermath(hit, a, d)
	return hit


# Evaluate the complete tick before applying either Fighter's consequences.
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
		defender.hp = maxi(0, defender.hp - int(hit.damage))
		var heal := int(hit.get("heal", 0))
		if heal > 0:
			attacker.hp = mini(100, attacker.hp + heal)
		var counter_dmg := int(hit.get("counter_damage", 0))
		if counter_dmg > 0:
			attacker.hp = maxi(0, attacker.hp - counter_dmg)
		if hit.tier == "Parried Off-Balance":
			attacker.posture = "Off-Balance"
		elif defender.move != HASTY and defender.posture != "Off-Balance":
			if not (defender.move == GUARD and "iron_root" in defender.get("relics", [])):
				defender.posture = hit.posture
		if defender.hp == 0:
			resolved[1 - i] = true
		if attacker.hp == 0:
			resolved[i] = true
		contacts.append(hit)


func simulate(player: String, enemy: String) -> Array:
	begin()
	commit(player, enemy)
	for tick in 26:
		advance()
		var hits := []
		for i in 2:
			if can_hit(i):
				hits.append(i)
		note_evasions(hits)
		resolve_tick(hits)
	return contacts
