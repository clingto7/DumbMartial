extends RefCounted

const Beat = preload("res://beat.gd")


## Selects the enemy's next telegraphed Move based on its AI style, spacing,
## posture, relics, and recent player move history. Never accesses beat.rng.
static func pick_telegraph(profile: Dictionary, number: int, beat, player_history: Array, ai_rng: RandomNumberGenerator) -> String:
	var style: String = str(profile.get("ai_style", "fixed"))
	var pattern: Array = profile.get("pattern", [Beat.JAB])
	var fallback: String = Beat.JAB
	if not pattern.is_empty():
		fallback = str(pattern[posmod(number - 1, pattern.size())])

	var player: Dictionary = beat.units[0]
	var enemy: Dictionary = beat.units[1]
	var dist: float = (player["pos"] as Vector2).distance_to(enemy["pos"] as Vector2)

	if style == "fixed":
		if dist > 2.08:
			return Beat.STEP
		return fallback

	if dist > 2.08:
		return Beat.RUSH if style in ["pressure", "adaptive"] else Beat.STEP

	var last_player: String = str(player.get("move", ""))

	match style:
		"pressure":
			if last_player in ["Left", "Right", Beat.ROLL]:
				return Beat.HOOK
			if str(player.get("posture", "")) == "Off-Balance":
				return Beat.CROSS
			if dist > 1.78:
				return Beat.RUSH
			return fallback

		"evasive":
			if str(enemy.get("posture", "")) == "Off-Balance":
				return Beat.ROLL
			if bool(enemy.get("evaded_last", false)):
				return Beat.HOOK if _roll_float(ai_rng) < 0.6 else Beat.CROSS
			if last_player in [Beat.JAB, Beat.CROSS]:
				return Beat.SLIDE
			return fallback

		"adaptive":
			var relics: Array = enemy.get("relics", [])
			if str(enemy.get("posture", "")) == "Off-Balance" and "drunken_stance" in relics:
				return Beat.CROSS if _roll_float(ai_rng) < 0.5 else Beat.HOOK

			var top_move: String = _most_used_recent_move(player_history, 6)
			if top_move in ["Left", "Right", Beat.ROLL]:
				return Beat.HOOK if _roll_float(ai_rng) < 0.55 else Beat.SLIDE
			if top_move in [Beat.JAB, Beat.CROSS]:
				return Beat.SLIDE if _roll_float(ai_rng) < 0.55 else Beat.GUARD
			if top_move == Beat.GUARD and _roll_float(ai_rng) < 0.65:
				return Beat.CROSS
			return fallback

	return fallback


static func _most_used_recent_move(player_history: Array, window: int) -> String:
	if player_history.is_empty():
		return ""
	var start: int = maxi(0, player_history.size() - window)
	var counts: Dictionary = {}
	var top_move: String = ""
	var top_count: int = 0
	for idx in range(start, player_history.size()):
		var move_name: String = str(player_history[idx])
		if move_name.is_empty():
			continue
		var count: int = int(counts.get(move_name, 0)) + 1
		counts[move_name] = count
		if count >= top_count:
			top_count = count
			top_move = move_name
	return top_move


static func _roll_float(ai_rng: RandomNumberGenerator) -> float:
	return ai_rng.randf() if ai_rng != null else 0.0
