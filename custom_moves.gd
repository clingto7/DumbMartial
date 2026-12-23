extends RefCounted
## Declarative UGC Custom Move loader supporting future keyframe puppet editors
## and in-the-wild video-to-mocap JSON exports.

const SEARCH_DIRS := ["res://assets/moves", "user://custom_moves"]


static func load_all() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for dir_path in SEARCH_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".json"):
				var parsed := load_file(dir_path.path_join(fname))
				if not parsed.is_empty():
					results.append(parsed)
			fname = dir.get_next()
		dir.list_dir_end()
	return results


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary):
		return {}
	return validate_move(data as Dictionary)


static func validate_move(data: Dictionary) -> Dictionary:
	for req in ["id", "name", "stat", "dc", "reach", "width", "tick"]:
		if not data.has(req):
			return {}
	var stat_name := str(data.stat)
	if not (stat_name in ["force", "agility", "insight", "grit"]):
		stat_name = "force"
	return {
		"id": str(data.id),
		"name": str(data.name),
		"tag": str(data.get("tag", "CUSTOM")),
		"stat": stat_name,
		"dc": clampi(int(data.dc), 3, 12),
		"reach": clampf(float(data.reach), 1.0, 3.0),
		"width": clampf(float(data.width), 0.3, 1.8),
		"tick": clampi(int(data.tick), 10, 36),
		"high": bool(data.get("high", true)),
		"force_mod": clampi(int(data.get("force_mod", 0)), -2, 4),
		"keyframes": data.get("keyframes", []) if data.get("keyframes", []) is Array else [],
	}
