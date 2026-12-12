extends RefCounted

const Beat = preload("res://beat.gd")
const UPGRADES := ["+2 Force", "+2 Agility", "+4 Low Sweep"]
const PROFILES := [
	{"force": 3, "agility": 3, "pattern": [Beat.JAB, Beat.SWEEP, Beat.GUARD, Beat.STEP, Beat.JAB, "Right", Beat.SWEEP, "Left"]},
	{"force": 5, "agility": 4, "pattern": [Beat.SWEEP, Beat.JAB, "Left", Beat.JAB, Beat.GUARD, Beat.SWEEP, Beat.STEP]},
]
var fight := 1
var upgrade := ""
var result := ""
var beat
var initial_seed: int

func _init(seed_value: int) -> void:
	initial_seed = seed_value
	start_fight()

func start_fight() -> void:
	beat = Beat.new(initial_seed + fight - 1)
	var enemy: Dictionary = beat.units[1]
	enemy.force = PROFILES[fight-1].force
	enemy.agility = PROFILES[fight-1].agility
	result = ""

func telegraph(number: int) -> String:
	if beat.units[0].pos.distance_to(beat.units[1].pos) > 2.08:
		return Beat.STEP
	var pattern: Array = PROFILES[fight-1].pattern
	return pattern[(number-1) % pattern.size()]

func outcome() -> String:
	if beat.units[0].hp == 0:
		result = "Double KO" if beat.units[1].hp == 0 else "Defeat"
	elif beat.units[1].hp == 0:
		result = "Upgrade" if fight == 1 else "Victory"
	return result

func pick(index: int) -> bool:
	if result != "Upgrade" or index < 0 or index >= UPGRADES.size():
		return false
	fight = 2
	upgrade = UPGRADES[index]
	start_fight()
	var player: Dictionary = beat.units[0]
	match index:
		0: player.force += 2
		1: player.agility += 2
		2: player.bonus += 4
	return true
