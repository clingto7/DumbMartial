extends RefCounted

const Beat = preload("res://beat.gd")
const UPGRADES := ["+2 Force", "+2 Agility", "+4 Low Sweep"]
const PROFILES := [
	{"name": "NOVICE BRAWLER", "force": 3, "agility": 3, "pattern": [Beat.JAB, Beat.SWEEP, Beat.GUARD, Beat.STEP, Beat.JAB, "Right", Beat.SWEEP, "Left"]},
	{"name": "IRON GUARD", "force": 5, "agility": 4, "pattern": [Beat.SWEEP, Beat.JAB, "Left", Beat.JAB, Beat.GUARD, Beat.SWEEP, Beat.STEP]},
	{"name": "IRON MASTER", "force": 6, "agility": 5, "pattern": [Beat.CROSS, Beat.HOOK, Beat.SLIDE, Beat.RUSH, Beat.ROLL, Beat.SWEEP, Beat.GUARD]},
	{"name": "GRAND CHAMPION", "force": 7, "agility": 6, "pattern": [Beat.HOOK, Beat.SLIDE, Beat.CROSS, Beat.ROLL, Beat.RUSH, Beat.JAB, Beat.SWEEP]},
]

const DRAFT_POOL := [
	{"move": Beat.CROSS, "slot": 0, "label": "Heavy Cross (+2F · High)"},
	{"move": Beat.HOOK, "slot": 1, "label": "Wide Hook (Anti-Step)"},
	{"move": Beat.RUSH, "slot": 5, "label": "Shoulder Rush (Dash · +1F)"},
	{"move": Beat.SLIDE, "slot": 1, "label": "Low Slide (Ducks High)"},
	{"move": Beat.ROLL, "slot": 2, "label": "Evasive Roll (Cleanse)"},
]

var fight := 1
var upgrade := ""
var result := ""
var beat
var initial_seed: int
var deck_rng := RandomNumberGenerator.new()

var deck_mode := false
var gauntlet := false
var player_force := 3
var player_agility := 3
var player_bonus := 0
var player_move_bonuses := {}
var slots: Array[String] = []
var deck: Array[String] = []
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var hand: Array[String] = []
var draft_offers: Array[Dictionary] = []


func _init(seed_value: int, use_deck_mode: bool = false) -> void:
	initial_seed = seed_value
	deck_mode = use_deck_mode
	deck_rng.seed = seed_value + 1000
	reset_loadout()
	start_fight()


func reset_loadout() -> void:
	player_force = 3
	player_agility = 3
	player_bonus = 0
	player_move_bonuses = {}
	slots.clear()
	for m in Beat.MOVES:
		slots.append(m)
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


func start_fight() -> void:
	beat = Beat.new(initial_seed + fight - 1)
	var player: Dictionary = beat.units[0]
	player.force = player_force
	player.agility = player_agility
	player.bonus = player_bonus
	player.move_bonuses = player_move_bonuses.duplicate()

	var profile: Dictionary = PROFILES[mini(fight - 1, PROFILES.size() - 1)]
	var enemy: Dictionary = beat.units[1]
	enemy.force = profile.force
	enemy.agility = profile.agility
	result = ""
	_refresh_draft_offers()
	_reset_piles()
	deal_hand()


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


func enemy_name() -> String:
	var profile: Dictionary = PROFILES[mini(fight - 1, PROFILES.size() - 1)]
	return str(profile.get("name", "OPPONENT"))


func telegraph(number: int) -> String:
	if beat.units[0].pos.distance_to(beat.units[1].pos) > 2.08:
		return Beat.STEP
	var profile: Dictionary = PROFILES[mini(fight - 1, PROFILES.size() - 1)]
	var pattern: Array = profile.pattern
	return pattern[(number - 1) % pattern.size()]


func outcome() -> String:
	if beat.units[0].hp == 0:
		result = "Double KO" if beat.units[1].hp == 0 else "Defeat"
	elif beat.units[1].hp == 0:
		if fight == 2 and not gauntlet:
			result = "Victory"
		else:
			result = "Upgrade"
	return result


func continue_gauntlet() -> bool:
	if result != "Victory":
		return false
	gauntlet = true
	fight += 1
	start_fight()
	return true


func pick(index: int) -> bool:
	if result != "Upgrade" or index < 0 or index >= 6:
		return false
	if index < 3:
		upgrade = UPGRADES[index]
		match index:
			0:
				player_force += 2
			1:
				player_agility += 2
			2:
				player_bonus += 4
	else:
		var offer: Dictionary = draft_offers[index - 3]
		var move_name: String = offer.move
		var slot_idx: int = int(offer.slot)
		if offer.get("mastery", false):
			player_move_bonuses[move_name] = int(player_move_bonuses.get(move_name, 0)) + 2
			upgrade = "+2 %s" % move_name
		else:
			slots[slot_idx] = move_name
			if not move_name in deck:
				deck.append(move_name)
			else:
				deck.append(move_name)
			upgrade = "Drafted %s" % move_name
		_reset_piles()
	fight += 1
	start_fight()
	return true
