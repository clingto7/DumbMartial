extends RefCounted

const JAB = "Straight Jab"
const SWEEP = "Low Sweep"
const GUARD = "Guard"
const HASTY = "Hasty Guard"
const STEP = "Step-In"
const MOVES = [JAB, SWEEP, GUARD, "Left", "Right", STEP]
const LIMIT = Vector2(5, 2.4)
const STRIKES = {
	JAB: {"reach": 1.96, "width": 0.44, "tick": 18},
	SWEEP: {"reach": 2.1, "width": 1.16, "tick": 26},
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
		units.append({"hp": 100, "force": 3, "agility": 3, "posture": "Stable",
			"pos": Vector2(-.86 if i == 0 else .86, 0), "move": "", "bonus": 0})
	begin()

func begin() -> void:
	elapsed = 0
	resolved = [false, false]
	contacts = []
	for i in 2:
		var u: Dictionary = units[i]
		u.start = u.pos
		u.facing = u.pos.direction_to(units[1-i].pos)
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
			HASTY: u.posture = "Forward" if u.before == "Stable" else "Off-Balance"
			GUARD, "Left", "Right": u.posture = "Stable"
			_: u.posture = "Forward"

func advance() -> void:
	elapsed += 1
	var t := smoothstep(0, 14, elapsed)
	for u in units:
		var delta := Vector2.ZERO
		if u.move in ["Left","Right"]:
			delta.y = -.95 if u.move == "Left" else .95
		elif u.move == STEP:
			var distance: float = units[0].start.distance_to(units[1].start)
			delta = u.facing * clampf((distance - 1.2) * .5, 0, 1.5)
		u.pos = (u.start + delta * t).clamp(-LIMIT, LIMIT)

func active(i: int) -> bool:
	var move: String = units[i].move
	return move in STRIKES and elapsed == STRIKES[move].tick and not resolved[i]

func _roll(attribute: int) -> Array:
	var a := rng.randi_range(1,6)
	var b := rng.randi_range(1,6)
	return [a+b+attribute, "%d+%d%+d" % [a,b,attribute]]

func _check(i: int) -> Dictionary:
	var a: Dictionary = units[i]
	var d: Dictionary = units[1-i]
	var guard: bool = d.move == GUARD
	var attack := _roll(a.force + (a.bonus if a.move == SWEEP else 0) + DEFENSE[a.before])
	var defense := _roll(d.agility + DEFENSE[d.before] + (3 if guard else 0))
	var margin: int = attack[0] - defense[0]
	var tier := TIERS.back() as Array
	for row in TIERS:
		if margin >= row[0]:
			tier = row
			break
	var damage: int = tier[2]
	if guard or d.move == HASTY:
		damage = roundi(damage * (.3 if guard else .65))
	return {"attacker": i, "move": a.move, "margin": margin, "tier": tier[1],
		"damage": damage, "posture": tier[3], "tick": elapsed,
		"math": "F %s vs A %s" % [attack[1],defense[1]]}

# Evaluate the complete tick before applying either Fighter's consequences.
func resolve_tick(hits: Array) -> void:
	var batch := []
	for i in 2:
		if i in hits and active(i):
			batch.append(_check(i))
			resolved[i] = true
	for hit in batch:
		var i: int = hit.attacker
		var defender: Dictionary = units[1-i]
		defender.hp = maxi(0, defender.hp - hit.damage)
		if hit.tier == "Parried Off-Balance":
			units[i].posture = "Off-Balance"
		elif defender.move != HASTY and defender.posture != "Off-Balance":
			defender.posture = hit.posture
		if defender.hp == 0:
			resolved[1-i] = true
		contacts.append(hit)

func simulate(player: String, enemy: String) -> Array:
	begin()
	commit(player, enemy)
	for tick in 26:
		advance()
		var hits := []
		for i in 2:
			if active(i):
				var a: Dictionary = units[i]
				var gap: Vector2 = units[1-i].pos - a.pos
				var shape: Dictionary = STRIKES[a.move]
				var distance := gap.dot(a.facing)
				if distance >= 0 and distance <= shape.reach and absf(gap.cross(a.facing)) <= shape.width:
					hits.append(i)
		resolve_tick(hits)
	return contacts
