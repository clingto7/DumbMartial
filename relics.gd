extends RefCounted

const CATALOG: Dictionary = {
	"drunken_stance": {
		"id": "drunken_stance",
		"name": "Drunken Stance",
		"tag": "OFF-BALANCE = +3F",
		"desc": "Off-Balance grants +3 Force on attack Checks instead of -3 (defense stays -3).",
	},
	"loaded_bones": {
		"id": "loaded_bones",
		"name": "Loaded Bones",
		"tag": "REROLL 1s",
		"desc": "Reroll any natural 1 on your 2d6 Check dice once per roll.",
	},
	"corner_crusher": {
		"id": "corner_crusher",
		"name": "Corner Crusher",
		"tag": "WALL +2F/+10D",
		"desc": "Near Arena walls: +2 Force, +10 DMG, and Clean Hit leaves foe Off-Balance.",
	},
	"flow_state": {
		"id": "flow_state",
		"name": "Flow State",
		"tag": "EVADE -> +3F/+8D",
		"desc": "Evading an enemy strike empowers your next Beat strike with +3 Force and +8 DMG.",
	},
	"shadow_duck": {
		"id": "shadow_duck",
		"name": "Shadow Duck",
		"tag": "DUCK -> +4F",
		"desc": "When Low Slide ducks a high strike, gain +4 Force and force foe Off-Balance.",
	},
	"iron_root": {
		"id": "iron_root",
		"name": "Iron Root",
		"tag": "PARRY 12 DMG",
		"desc": "Guard never loses Posture; Parried Off-Balance deals 12 counter DMG.",
	},
	"glass_fang": {
		"id": "glass_fang",
		"name": "Glass Fang",
		"tag": "BREAK +14D/+8HP",
		"desc": "Guard Break deals +14 DMG and heals +8 HP, but Guard takes 55% DMG.",
	},
}

const ALL_IDS: Array[String] = [
	"drunken_stance",
	"loaded_bones",
	"corner_crusher",
	"flow_state",
	"shadow_duck",
	"iron_root",
	"glass_fang",
]


static func is_near_wall(pos: Vector2) -> bool:
	return absf(pos.x) >= 4.15 or absf(pos.y) >= 1.55


static func roll_2d6(rng: RandomNumberGenerator, has_loaded_bones: bool) -> Array:
	var a: int = rng.randi_range(1, 6)
	var b: int = rng.randi_range(1, 6)
	if has_loaded_bones:
		if a == 1:
			a = rng.randi_range(1, 6)
		if b == 1:
			b = rng.randi_range(1, 6)
	return [a + b, [a, b]]


static func attack_mod(attacker: Dictionary, defender: Dictionary, defense_table: Dictionary) -> int:
	var before: String = str(attacker.get("before", "Stable"))
	var relics: Array = attacker.get("relics", [])
	var mod: int = int(defense_table.get(before, 0))
	if "drunken_stance" in relics and before == "Off-Balance":
		mod = 3
	if "corner_crusher" in relics and is_near_wall(defender.get("pos", Vector2.ZERO)):
		mod += 2
	if "flow_state" in relics and bool(attacker.get("evaded_last", false)):
		mod += 3
	if "shadow_duck" in relics and bool(attacker.get("ducked_high", false)):
		mod += 4
	return mod


static func defense_mod(defender: Dictionary, is_guard: bool, defense_table: Dictionary) -> int:
	var before: String = str(defender.get("before", "Stable"))
	return int(defense_table.get(before, 0)) + (3 if is_guard else 0)


static func guard_multiplier(defender: Dictionary, is_guard: bool, is_hasty: bool) -> float:
	if is_guard:
		if "glass_fang" in defender.get("relics", []):
			return 0.55
		return 0.3
	if is_hasty:
		return 0.65
	return 1.0


static func apply_aftermath(hit: Dictionary, attacker: Dictionary, defender: Dictionary) -> void:
	hit["counter_damage"] = 0
	hit["heal"] = 0
	var attacker_relics: Array = attacker.get("relics", [])
	var defender_relics: Array = defender.get("relics", [])
	if int(hit.get("damage", 0)) > 0:
		if "corner_crusher" in attacker_relics and is_near_wall(defender.get("pos", Vector2.ZERO)):
			hit["damage"] = int(hit["damage"]) + 10
			if str(hit.get("tier", "")) == "Clean Hit":
				hit["posture"] = "Off-Balance"
		if "flow_state" in attacker_relics and bool(attacker.get("evaded_last", false)):
			hit["damage"] = int(hit["damage"]) + 8
		if "shadow_duck" in attacker_relics and bool(attacker.get("ducked_high", false)):
			hit["posture"] = "Off-Balance"
	if str(hit.get("tier", "")) == "Guard Break" and "glass_fang" in attacker_relics:
		hit["damage"] = int(hit.get("damage", 0)) + 14
		hit["heal"] = 8
	if str(hit.get("tier", "")) == "Parried Off-Balance" and str(defender.get("move", "")) == "Guard" and "iron_root" in defender_relics:
		hit["counter_damage"] = 12


static func is_empowered(unit: Dictionary, defender: Dictionary, move: String, strikes: Dictionary) -> bool:
	var relics: Array = unit.get("relics", [])
	if relics.is_empty():
		return false
	if move in strikes:
		if "flow_state" in relics and bool(unit.get("evaded_last", false)):
			return true
		if "drunken_stance" in relics and str(unit.get("posture", "Stable")) == "Off-Balance":
			return true
		if "corner_crusher" in relics and is_near_wall(defender.get("pos", Vector2.ZERO)):
			return true
		if "shadow_duck" in relics and move == "Low Slide":
			return true
	if move == "Guard" and "iron_root" in relics:
		return true
	return false
