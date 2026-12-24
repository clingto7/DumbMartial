extends RefCounted

const MAX_RECORD_TICK := 45

var beats: Array[Dictionary] = []
var playing := false
var paused := false
var speed_mult := 1.0
var _accum := 0.0
var _beat_idx := 0
var _frame_idx := 0


func clear() -> void:
	beats.clear()
	playing = false
	paused = false
	_accum = 0.0
	_beat_idx = 0
	_frame_idx = 0


func begin_beat(units: Array) -> void:
	if units.size() < 2:
		return
	beats.append({
		"facing": [units[0].facing, units[1].facing],
		"moves": ["", ""],
		"postures": [units[0].posture, units[1].posture],
		"frames": [],
	})


func set_moves(m0: String, m1: String) -> void:
	if not beats.is_empty():
		beats[-1]["moves"] = [m0, m1]


func record_tick(tick: int, pos_pair: Array, postures: Array, reactions: Array, hit_events: Array,
		state_ticks: Array = [], frame_moves: Array = []) -> void:
	if beats.is_empty() or tick > MAX_RECORD_TICK:
		return
	if pos_pair.size() < 2 or postures.size() < 2 or reactions.size() < 2:
		return
	var frames: Array = beats[-1]["frames"]
	frames.append({
		"tick": tick,
		"state_ticks": [int(state_ticks[0]), int(state_ticks[1])] if state_ticks.size() >= 2 else [tick, tick],
		"moves": [str(frame_moves[0]), str(frame_moves[1])] if frame_moves.size() >= 2 else beats[-1]["moves"],
		"pos": [pos_pair[0], pos_pair[1]],
		"postures": [postures[0], postures[1]],
		"reactions": [reactions[0], reactions[1]],
		"hits": hit_events.duplicate(true),
	})


func has_frames() -> bool:
	return not beats.is_empty() and not beats[0]["frames"].is_empty()


func beat_count() -> int:
	return beats.size()


func start_playback() -> bool:
	if not has_frames():
		return false
	playing = true
	_beat_idx = 0
	_frame_idx = 0
	return true


func stop_playback() -> void:
	playing = false


func step_playback() -> Dictionary:
	if not playing:
		return {"active": false}
	while _beat_idx < beats.size():
		var frames: Array = beats[_beat_idx]["frames"]
		if _frame_idx < frames.size():
			break
		_beat_idx += 1
		_frame_idx = 0
	if _beat_idx >= beats.size():
		playing = false
		return {"active": false}
	var beat: Dictionary = beats[_beat_idx]
	var frame: Dictionary = beat["frames"][_frame_idx]
	var result := {
		"active": true,
		"beat_idx": _beat_idx,
		"beat_total": beats.size(),
		"tick": frame["tick"],
		"state_ticks": frame.get("state_ticks", [frame["tick"], frame["tick"]]),
		"pos": frame["pos"],
		"facing": beat["facing"],
		"moves": frame.get("moves", beat["moves"]),
		"postures": frame["postures"],
		"reactions": frame["reactions"],
		"hits": frame["hits"],
	}
	_frame_idx += 1
	if _frame_idx >= beat["frames"].size():
		_beat_idx += 1
		_frame_idx = 0
	return result
