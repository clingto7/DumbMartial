extends RefCounted

const Beat = preload("res://beat.gd")
const EnemyAi = preload("res://enemy_ai.gd")
const MoveCatalog = preload("res://move_catalog.gd")
const Relics = preload("res://relics.gd")

const UPGRADES := ["+1 Force · +1 Grit", "+1 Agility · +1 Insight", "+3 Low Sweep · +1 Insight"]
const PROFILES := [
	{
		"name": "NOVICE BRAWLER",
		"max_hp": 3,
		"force": 2,
		"agility": 2,
		"insight": 2,
		"grit": 2,
		"ai_style": "fixed",
		"relics": [],
		"visual": {
			"scale": 1.0,
			"style": "novice",
			"skin": Color("cfa07e"),
			"body": Color("b8a892"),
			"pants": Color("4a3b31"),
			"accent": Color("d94a38"),
			"wrap": Color("2b2320"),
			"hair": Color("231c18"),
		},
		"pattern": [Beat.JAB, Beat.SWEEP, Beat.GUARD, Beat.STEP, Beat.JAB, "Right", Beat.SWEEP, "Left"],
	},
	{
		"name": "IRON GUARD",
		"max_hp": 4,
		"force": 3,
		"agility": 3,
		"insight": 3,
		"grit": 3,
		"ai_style": "fixed",
		"relics": [],
		"visual": {
			"scale": 1.05,
			"style": "guard",
			"skin": Color("c49678"),
			"body": Color("6b7480"),
			"pants": Color("323942"),
			"accent": Color("e87838"),
			"wrap": Color("262930"),
			"hair": Color("1f2228"),
		},
		"pattern": [Beat.SWEEP, Beat.JAB, "Left", Beat.JAB, Beat.GUARD, Beat.SWEEP, Beat.STEP],
	},
	{
		"name": "IRON MASTER",
		"max_hp": 5,
		"force": 5,
		"agility": 3,
		"insight": 4,
		"grit": 4,
		"ai_style": "pressure",
		"relics": ["corner_crusher"],
		"visual": {
			"scale": 1.12,
			"style": "master",
			"skin": Color("b98468"),
			"body": Color("6e2228"),
			"pants": Color("24181b"),
			"accent": Color("f04b43"),
			"wrap": Color("1c1215"),
			"hair": Color("181418"),
		},
		"pattern": [Beat.CROSS, Beat.ELBOW, Beat.HOOK, Beat.SLIDE, Beat.RUSH, Beat.ROLL, Beat.ROUNDHOUSE],
	},
	{
		"name": "SHADOW DANCER",
		"max_hp": 5,
		"force": 4,
		"agility": 5,
		"insight": 5,
		"grit": 3,
		"ai_style": "evasive",
		"relics": ["flow_state"],
		"visual": {
			"scale": 0.94,
			"style": "shadow",
			"skin": Color("c9b3a3"),
			"body": Color("253447"),
			"pants": Color("182230"),
			"accent": Color("58b4f5"),
			"wrap": Color("101824"),
			"hair": Color("151924"),
		},
		"pattern": [Beat.SLIDE, Beat.ROUNDHOUSE, Beat.ROLL, Beat.FLURRY, Beat.JAB, "Left", Beat.SLIDE],
	},
	{
		"name": "GRAND CHAMPION",
		"max_hp": 8,
		"force": 6,
		"agility": 5,
		"insight": 5,
		"grit": 5,
		"ai_style": "adaptive",
		"relics": ["loaded_bones", "drunken_stance"],
		"visual": {
			"scale": 1.16,
			"style": "champion",
			"skin": Color("8f7363"),
			"body": Color("1f222e"),
			"pants": Color("14161f"),
			"accent": Color("f5c24b"),
			"wrap": Color("0d0b10"),
			"hair": Color("261e1a"),
		},
		"pattern": [Beat.FLURRY, Beat.ROUNDHOUSE, Beat.ELBOW, Beat.ROLL, Beat.RUSH, Beat.CROSS, Beat.SWEEP],
	},
]

const DRAFT_POOL := [
	{"move": Beat.CROSS, "slot": 0, "label": "Heavy Cross (+2F · High)"},
	{"move": Beat.HOOK, "slot": 1, "label": "Wide Hook (Anti-Step)"},
	{"move": Beat.RUSH, "slot": 5, "label": "Shoulder Rush (Dash · +1F)"},
	{"move": Beat.SLIDE, "slot": 1, "label": "Low Slide (Ducks High)"},
	{"move": Beat.ROLL, "slot": 2, "label": "Evasive Roll (Cleanse)"},
	{"move": Beat.ROUNDHOUSE, "slot": 1, "label": "Roundhouse Kick (High · +2F)"},
	{"move": Beat.ELBOW, "slot": 0, "label": "Elbow Strike (Fast 16F)"},
	{"move": Beat.FLURRY, "slot": 5, "label": "Flurry Combo (Insight · +1F)"},
	{"move": "Boxing Lead Jab", "slot": 0, "label": "Boxing Lead Jab (Ultra-Fast 14F)"},
	{"move": "Power Cross R", "slot": 0, "label": "Power Cross R (+3F · Crush)"},
	{"move": "Uppercut L", "slot": 0, "label": "Uppercut L (Chin · Anti-Duck)"},
	{"move": "Clinch Headbutt", "slot": 0, "label": "Clinch Headbutt (15F · +3F)"},
	{"move": "Side Kick R", "slot": 1, "label": "Side Kick R (Long Reach · Push)"},
	{"move": "Clinch Knee R", "slot": 1, "label": "Clinch Knee R (16F · Body +2F)"},
	{"move": "Flying Knee R", "slot": 1, "label": "Flying Knee R (Leap · +3F)"},
	{"move": "Spin Back Kick R", "slot": 1, "label": "Spin Back Kick R (Guard Break)"},
	{"move": "Shoulder Roll", "slot": 2, "label": "Shoulder Roll (Slip + High Shell)"},
	{"move": "Switch Pivot", "slot": 5, "label": "Switch Pivot (Angle Cut · Flip)"},
]

var fight := 1
var upgrade := ""
var result := ""
var beat
var initial_seed: int
var deck_rng := RandomNumberGenerator.new()
var relic_rng := RandomNumberGenerator.new()
var ai_rng := RandomNumberGenerator.new()

var deck_mode := false
var gauntlet := false
var player_force := 3
var player_agility := 3
var player_insight := 2
var player_grit := 2
var player_max_hp := 6
var player_bonus := 0
var player_move_bonuses := {}
var player_relics: Array[String] = []
var slots: Array[String] = []
var unlocked_moves: Array[String] = []
var deck: Array[String] = []
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var hand: Array[String] = []
var draft_offers: Array[Dictionary] = []
var relic_offers: Array[Dictionary] = []
var move_history: Array[String] = []


func _init(seed_value: int, use_deck_mode: bool = false) -> void:
	initial_seed = seed_value
	deck_mode = use_deck_mode
	deck_rng.seed = seed_value + 1000
	relic_rng.seed = seed_value + 2000
	ai_rng.seed = seed_value + 3000
	reset_loadout()
	start_fight()


func reset_loadout() -> void:
	player_force = 3
	player_agility = 3
	player_insight = 2
	player_grit = 2
	player_max_hp = 6
	player_bonus = 0
	player_move_bonuses = {}
	player_relics.clear()
	move_history.clear()
	slots.clear()
	for m in Beat.MOVES:
		slots.append(m)
	unlocked_moves = MoveCatalog.base_moves()
	deck.clear()
	if deck_mode:
		deck = [Beat.JAB, Beat.SWEEP, Beat.GUARD, Beat.STEP, Beat.CROSS, Beat.HOOK, Beat.SLIDE, Beat.ROLL]
	else:
		deck = slots.duplicate()


func _reset_piles() -> void:
	draw_pile = deck.duplicate()
	_shuffle_array(draw_pile)
	discard_pile.clear()


func _shuffle_array(arr: Array[String]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := deck_rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func deal_hand() -> void:
	if not deck_mode:
		hand = slots.duplicate()
		return
	var next_hand: Array[String] = []
	for _i in 4:
		if draw_pile.is_empty():
			draw_pile = discard_pile.duplicate()
			discard_pile.clear()
			_shuffle_array(draw_pile)
		if draw_pile.is_empty():
			break
		var card: String = draw_pile.pop_back()
		next_hand.append(card)
		discard_pile.append(card)
	while next_hand.size() < 4:
		next_hand.append(Beat.JAB)
	next_hand.append("Left")
	next_hand.append("Right")
	hand = next_hand


func apply_stance_gated_hand() -> void:
	# Posture- & distance-gated move options while preserving fixed loadout tests at default range.
	if deck_mode or not beat or beat.units.size() < 2:
		return
	var p: Dictionary = beat.units[0]
	var e: Dictionary = beat.units[1]
	var dist: float = p.pos.distance_to(e.pos)
	var posture: String = str(p.get("posture", "Stable"))
	hand = slots.duplicate()
	if posture == "Off-Balance":
		hand[2] = Beat.ROLL
		hand[5] = Beat.GUARD
	elif dist < 1.08:
		hand[0] = Beat.ELBOW
		hand[1] = Beat.HOOK
		hand[5] = Beat.FLURRY
	elif dist > 1.85:
		hand[1] = Beat.SLIDE
		hand[5] = Beat.RUSH


func start_fight() -> void:
	beat = Beat.new(initial_seed + fight - 1)
	var player: Dictionary = beat.units[0]
	var max_pips: int = player_max_hp + (1 if player_grit >= 4 else 0)
	player.max_hp = max_pips
	player.hp = max_pips
	player.force = player_force
	player.agility = player_agility
	player.insight = player_insight
	player.grit = player_grit
	player.poise_used = false
	player.bonus = player_bonus
	player.move_bonuses = player_move_bonuses.duplicate()
	player.relics = player_relics.duplicate()

	var profile := current_profile()
	var enemy: Dictionary = beat.units[1]
	var e_pips: int = int(profile.get("max_hp", 4))
	enemy.max_hp = e_pips
	enemy.hp = e_pips
	enemy.force = profile.force
	enemy.agility = profile.agility
	enemy.insight = int(profile.get("insight", 2))
	enemy.grit = int(profile.get("grit", 2))
	enemy.poise_used = false
	enemy.relics = profile.get("relics", []).duplicate()
	result = ""
	_refresh_draft_offers()
	_refresh_relic_offers()
	_reset_piles()
	deal_hand()


func current_profile() -> Dictionary:
	return PROFILES[mini(fight - 1, PROFILES.size() - 1)]


func _refresh_draft_offers() -> void:
	var unowned: Array[Dictionary] = []
	var owned: Array[Dictionary] = []
	for entry in DRAFT_POOL:
		if entry.move in slots or (deck_mode and entry.move in deck):
			owned.append({"move": entry.move, "slot": entry.slot, "label": "+2 Check: %s" % entry.move, "mastery": true})
		else:
			unowned.append({"move": entry.move, "slot": entry.slot, "label": entry.label, "mastery": false})
	var combined := unowned + owned
	for i in range(unowned.size() - 1, 0, -1):
		var j := deck_rng.randi_range(0, i)
		var tmp := combined[i]
		combined[i] = combined[j]
		combined[j] = tmp
	draft_offers = combined.slice(0, 3)


func _refresh_relic_offers() -> void:
	var pool: Array[String] = []
	for id in Relics.ALL_IDS:
		if not id in player_relics:
			pool.append(id)
	if pool.is_empty():
		pool = Relics.ALL_IDS.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := relic_rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	relic_offers.clear()
	for id in pool.slice(0, 2):
		relic_offers.append(Relics.CATALOG[id])


func enemy_name() -> String:
	return str(current_profile().get("name", "OPPONENT"))


func record_player_move(move_name: String) -> void:
	if not move_name.is_empty():
		move_history.append(move_name)


func telegraph_candidates(number: int, true_intent: String) -> Array[String]:
	var cands: Array[String] = [true_intent]
	var profile: Dictionary = current_profile()
	var pattern: Array = profile.get("pattern", [])
	for offset in [1, 2, 3, 4]:
		if cands.size() >= 3:
			break
		if not pattern.is_empty():
			var m := str(pattern[(number + offset) % pattern.size()])
			if not (m in cands):
				cands.append(m)
	for fallback in [Beat.JAB, Beat.SWEEP, Beat.GUARD, "Wide Hook"]:
		if cands.size() >= 3:
			break
		if not (fallback in cands):
			cands.append(fallback)
	var rot := (number + initial_seed) % cands.size()
	var rotated: Array[String] = []
	for i in cands.size():
		rotated.append(cands[(i + rot) % cands.size()])
	return rotated


func telegraph(number: int) -> String:
	return EnemyAi.pick_telegraph(current_profile(), number, beat, move_history, ai_rng)


func outcome() -> String:
	if beat.units[0].hp == 0:
		result = "Double KO" if beat.units[1].hp == 0 else "Defeat"
	elif beat.units[1].hp == 0:
		if (fight == 2 and not gauntlet) or fight >= PROFILES.size():
			result = "Victory"
		else:
			result = "Upgrade"
	return result


func continue_gauntlet() -> bool:
	if result != "Victory" or fight >= PROFILES.size():
		return false
	gauntlet = true
	fight += 1
	start_fight()
	return true


func special_option_label() -> String:
	if deck_mode and deck.size() > 5:
		return "Prune %s (%d -> %d)" % [_prune_candidate(), deck.size(), deck.size() - 1]
	return "Meditate (+1 Force · +1 Agility)"


func _prune_candidate() -> String:
	for candidate in [Beat.JAB, Beat.GUARD, Beat.STEP, Beat.SWEEP]:
		if candidate in deck:
			return candidate
	return deck[0] if not deck.is_empty() else Beat.JAB


func pick(index: int) -> bool:
	if result != "Upgrade" or index < 0 or index >= 9:
		return false
	if index < 3:
		upgrade = UPGRADES[index]
		match index:
			0:
				player_force += 1
				player_grit += 1
			1:
				player_agility += 1
				player_insight += 1
			2:
				player_bonus += 3
				player_insight += 1
	elif index < 6:
		var offer: Dictionary = draft_offers[index - 3]
		var move_name: String = offer.move
		var slot_idx: int = int(offer.slot)
		if offer.get("mastery", false):
			player_move_bonuses[move_name] = int(player_move_bonuses.get(move_name, 0)) + 2
			upgrade = "+2 %s" % move_name
		else:
			slots[slot_idx] = move_name
			deck.append(move_name)
			if not (move_name in unlocked_moves):
				unlocked_moves.append(move_name)
			upgrade = "Drafted %s" % move_name
	elif index < 8:
		var r_idx := index - 6
		if r_idx >= relic_offers.size():
			return false
		var relic: Dictionary = relic_offers[r_idx]
		var rid: String = str(relic.id)
		if not rid in player_relics:
			player_relics.append(rid)
		upgrade = "Relic: %s" % relic.name
	else:
		if deck_mode and deck.size() > 5:
			var removed := _prune_candidate()
			var pos := deck.find(removed)
			if pos >= 0:
				deck.remove_at(pos)
			upgrade = "Pruned %s" % removed
		else:
			player_force += 1
			player_agility += 1
			player_insight += 1
			player_grit += 1
			upgrade = "Meditate (+1 All)"
	fight += 1
	start_fight()
	return true
