extends Node3D
## DumbMartial v3 loop: Freeze-Frame -> Animated 2d6 Dice Roll -> Result-Bound Clash Choreography.

const Beat = preload("res://beat.gd")
const MoveCatalog = preload("res://move_catalog.gd")
const Replay = preload("res://replay.gd")
const Run = preload("res://run.gd")

var arena
var vfx
var sfx
var pixel_stage
var replay
var run
var fighters := []
var ghosts := []
var hud
var beat

var number := 0
var phase := ""
var saved_result := ""
var saved_phase := ""
var title_cursor := 0
var pause_cursor := 0
var category_idx := 0
var active_moves: Array[String] = []
var selected_move := 0
var intent := ""
var insight_locked := true
var insight_candidates: Array[String] = []
var assumed_enemy_idx := 0

var pending_sim: Dictionary = {}
var _pre_clash_units: Array = []
var _ghost_preview: Dictionary = {}
var _ghost_play_t := 0.0
var _ghost_pause_t := 0.0
var _insight_rng := RandomNumberGenerator.new()
var _slow_tail := 0.0
var _pending_slow_tail := 0.0
var _pending_slow_scale := 1.0
var replay_cinema_mode := true
var _replay_cinema_timer := 0.0
var choreo_tick := 0
var choreo_hit_cursor := 0
var hitstop := 0.0
var hitstop_max := 0.0
var shake_target := -1
var shake_dir := Vector3.ZERO
var cam_shake := 0.0
var last_msec := 0
var reactions := ["", ""]
var log_text := ""
var run_seed := 0
var deck_mode := false
var _title_idle_t := 0.0


func _ready() -> void:
	arena = preload("res://arena.gd").new()
	add_child(arena)
	vfx = preload("res://vfx.gd").new()
	add_child(vfx)
	sfx = preload("res://sfx.gd").new()
	add_child(sfx)
	pixel_stage = preload("res://pixel_stage.gd").new()
	add_child(pixel_stage)
	pixel_stage.attach(arena.camera)
	replay = Replay.new()

	for i in 2:
		var fighter := preload("res://fighter.gd").new()
		add_child(fighter)
		fighter.setup(i == 0)
		fighters.append(fighter)

		var ghost := preload("res://fighter.gd").new()
		add_child(ghost)
		ghost.setup_ghost(i == 0)
		ghosts.append(ghost)

	hud = preload("res://hud.gd").new()
	add_child(hud)
	last_msec = Time.get_ticks_msec()
	show_title()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _set_mouse_locked(locked: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if locked else Input.MOUSE_MODE_VISIBLE


func _title_menu_items() -> Array[String]:
	return [
		"START FIGHT",
		"DECK MODE   ·   %s" % ("ON" if deck_mode else "OFF"),
		"PIXEL FILTER   ·   %s" % ("ON" if pixel_stage.enabled else "OFF"),
		"AUDIO   ·   %s" % ("OFF" if sfx.muted else "ON"),
		"QUIT",
	]


func _pause_menu_items() -> Array[String]:
	return [
		"RESUME",
		"RESTART",
		"PIXEL FILTER   ·   %s" % ("ON" if pixel_stage.enabled else "OFF"),
		"AUDIO   ·   %s" % ("OFF" if sfx.muted else "ON"),
		"DECK MODE   ·   %s" % ("ON" if deck_mode else "OFF"),
		"MAIN MENU",
	]


func _player_visual() -> Dictionary:
	return {
		"scale": 1.0,
		"style": "player",
		"skin": Color("d8a986"),
		"body": Color("d8d3c8"),
		"pants": Color("27364a"),
		"accent": Color("22bfb5"),
		"wrap": Color("1f2833"),
		"hair": Color("1d1a1f"),
	}


func show_title() -> void:
	phase = "Title"
	saved_phase = ""
	title_cursor = 0
	Engine.time_scale = 1.0
	_set_mouse_locked(false)
	pixel_stage.set_slowmo(0.0)
	pixel_stage.clear_impact()
	sfx.set_slowmo(false)
	sfx.set_pulse(false)
	arena.clear_cut()
	arena.reset_camera()
	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_ghost(Vector2.ZERO, false)
	arena.clear_threat_preview()
	_hide_ghosts()
	_hide_ghosts()
	vfx.reset()
	run = Run.new(run_seed if run_seed else randi(), deck_mode)
	beat = run.beat
	var theme: Dictionary = arena.apply_stage(0)
	pixel_stage.set_grade(theme)
	vfx.set_dust_color(theme.dust)
	fighters[0].apply_profile(_player_visual())
	fighters[1].apply_profile(run.current_profile().get("visual", {}))
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].visual_offset = Vector3.ZERO
		fighters[i].set_flash(false)
		fighters[i].position = Vector3(u.pos.x, 0.0, u.pos.y)
		fighters[i].rotation.y = atan2(-u.facing.x, -u.facing.y)
		fighters[i].pose("", "Stable", 0.0, "")
	arena.set_postures(beat.units)
	hud.show_title(_title_menu_items(), title_cursor)


func toggle_pause() -> void:
	if phase == "Paused":
		phase = saved_phase
		hud.hide_pause()
		_set_mouse_locked(phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"])
		sfx.play("ui_click")
		return
	if phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
		saved_phase = phase
		phase = "Paused"
		pause_cursor = 0
		_set_mouse_locked(false)
		hud.show_pause(_pause_menu_items(), pause_cursor)
		sfx.play("ui_click")


func _activate_title_item() -> void:
	sfx.play("ui_click")
	match title_cursor:
		0:
			hud.hide_title()
			restart()
		1:
			deck_mode = not deck_mode
			hud.update_title_menu(_title_menu_items(), title_cursor)
		2:
			pixel_stage.toggle()
			hud.update_title_menu(_title_menu_items(), title_cursor)
		3:
			sfx.toggle_mute()
			hud.update_title_menu(_title_menu_items(), title_cursor)
		4:
			get_tree().quit()


func _activate_pause_item() -> void:
	sfx.play("ui_click")
	match pause_cursor:
		0:
			toggle_pause()
		1:
			hud.hide_pause()
			restart()
		2:
			pixel_stage.toggle()
			hud.update_pause_menu(_pause_menu_items(), pause_cursor)
		3:
			sfx.toggle_mute()
			hud.update_pause_menu(_pause_menu_items(), pause_cursor)
		4:
			deck_mode = not deck_mode
			hud.hide_pause()
			restart()
		5:
			hud.hide_pause()
			show_title()


func toggle_deck_mode() -> void:
	sfx.play("ui_click")
	deck_mode = not deck_mode
	restart()


func toggle_pixel_mode() -> void:
	pixel_stage.toggle()
	sfx.play("ui_click")


func toggle_mute_mode() -> void:
	sfx.toggle_mute()


func enter_gauntlet() -> void:
	if run and run.continue_gauntlet():
		sfx.play("ui_click")
		start_fight()


func start_replay() -> void:
	if not replay.start_playback():
		return
	saved_result = phase
	phase = "Replay"
	Engine.time_scale = 1.0
	_replay_cinema_timer = 0.0
	_set_mouse_locked(true)
	pixel_stage.clear_impact()
	pixel_stage.set_slowmo(0.0)
	vfx.clear_arcs()
	sfx.set_slowmo(false)
	arena.clear_cut()
	hud.clear_result()
	hud.clear_callout()
	hud.set_combo_badge(0)
	hud.set_telegraph("")
	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_ghost(Vector2.ZERO, false)
	arena.clear_threat_preview()
	_hide_ghosts()


func _stop_replay() -> void:
	replay.stop_playback()
	phase = saved_result
	_replay_cinema_timer = 0.0
	_set_mouse_locked(false)
	pixel_stage.clear_impact()
	vfx.clear_arcs()
	arena.clear_cut()
	for fighter in fighters:
		fighter.visual_offset = Vector3.ZERO
		fighter.set_flash(false)
	refresh()
	_show_current_result()


func _show_current_result() -> void:
	_set_mouse_locked(false)
	arena.clear_cut()
	hud.show_result(
		phase,
		run.draft_offers,
		run.fight,
		run.relic_offers,
		run.special_option_label(),
		replay.has_frames(),
		phase == "Victory" and run.fight < Run.PROFILES.size()
	)


func restart() -> void:
	hud.hide_title()
	hud.hide_pause()
	cam_shake = 0.0
	hitstop = 0.0
	hitstop_max = 0.0
	shake_target = -1
	saved_result = ""
	saved_phase = ""
	category_idx = 0
	selected_move = 0
	insight_locked = true
	insight_candidates.clear()
	assumed_enemy_idx = 0
	pending_sim = {}
	_slow_tail = 0.0
	_pending_slow_tail = 0.0
	_pending_slow_scale = 1.0
	Engine.time_scale = 1.0
	pixel_stage.clear_impact()
	arena.clear_cut()
	arena.reset_camera()
	arena.impact_timer = 0.0
	arena.impact_root.visible = false
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_ghost(Vector2.ZERO, false)
	_hide_ghosts()
	vfx.reset()
	for fighter in fighters:
		fighter.visual_offset = Vector3.ZERO
		fighter.set_flash(false)
	fighters[0].apply_profile(_player_visual())
	hud.clear_callout()
	hud.hide_dice_roll()
	hud.hide_hitstop_dice()
	run = Run.new(run_seed if run_seed else randi(), deck_mode)
	_insight_rng.seed = (run_seed if run_seed else 97) + 17
	start_fight()


func upgrade(index: int) -> void:
	if run.pick(index):
		sfx.play("ui_click")
		start_fight()


func start_fight() -> void:
	hud.clear_result()
	hud.clear_callout()
	hud.hide_dice_roll()
	hud.hide_hitstop_dice()
	hud.set_combo_badge(0)
	hud.set_upgrade(run.upgrade)
	replay.clear()
	beat = run.beat
	beat.reset_continuous_state()
	var profile: Dictionary = run.current_profile()
	fighters[1].apply_profile(profile.get("visual", {}))
	var theme: Dictionary = arena.apply_stage(run.fight - 1)
	pixel_stage.set_grade(theme)
	vfx.set_dust_color(theme.dust)
	hud.set_stage_name(theme.name)
	hud.show_stage_card(run.fight, run.enemy_name(), theme.name, theme.banner)
	number = 0
	hitstop = 0.0
	hitstop_max = 0.0
	shake_target = -1
	cam_shake = 0.0
	log_text = "Read the wind-up. Choose your move and roll."
	sfx.set_pulse(true)
	opening()


func opening() -> void:
	number += 1
	if number > 1:
		run.deal_hand()
	run.apply_stance_gated_hand()
	var enemy_u: Dictionary = beat.units[1]
	var enemy_busy: bool = Beat.enemy_busy_check(enemy_u)
	insight_candidates.clear()
	assumed_enemy_idx = 0
	if not enemy_busy:
		beat.begin()
		intent = run.telegraph(number)
	else:
		# Continuous YOMI timeline: enemy stays frozen mid-swing or mid-hitstun!
		beat.units[0].start = beat.units[0].pos
		beat.units[0].facing = beat.units[0].pos.direction_to(enemy_u.pos)
		if beat.units[0].facing == Vector2.ZERO:
			beat.units[0].facing = Vector2.RIGHT
		intent = str(enemy_u.move)
		if intent.is_empty():
			intent = run.telegraph(number)
	phase = "DecisionWindow"
	Engine.time_scale = 1.0
	_set_mouse_locked(true)
	_rebuild_active_moves()
	selected_move = clampi(selected_move, 0, maxi(0, active_moves.size() - 1))
	reactions = ["", str(enemy_u.get("anim_reaction", ""))]
	shake_target = -1
	pending_sim = {}
	arena.clear_cut()
	arena.clear_threat_preview()
	pixel_stage.clear_impact()
	pixel_stage.set_slowmo(0.55)
	vfx.clear_arcs()
	sfx.set_slowmo(true)
	sfx.play("slowmo_dive", 1.0, -9.0)
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].visual_offset = Vector3.ZERO
		fighters[i].knockback_vel = Vector3.ZERO
		if i == 0 or str(u.get("state", "READY")) != "HITSTUN":
			fighters[i].reset_hit_impulse()
		fighters[i].position = Vector3(u.pos.x, 0.0, u.pos.y)
		fighters[i].rotation.y = atan2(-u.facing.x, -u.facing.y)
		fighters[i].apply_stance_visual("OFF-BALANCE" if u.posture == "Off-Balance" else str(u.get("stance", "ORTHODOX")))
		var sup_s := str(u.get("support", "TWO_FEET"))
		if i == 0:
			if number == 1:
				fighters[0].pose("", u.posture, 0.55, "", -1.0, sup_s)
		else:
			if str(u.get("state", "READY")) == "HITSTUN":
				fighters[1].pose(str(u.move), u.posture, float(maxi(2, int(u.state_tick) + 2)), str(u.get("anim_reaction", "Clean Hit")), -1.0, sup_s)
			elif str(u.get("state", "READY")) == "ACTION":
				fighters[1].pose(str(u.move), u.posture, float(maxi(2, int(u.state_tick))), "", float(beat.effective_tick(1, str(u.move))), sup_s)
			else:
				fighters[1].pose(intent, u.posture, 0.45, "", -1.0, sup_s)
	arena.set_telegraph(beat.units[1].pos, beat.units[1].facing, intent, not enemy_busy or str(enemy_u.get("state", "")) == "ACTION")
	arena.set_postures(beat.units)
	hud.clear_callout()
	hud.hide_dice_roll()
	hud.set_combo_badge(int(beat.units[0].get("combo_count", 0)))
	var custom_telegraph := ""
	var fog_telegraph := false
	if str(enemy_u.get("state", "READY")) == "HITSTUN":
		insight_locked = true
		custom_telegraph = "STUNNED · %dF ADVANTAGE" % int(enemy_u.get("hitstun", 0))
	elif str(enemy_u.get("state", "READY")) == "ACTION":
		insight_locked = true
		var rem_f := maxi(0, int(enemy_u.get("move_total", 30)) - int(enemy_u.get("state_tick", 0)))
		custom_telegraph = "COMMITTED · %s (%dF LEFT)" % [intent.to_upper(), rem_f]
	else:
		# Option A Neutral Insight Read:
		# High Insight locks exact intent; even/low Insight reveals 3 candidates (TAB to test in Ghost); extreme gap blurs to fog.
		var p_ins := int(beat.units[0].get("insight", 2))
		var e_ins := int(enemy_u.get("insight", 2))
		var ins_gap := e_ins - p_ins
		if ins_gap >= 3:
			insight_locked = false
			insight_candidates = run.telegraph_candidates(number, intent)
			fog_telegraph = true
		elif p_ins >= e_ins + 1:
			insight_locked = true
			custom_telegraph = "INSIGHT LOCKED · %s" % intent.to_upper()
		else:
			var roll_i := _insight_rng.randi_range(1, 6) + _insight_rng.randi_range(1, 6) + p_ins
			if roll_i >= 9 + maxi(0, ins_gap):
				insight_locked = true
				custom_telegraph = "INSIGHT READ · %s" % intent.to_upper()
			else:
				insight_locked = false
				insight_candidates = run.telegraph_candidates(number, intent)
				custom_telegraph = _format_insight_candidates()
	hud.set_telegraph(intent, fog_telegraph, custom_telegraph)
	refresh()
	_update_move_preview()


func _format_insight_candidates() -> String:
	if insight_candidates.is_empty():
		return intent.to_upper()
	var idx := clampi(assumed_enemy_idx, 0, insight_candidates.size() - 1)
	var m := MoveCatalog.get_move(insight_candidates[idx])
	var short_nm := str(m.get("short", insight_candidates[idx].to_upper()))
	return "INSIGHT [TAB %d/%d] ASSUME: %s ?" % [idx + 1, insight_candidates.size(), short_nm]


func _preview_enemy_intent() -> String:
	if insight_locked or insight_candidates.is_empty():
		return intent
	return insight_candidates[clampi(assumed_enemy_idx, 0, insight_candidates.size() - 1)]


func _rebuild_active_moves() -> void:
	active_moves.clear()
	var p_sup := str(beat.units[0].get("support", "TWO_FEET"))
	if p_sup in MoveCatalog.SUPPORT_GROUNDED:
		active_moves = MoveCatalog.moves_for_category("GROUND", p_sup, run.unlocked_moves)
		return
	if category_idx == 0:
		for m in run.hand:
			active_moves.append(str(m))
	else:
		var cat_name: String = MoveCatalog.CATEGORIES[clampi(category_idx - 1, 0, MoveCatalog.CATEGORIES.size() - 1)]
		active_moves = MoveCatalog.moves_for_category(cat_name, p_sup, run.unlocked_moves)
	if active_moves.is_empty():
		for m in run.hand:
			active_moves.append(str(m))


func _visible_move_page() -> Array[String]:
	if active_moves.is_empty():
		return []
	var page_idx := selected_move / 6
	var start_i := page_idx * 6
	var out: Array[String] = []
	for i in range(start_i, mini(start_i + 6, active_moves.size())):
		out.append(active_moves[i])
	return out


func _hide_ghosts() -> void:
	for g in ghosts:
		g.visible = false


func _apply_ghost_frame(frame_idx: int) -> void:
	var frames: Array = _ghost_preview.get("frames", [])
	if frames.is_empty():
		return
	var idx := clampi(frame_idx, 0, frames.size() - 1)
	var snap: Dictionary = frames[idx]
	var pos: Array = snap.pos
	var mv: Array = snap.moves
	var st: Array = snap.state_ticks
	var post: Array = snap.postures
	var rct: Array = snap.reactions
	var sups: Array = snap.get("supports", ["TWO_FEET", "TWO_FEET"])
	for i in 2:
		var g = ghosts[i]
		var fdir: Vector2 = _ghost_preview.p_facing if i == 0 else _ghost_preview.e_facing
		g.visible = true
		g.position = Vector3(pos[i].x, 0.0, pos[i].y)
		g.rotation.y = atan2(-fdir.x, -fdir.y)
		g.pose(str(mv[i]), str(post[i]), float(maxi(2, int(st[i]))), str(rct[i]), -1.0, str(sups[i]))


func _update_move_preview() -> void:
	if phase != "DecisionWindow" or active_moves.is_empty():
		arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
		arena.set_ghost(Vector2.ZERO, false)
		arena.clear_threat_preview()
		_ghost_preview = {}
		_hide_ghosts()
		hud.set_matchup_badge("", "neutral", false)
		hud.set_category_state(category_idx, "TWO_FEET", "ORTHODOX", 0, 1, false)
		return
	selected_move = clampi(selected_move, 0, active_moves.size() - 1)
	var move_name := str(active_moves[selected_move])
	var p0: Dictionary = beat.units[0]
	var info: Dictionary = Beat.move_check_info(p0, move_name)
	var preview_enemy := _preview_enemy_intent()
	_ghost_preview = beat.simulate_ghost_preview(move_name, preview_enemy, 36)
	_ghost_play_t = 0.0
	_ghost_pause_t = 0.0

	var page_moves := _visible_move_page()
	var page_idx := selected_move / 6
	var page_total := maxi(1, int(ceil(float(active_moves.size()) / 6.0)))
	var local_idx := selected_move % 6
	hud.set_moves(page_moves, run.deck_mode, run.draw_pile.size(), run.discard_pile.size(), run.enemy_name(), beat.units)
	hud.set_category_state(category_idx, str(p0.get("support", "TWO_FEET")), str(p0.get("stance", "ORTHODOX")), page_idx, page_total, true)

	var c_pos: Array = _ghost_preview.contact_pos
	arena.set_player_preview(c_pos[0], _ghost_preview.p_facing, move_name, true)
	arena.set_ghost(Vector2.ZERO, false)
	var arcs: Array = _ghost_preview.get("threat_arcs", [[], []])
	arena.set_threat_preview(arcs[0], arcs[1], _ghost_preview.get("target_pt", Vector3.ZERO), str(_ghost_preview.kind), true)
	_apply_ghost_frame(int(_ghost_preview.get("hold_idx", 0)))
	hud.set_selected_move(local_idx, move_name, info, true)
	hud.set_matchup_badge(str(_ghost_preview.label), str(_ghost_preview.kind), true)


func refresh() -> void:
	var vis_moves: Array = _visible_move_page() if not active_moves.is_empty() else run.hand
	hud.set_moves(vis_moves, run.deck_mode, run.draw_pile.size(), run.discard_pile.size(), run.enemy_name(), beat.units)
	hud.refresh(beat.units, run.fight, number, log_text, phase == "DecisionWindow", phase == "Replay")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			arena.reset_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			arena.zoom_by(-0.48)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			arena.zoom_by(0.48)
		return
	if event is InputEventMagnifyGesture:
		if phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			arena.zoom_by((1.0 - event.factor) * 4.5)
		return
	if event is InputEventPanGesture:
		if phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			arena.zoom_by(event.delta.y * 0.25)
		return
	if event is InputEventMouseMotion:
		if phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			arena.orbit_by(event.relative)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if phase == "Title":
		if event.keycode in [KEY_UP, KEY_W]:
			title_cursor = (title_cursor + 4) % 5
			sfx.play("ui_click")
			hud.update_title_menu(_title_menu_items(), title_cursor)
		elif event.keycode in [KEY_DOWN, KEY_S]:
			title_cursor = (title_cursor + 1) % 5
			sfx.play("ui_click")
			hud.update_title_menu(_title_menu_items(), title_cursor)
		elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D] and title_cursor in [1, 2, 3]:
			_activate_title_item()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate_title_item()
		elif event.keycode == KEY_R:
			hud.hide_title()
			restart()
		elif event.keycode == KEY_P:
			toggle_pixel_mode()
			hud.update_title_menu(_title_menu_items(), title_cursor)
		elif event.keycode == KEY_M:
			toggle_mute_mode()
			hud.update_title_menu(_title_menu_items(), title_cursor)
		return

	if phase == "Paused":
		if event.keycode == KEY_ESCAPE:
			toggle_pause()
		elif event.keycode in [KEY_UP, KEY_W]:
			pause_cursor = (pause_cursor + 5) % 6
			sfx.play("ui_click")
			hud.update_pause_menu(_pause_menu_items(), pause_cursor)
		elif event.keycode in [KEY_DOWN, KEY_S]:
			pause_cursor = (pause_cursor + 1) % 6
			sfx.play("ui_click")
			hud.update_pause_menu(_pause_menu_items(), pause_cursor)
		elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D] and pause_cursor in [2, 3, 4]:
			_activate_pause_item()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate_pause_item()
		elif event.keycode == KEY_R:
			hud.hide_pause()
			restart()
		return

	if event.keycode == KEY_ESCAPE:
		if phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
			toggle_pause()
		elif phase in ["Upgrade", "Victory", "Defeat", "Double KO"]:
			show_title()
	elif event.keycode == KEY_R:
		restart()
	elif event.keycode == KEY_C:
		arena.reset_camera()
	elif event.keycode == KEY_MINUS and phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
		arena.zoom_by(0.55)
	elif event.keycode == KEY_EQUAL and phase in ["DecisionWindow", "DiceRoll", "Choreography", "Replay"]:
		arena.zoom_by(-0.55)
	elif event.keycode == KEY_D:
		toggle_deck_mode()
	elif event.keycode == KEY_P:
		if phase == "Replay":
			replay.paused = not replay.paused
		else:
			toggle_pixel_mode()
	elif event.keycode == KEY_M:
		toggle_mute_mode()
	elif event.keycode == KEY_SPACE:
		if phase == "Replay":
			_stop_replay()
		elif phase == "DecisionWindow":
			choose(selected_move)
		elif phase in ["Upgrade", "Victory", "Defeat", "Double KO"] and replay.has_frames():
			start_replay()
	elif phase == "Replay":
		if event.keycode == KEY_1:
			replay.speed_mult = 0.25
		elif event.keycode == KEY_2:
			replay.speed_mult = 0.5
		elif event.keycode == KEY_3:
			replay.speed_mult = 1.0
		elif event.keycode in [KEY_P, KEY_ENTER, KEY_KP_ENTER]:
			replay.paused = not replay.paused
		elif event.keycode in [KEY_RIGHT, KEY_PERIOD]:
			replay.paused = true
			_step_replay(true)
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and phase == "DecisionWindow":
		choose(selected_move)
	elif event.keycode == KEY_Q and phase == "DecisionWindow":
		category_idx = (category_idx + 5) % 6
		_rebuild_active_moves()
		selected_move = 0
		sfx.play("ui_click")
		_update_move_preview()
	elif event.keycode == KEY_E and phase == "DecisionWindow":
		category_idx = (category_idx + 1) % 6
		_rebuild_active_moves()
		selected_move = 0
		sfx.play("ui_click")
		_update_move_preview()
	elif event.keycode == KEY_TAB and phase == "DecisionWindow":
		if not insight_locked and insight_candidates.size() > 1:
			assumed_enemy_idx = (assumed_enemy_idx + 1) % insight_candidates.size()
			sfx.play("ui_click")
			hud.set_telegraph(intent, false, _format_insight_candidates())
			_update_move_preview()
	elif event.keycode in [KEY_LEFT, KEY_A] and phase == "DecisionWindow":
		selected_move = (selected_move + active_moves.size() - 1) % maxi(1, active_moves.size())
		sfx.play("ui_click")
		_update_move_preview()
	elif event.keycode in [KEY_RIGHT] and phase == "DecisionWindow":
		selected_move = (selected_move + 1) % maxi(1, active_moves.size())
		sfx.play("ui_click")
		_update_move_preview()
	elif event.keycode == KEY_N and phase == "Victory":
		enter_gauntlet()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		if phase == "Upgrade":
			upgrade(event.keycode - KEY_1)
		elif event.keycode <= KEY_6 and phase == "DecisionWindow":
			var page_offset: int = (selected_move / 6) * 6
			var target_idx: int = page_offset + int(event.keycode - KEY_1)
			if target_idx < active_moves.size():
				selected_move = target_idx
				choose(selected_move)


func choose(index: int) -> void:
	if phase != "DecisionWindow":
		return
	var picked_move := ""
	if index >= 0 and index < active_moves.size():
		picked_move = str(active_moves[index])
	elif index >= 0 and index < run.hand.size():
		picked_move = str(run.hand[index])
	run.record_player_move(picked_move)

	# Snapshot pre-clash HP/posture so DiceRoll never spoils the outcome before impact!
	_pre_clash_units = beat.units.duplicate(true)
	# Continuous YOMI-style actionable-frame resolution (always resolves against TRUE enemy intent!)
	pending_sim = beat.simulate_segment(picked_move, intent)
	replay.begin_beat(beat.units)
	replay.set_moves(pending_sim.moves[0], pending_sim.moves[1])

	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_ghost(Vector2.ZERO, false)
	arena.clear_threat_preview()
	_ghost_preview = {}
	_hide_ghosts()
	hud.clear_stage_card()
	hud.set_telegraph("")
	hud.set_category_state(category_idx, "TWO_FEET", "ORTHODOX", 0, 1, false)
	hud.set_selected_move(selected_move % 6, picked_move, {}, false)

	# Basic fundamentals launch INSTANTLY (zero pre-move stall); high-risk heavy moves flash a brisk 2d6 check.
	if Beat.is_risky_move(picked_move):
		phase = "DiceRoll"
		pixel_stage.set_slowmo(0.30)
		sfx.play("dice_tick", 1.0, -4.0)
		hud.start_dice_roll(pending_sim.player_exec)
		hud.refresh(_pre_clash_units, run.fight, number, log_text, false, false)
	else:
		_begin_choreography()


func _begin_choreography() -> void:
	phase = "Choreography"
	choreo_tick = 0
	choreo_hit_cursor = 0
	_slow_tail = 0.0
	_pending_slow_tail = 0.0
	_pending_slow_scale = 1.0
	reactions = ["", ""]
	pixel_stage.clear_impact()
	pixel_stage.set_slowmo(0.0)
	vfx.clear_arcs()
	sfx.set_slowmo(false)

	var code: String = str(pending_sim.get("outcome_code", "NEUTRAL"))
	var moves: Array = pending_sim.moves
	_play_move_whoosh(moves[0])

	# Result-bound dramatic camera cuts (tighter, punchier framing)
	match code:
		"KO", "GUARD_BREAK":
			arena.set_cut(-0.34, 0.06, 3.65, 24.5)
		"PARRIED":
			arena.set_cut(0.36, 0.04, 3.95, 26.0)
		"DUCK_COUNTER":
			arena.set_cut(0.20, -0.10, 4.05, 26.5)
		"CLEAN_HIT", "TRADE":
			arena.set_cut(-0.20, 0.04, 4.15, 26.5)
		"FUMBLE":
			arena.set_cut(0.28, 0.14, 4.65, 28.5)
		_:
			arena.clear_cut()

	if str(pending_sim.player_exec.get("tier", "PASS")) == "FUMBLE":
		reactions[0] = "Guard Break"
		vfx.dust(fighters[0].position, 5)
		cam_shake = maxf(cam_shake, 0.14)
		sfx.play("graze", 0.85, -3.0)
		hud.show_callout("FUMBLE!", "Lost balance on %s  ·  Off-Balance!" % moves[0], Color("#f27266"))

	arena.set_postures(_pre_clash_units if _pre_clash_units.size() == 2 else beat.units)
	if not _pre_clash_units.is_empty():
		hud.refresh(_pre_clash_units, run.fight, number, log_text, false, false)
	else:
		refresh()


func _play_move_whoosh(move_name: String) -> void:
	if move_name in [Beat.JAB, Beat.CROSS, Beat.HOOK]:
		sfx.play("whoosh_high", 1.0, -7.0)
	elif move_name in [Beat.SWEEP, Beat.SLIDE, Beat.ROLL, Beat.RUSH, "Left", "Right"]:
		sfx.play("whoosh_low", 1.0, -7.0)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var wall_dt := clampf((now - last_msec) / 1000.0, 0.0, 0.05)
	last_msec = now
	if phase == "Paused":
		return
	if phase == "Title":
		_title_idle_t += wall_dt
		for i in 2:
			fighters[i].pose("", "Stable", _title_idle_t * 0.45 + float(i) * 0.25, "")
		arena.frame_fighters(fighters[0].position, fighters[1].position, false, 0.0, wall_dt, true)
		return

	cam_shake = maxf(0.0, cam_shake - wall_dt * 1.45)
	arena.step_vfx(wall_dt)
	vfx.step(wall_dt)
	hud.step_fx(wall_dt)
	pixel_stage.step(wall_dt)

	if phase == "DiceRoll" and not hud.is_dice_rolling():
		_begin_choreography()

	# 1.5x Animated Looping Ghost Preview during DecisionWindow
	if phase == "DecisionWindow" and not _ghost_preview.is_empty():
		var g_frames: Array = _ghost_preview.get("frames", [])
		if not g_frames.is_empty():
			var end_idx: int = mini(int(_ghost_preview.get("hold_idx", g_frames.size() - 1)), g_frames.size() - 1)
			if _ghost_pause_t > 0.0:
				_ghost_pause_t = maxf(0.0, _ghost_pause_t - wall_dt)
				if _ghost_pause_t <= 0.0:
					_ghost_play_t = 0.0
			else:
				_ghost_play_t += wall_dt * 90.0
				if int(_ghost_play_t) >= end_idx:
					_ghost_play_t = float(end_idx)
					_ghost_pause_t = 0.18
			_apply_ghost_frame(int(_ghost_play_t))

	if hitstop <= 0.0:
		for fighter in fighters:
			fighter.visual_offset = fighter.visual_offset.lerp(Vector3.ZERO, clampf(wall_dt * 16.0, 0.0, 1.0))
	if _slow_tail > 0.0 and hitstop <= 0.0:
		_slow_tail = maxf(0.0, _slow_tail - wall_dt)
		if _slow_tail <= 0.0:
			Engine.time_scale = 1.0
	if fighters.size() == 2:
		if arena.camera and DisplayServer.get_name() != "headless":
			var a0: Vector2 = arena.camera.unproject_position(fighters[0].position + Vector3(0.0, 0.9, 0.0))
			var a1: Vector2 = arena.camera.unproject_position(fighters[1].position + Vector3(0.0, 0.9, 0.0))
			hud.set_speed_line_anchors(a0, a1)
		arena.frame_fighters(fighters[0].position, fighters[1].position, phase == "DecisionWindow", cam_shake, wall_dt, false)


func _step_replay(force_single: bool = false) -> void:
	if replay.paused and not force_single:
		return
	if _replay_cinema_timer > 0.0:
		_replay_cinema_timer = maxf(0.0, _replay_cinema_timer - (1.0 / 60.0))
		if _replay_cinema_timer <= 0.0:
			arena.clear_cut()
	if not force_single:
		var eff_speed: float = replay.speed_mult * (0.32 if (replay_cinema_mode and _replay_cinema_timer > 0.0) else 1.0)
		replay._accum += eff_speed
		if replay._accum < 1.0:
			return
		replay._accum -= 1.0
	var frame: Dictionary = replay.step_playback()
	if not frame.get("active", false):
		_stop_replay()
		return
	var pos: Array = frame.pos
	var facing: Array = frame.facing
	var moves: Array = frame.moves
	var postures: Array = frame.postures
	var reacts: Array = frame.reactions
	var st_ticks: Array = frame.get("state_ticks", [frame.tick, frame.tick])
	for i in 2:
		fighters[i].position = Vector3(pos[i].x, 0.0, pos[i].y)
		fighters[i].rotation.y = atan2(-facing[i].x, -facing[i].y)
		var f_tick := float(maxi(2, int(st_ticks[i])))
		var mv: String = str(moves[i])
		fighters[i].pose(mv, str(postures[i]), f_tick, str(reacts[i]))
		fighters[i].set_flash(false)
		if mv in Beat.STRIKES and str(reacts[i]) == "":
			var c_tick := float(Beat.STRIKES[mv].tick)
			if f_tick >= c_tick - 6.0 and f_tick <= c_tick + 3.0:
				var seg: Array = fighters[i].get_active_trail_segment(mv)
				if seg.size() == 2:
					var is_high: bool = bool(Beat.STRIKES[mv].get("high", false))
					var arc_col := (Color(0.28, 0.94, 1.0) if i == 0 else Color(1.0, 0.34, 0.26)) if is_high else Color(1.0, 0.78, 0.22)
					vfx.record_arc(i, seg[0], seg[1], arc_col)
	for hit_ev in frame.hits:
		arena.trigger_impact(hit_ev.contact_pt, hit_ev.tier)
		var r_tier := "KO" if bool(hit_ev.ko) else str(hit_ev.tier)
		var combo_n := int(hit_ev.get("combo_count", 0))
		var is_hl: bool = bool(hit_ev.get("highlight", false)) or r_tier == "Guard Break" or r_tier == "KO" or combo_n >= 3
		vfx.burst(hit_ev.contact_pt, hit_ev.push_dir, r_tier)
		if combo_n >= 2:
			hud.set_combo_badge(combo_n)
		if is_hl:
			vfx.shockwave(Vector3(hit_ev.contact_pt.x, 0.02, hit_ev.contact_pt.z), Color("ff4a4a") if r_tier == "KO" else Color("ffd36b"))
			pixel_stage.trigger_impact_flash(0.058, true, 0.15)
			hud.pulse_speed_lines(1.0)
			if replay_cinema_mode:
				arena.set_cut(-0.42 if (int(frame.beat_idx) % 2 == 0) else 0.42, -0.05, 3.35, 23.0)
				_replay_cinema_timer = 0.38
		elif r_tier == "Clean Hit":
			pixel_stage.trigger_impact_flash(0.028, false, 0.08)
		arena.punch_camera(hit_ev.push_dir, hit_ev.push_mag * 0.85, -3.5 if is_hl else -1.4)
		_play_hit_sfx(str(hit_ev.get("move", Beat.JAB)), hit_ev.tier, hit_ev.ko, false, bool(hit_ev.get("wall_splat", false)), combo_n)
	var state_tag := "PAUSED · STEP" if replay.paused else ("CINEMA · x%.2f" % replay.speed_mult if replay_cinema_mode else "x%.2f" % replay.speed_mult)
	hud.refresh(beat.units, run.fight, int(frame.beat_idx) + 1, "REPLAY %s  ·  BEAT %d/%d" % [state_tag, int(frame.beat_idx) + 1, int(frame.beat_total)], false, true)


func _physics_process(delta: float) -> void:
	if phase == "Replay":
		_step_replay()
		return
	if phase != "Choreography":
		return
	if hitstop > 0.0:
		var raw_dt := delta / maxf(Engine.time_scale, 0.05)
		hitstop -= raw_dt
		if shake_target >= 0 and hitstop_max > 0.0:
			var prog := clampf(hitstop / hitstop_max, 0.0, 1.0)
			var vib := sin(prog * PI * 7.0) * 0.055 * prog
			fighters[shake_target].visual_offset = shake_dir * vib
			fighters[shake_target].rig_root.position = fighters[shake_target].visual_offset
		if hitstop <= 0.0:
			shake_target = -1
			for fighter in fighters:
				fighter.visual_offset = Vector3.ZERO
				if fighter.rig_root:
					fighter.rig_root.position = Vector3.ZERO
				fighter.set_flash(false)
				fighter.set_hit_modifier_paused(false)
			if _pending_slow_tail > 0.0:
				Engine.time_scale = _pending_slow_scale
				_slow_tail = _pending_slow_tail
				_pending_slow_tail = 0.0
				_pending_slow_scale = 1.0
		return

	var trace: Array = pending_sim.get("trace", [])
	if choreo_tick >= trace.size():
		arena.clear_cut()
		vfx.clear_arcs()
		var result: String = run.outcome()
		if result.is_empty():
			opening()
		else:
			phase = result
			sfx.set_pulse(false)
			refresh()
			_show_current_result()
		return

	var snap: Dictionary = trace[choreo_tick]
	var t_val: int = int(snap.tick)
	var positions: Array = snap.pos
	var moves: Array = snap.get("moves", pending_sim.moves)
	var postures: Array = snap.postures
	var supports: Array = snap.get("supports", ["TWO_FEET", "TWO_FEET"])
	var state_ticks: Array = snap.get("state_ticks", [t_val, t_val])
	var snap_reactions: Array = snap.get("reactions", reactions)
	var kb_speeds: Array = snap.get("kb_speed", [0.0, 0.0])
	var splat_now: int = int(snap.get("wall_splat", -1))
	choreo_tick += 1

	var eff_ticks := [
		float(beat.effective_tick(0, str(moves[0]))),
		float(beat.effective_tick(1, str(moves[1]))),
	]

	# Honest 1:1 anatomical spacing (Motion Warping removed per ADR-0012!)
	for i in 2:
		if not str(snap_reactions[i]).is_empty() and reactions[i] == "":
			reactions[i] = str(snap_reactions[i])
		var p_vec := Vector3(positions[i].x, 0.0, positions[i].y)
		var f_tick := float(maxi(2, int(state_ticks[i])))
		fighters[i].position = p_vec
		fighters[i].pose(str(moves[i]), str(postures[i]), f_tick, reactions[i], eff_ticks[i], str(supports[i]))

	var frame_hit_events := []
	var all_hits: Array = pending_sim.contacts
	var max_stop := 0.05
	var triggered := false
	while choreo_hit_cursor < all_hits.size() and int(all_hits[choreo_hit_cursor].tick) <= t_val:
		triggered = true
		var hit: Dictionary = all_hits[choreo_hit_cursor]
		choreo_hit_cursor += 1
		var target: int = hit.attacker if hit.tier == "Parried Off-Balance" else 1 - hit.attacker
		var is_ko: bool = int(beat.units[target].hp) == 0 or int(beat.units[hit.attacker].hp) == 0
		var is_kd: bool = bool(hit.get("knockdown", false))
		var vfx_tier := "KO" if int(beat.units[target].hp) == 0 else str(hit.tier)
		reactions[target] = "KO" if int(beat.units[target].hp) == 0 else ("Knockdown" if is_kd else str(hit.tier))
		if int(beat.units[hit.attacker].hp) == 0:
			reactions[hit.attacker] = "KO"
		fighters[target].set_flash(true, vfx_tier)
		fighters[target].set_hit_modifier_paused(true)
		fighters[hit.attacker].set_hit_modifier_paused(true)

		var atk_pos: Vector3 = fighters[hit.attacker].position
		var def_pos: Vector3 = fighters[1 - hit.attacker].position
		var m_cfg := MoveCatalog.get_move(str(hit.move))
		var high_hit: bool = str(m_cfg.get("zone", "HIGH")) == "HIGH"
		var solved_pt: Vector3 = hit.get("contact_pt", Vector3.ZERO)
		var contact_pt: Vector3 = solved_pt if solved_pt.length_squared() > 0.001 else fighters[hit.attacker].get_strike_contact_point(hit.move, fighters[1 - hit.attacker], high_hit)
		arena.trigger_impact(contact_pt, hit.tier)

		var push_dir := (def_pos - atk_pos)
		push_dir.y = 0.0
		if push_dir.length() > 0.001:
			push_dir = push_dir.normalized()
		var push_mag := float({"Guard Break": 0.65, "Clean Hit": 0.42, "Parried Off-Balance": 0.36}.get(hit.tier, 0.16)) * float(hit.get("stale_push", 1.0))
		var impulse_dir := -push_dir if hit.tier == "Parried Off-Balance" else push_dir
		# Layered reaction: full procedural snap on Graze/Parry, subtle amplification over Mixamo clip on Clean Hit/Guard Break
		var imp_str := float({"Guard Break": 0.55, "Clean Hit": 0.48, "Parried Off-Balance": 0.85, "Graze/Exchange": 0.72}.get(hit.tier, 0.45))
		fighters[target].apply_hit_impulse(impulse_dir, imp_str, high_hit)
		vfx.burst(contact_pt, impulse_dir, vfx_tier)
		vfx.dust(def_pos, 8 if is_kd else (5 if hit.tier == "Guard Break" else 2))

		var is_heavy_move: bool = hit.move in [Beat.CROSS, Beat.HOOK, Beat.ROUNDHOUSE, Beat.SWEEP, Beat.RUSH]
		var struct_brk: bool = bool(hit.get("structure_break", false))
		var w_splat: bool = bool(hit.get("wall_splat", false))
		var combo_n: int = int(hit.get("combo_count", 0))
		var momentum_bonus: float = clampf(float(maxi(0, combo_n - 1)), 0.0, 4.0)
		if hit.attacker == 0:
			hud.set_combo_badge(combo_n)
		if hit.tier in ["Guard Break", "Clean Hit"] or w_splat or is_ko:
			hud.pulse_speed_lines(1.0 if hit.tier == "Guard Break" or is_ko or combo_n >= 3 else 0.78)
		# Momentum escalation: tighter camera zoom + stronger hitstop & Sakuga flash as combo climbs!
		if hit.tier == "Guard Break" or struct_brk or is_ko or combo_n >= 3:
			pixel_stage.trigger_impact_flash(0.062, true, 0.16)
			sfx.duck_pulse(0.11)
			_pending_slow_tail = 0.20
			_pending_slow_scale = 0.38
		elif hit.tier == "Clean Hit":
			pixel_stage.trigger_impact_flash(0.032, false, 0.09)
			if is_heavy_move or combo_n >= 2:
				sfx.duck_pulse(0.08)
				_pending_slow_tail = 0.11 + 0.03 * momentum_bonus
				_pending_slow_scale = 0.56
		if w_splat:
			vfx.shockwave(Vector3(def_pos.x, 0.04, def_pos.z), Color("ff5a1f"))
			arena.punch_camera(-impulse_dir, 0.42, -5.0, 3.6)
			max_stop = maxf(max_stop, 0.16)
		if vfx_tier == "Guard Break" or vfx_tier == "KO":
			vfx.shockwave(Vector3(def_pos.x, 0.02, def_pos.z), Color("ff4a4a") if vfx_tier == "KO" else Color("ffd36b"))
		shake_target = target
		shake_dir = impulse_dir

		var fov_kick := (-4.8 if hit.tier == "Guard Break" else (-2.6 if hit.tier == "Clean Hit" else -0.8)) - momentum_bonus * 0.9
		var roll_deg := 3.2 if hit.tier == "Guard Break" else (1.8 if hit.tier == "Parried Off-Balance" else 1.2)
		arena.punch_camera(impulse_dir, push_mag * (1.0 + momentum_bonus * 0.12), fov_kick, roll_deg if hit.attacker == 0 else -roll_deg)
		cam_shake = maxf(cam_shake, float({"Guard Break": 0.28, "Parried Off-Balance": 0.18, "Clean Hit": 0.16}.get(hit.tier, 0.07)) + momentum_bonus * 0.02)
		var base_stop := float({"Guard Break": 0.15, "Parried Off-Balance": 0.11, "Clean Hit": 0.10 if is_heavy_move else 0.08}.get(hit.tier, 0.05))
		max_stop = maxf(max_stop, minf(0.18, base_stop + momentum_bonus * 0.015))
		_play_hit_sfx(hit.move, hit.tier, is_ko, struct_brk, w_splat, combo_n)
		var screen_pt := Vector2(640.0, 260.0)
		if arena.camera and DisplayServer.get_name() != "headless":
			screen_pt = arena.camera.unproject_position(contact_pt)
		hud.show_hitstop_dice(hit, screen_pt)
		fighters[target].pose(str(moves[target]), str(postures[target]), float(maxi(2, int(state_ticks[target]))), reactions[target], eff_ticks[target], str(supports[target]))
		frame_hit_events.append({
			"contact_pt": contact_pt,
			"tier": hit.tier,
			"move": hit.move,
			"push_dir": impulse_dir,
			"push_mag": push_mag,
			"ko": is_ko,
			"combo_count": combo_n,
			"wall_splat": w_splat,
			"highlight": (hit.tier == "Guard Break" or is_ko or struct_brk or w_splat or combo_n >= 3),
		})
	if triggered:
		hitstop = max_stop
		hitstop_max = max_stop
		arena.set_postures(beat.units)
		describe()

	# Dynamic Wall-Splat during knockback slide
	if splat_now >= 0 and not triggered:
		var sp_pos: Vector3 = fighters[splat_now].position
		vfx.shockwave(Vector3(sp_pos.x, 0.04, sp_pos.z), Color("ff5a1f"))
		vfx.burst(sp_pos + Vector3(0.0, 0.95, 0.0), -shake_dir, "Guard Break")
		pixel_stage.trigger_impact_flash(0.055, true, 0.14)
		arena.punch_camera(-shake_dir, 0.40, -4.5, 3.0)
		sfx.play("hit_wall_splat", 1.0, -1.5)
		hud.pulse_speed_lines(1.0)
		hitstop = 0.12
		hitstop_max = 0.12

	replay.record_tick(t_val, positions, postures, reactions, frame_hit_events, state_ticks, moves)
	for i in 2:
		var mv: String = str(moves[i])
		var f_tick := float(maxi(2, int(state_ticks[i])))
		# 3D curved strike arc ribbon along real limb trajectory during active swing window
		if MoveCatalog.is_strike(mv) and reactions[i] == "":
			var c_tick: float = eff_ticks[i] if eff_ticks[i] > 1.0 else 20.0
			if f_tick >= c_tick - 6.0 and f_tick <= c_tick + 3.0:
				var seg: Array = fighters[i].get_active_trail_segment(mv)
				if seg.size() == 2:
					var is_high: bool = str(MoveCatalog.get_move(mv).get("zone", "HIGH")) == "HIGH"
					var c_lvl := int(beat.units[i].get("combo_count", 0))
					var arc_col := (Color(0.28, 0.94, 1.0) if i == 0 else Color(1.0, 0.34, 0.26)) if is_high else Color(1.0, 0.78, 0.22)
					if i == 0 and c_lvl >= 3:
						arc_col = Color(1.0, 0.36, 0.16)
					elif i == 0 and c_lvl == 2:
						arc_col = Color(1.0, 0.84, 0.26)
					vfx.record_arc(i, seg[0], seg[1], arc_col)
		# Continuous skid dust while sliding from real knockback
		if float(kb_speeds[i]) > 0.045 and (t_val % 2 == 0):
			var slide_dir := Vector3(beat.units[i].knockback_vel.x, 0.0, beat.units[i].knockback_vel.y)
			vfx.skid_dust(fighters[i].position, slide_dir)
		if mv in [Beat.STEP, "Left", "Right", Beat.ROLL, Beat.SLIDE, Beat.RUSH, Beat.SWEEP]:
			if int(f_tick) == 4 or int(f_tick) == int(fighters[i]._clip_cfg(mv).get("contact_tick", 16)):
				vfx.dust(fighters[i].position)
	if choreo_tick == trace.size() and pending_sim.contacts.is_empty():
		describe()


func _play_hit_sfx(move_name: String, tier: String, is_ko: bool, struct_break: bool = false, wall_splat: bool = false, combo_count: int = 0) -> void:
	var is_heavy: bool = move_name in [Beat.CROSS, Beat.HOOK, Beat.ROUNDHOUSE, Beat.SWEEP, Beat.RUSH]
	var pitch_boost := 1.0 + clampf(float(maxi(0, combo_count - 1)) * 0.08, 0.0, 0.36)
	match tier:
		"Guard Break":
			sfx.play("hit_bone_crack", pitch_boost, -1.0)
			sfx.play("guard_break", 1.0, -2.5)
		"Parried Off-Balance":
			sfx.play("parry", 1.0, -2.5)
		"Clean Hit":
			sfx.play("hit_heavy" if is_heavy else "hit_light", pitch_boost, -1.5 if is_heavy else -2.5)
			if combo_count >= 3:
				sfx.play("hit_heavy", 0.92, -4.5)
		_:
			sfx.play("graze", 1.0, -5.0)
	if struct_break:
		sfx.play("hit_bone_crack", 0.92, -1.5)
	if wall_splat:
		sfx.play("hit_wall_splat", 1.0, -1.5)
	if is_ko:
		sfx.play("ko_gong", 1.0, -2.0)


func _play_tier_sfx(tier: String, is_ko: bool) -> void:
	_play_hit_sfx(Beat.JAB, tier, is_ko)


func describe() -> void:
	var lines := PackedStringArray()
	for hit in beat.contacts:
		var loss := " −%d PIP" % int(hit.damage) if int(hit.damage) > 0 else ""
		var extra := ""
		if int(hit.get("counter_damage", 0)) > 0:
			extra += " (Counter -%dP)" % int(hit.counter_damage)
		if int(hit.get("heal", 0)) > 0:
			extra += " (+%dP)" % int(hit.heal)
		if bool(hit.get("interrupted", false)):
			extra += " [INTERRUPT]"
		if bool(hit.get("leg_buckle", false)):
			extra += " [LEG BUCKLE]"
		if bool(hit.get("wall_splat", false)):
			extra += " [WALL SPLAT]"
		if bool(hit.get("knockdown", false)):
			extra += " [KNOCKDOWN]"
		var h_zone := str(hit.get("zone", "")).to_upper()
		if not h_zone.is_empty():
			extra += " [%s]" % ("LIVER" if h_zone == "TORSO_LOWER" else h_zone)
		lines.append("%s %s · %s · %s%s%s" % [
			"P1" if hit.attacker == 0 else "P2", hit.move, hit.math, hit.tier, loss, extra])
	var a: Dictionary = beat.units[0]
	var b: Dictionary = beat.units[1]
	if lines.is_empty():
		var code: String = str(pending_sim.get("outcome_code", "NEUTRAL"))
		var reason := "Whiff"
		if code == "FUMBLE":
			reason = "Fumble!"
		elif bool(a.get("whiff_stagger", false)) or bool(b.get("whiff_stagger", false)):
			reason = "Whiff Over-Extended -> Off-Balance"
		elif a.move in ["Left", "Right"] or b.move in ["Left", "Right"]:
			reason = "Depth Sidestep"
		elif a.move == Beat.ROLL or b.move == Beat.ROLL:
			reason = "Evasive Roll"
		elif a.move == Beat.SLIDE or b.move == Beat.SLIDE:
			reason = "High/Low Duck"
		lines.append("%s / %s · %s · No contact" % [a.move, b.move, reason])
		var evaded := reason in ["Depth Sidestep", "Evasive Roll", "High/Low Duck"]
		hud.show_callout(
			reason.to_upper(),
			"%s vs %s  ·  Posture: %s / %s" % [a.move, b.move, a.posture, b.posture],
			Color("#f27266") if code == "FUMBLE" else (Color("#53e2dc") if evaded else Color("#9fb0c8"))
		)
	else:
		var lead_hit: Dictionary = beat.contacts[-1]
		var accent := Color("#f5c66c")
		if lead_hit.tier == "Guard Break":
			accent = Color("#f27266")
		elif lead_hit.tier == "Parried Off-Balance":
			accent = Color("#53e2dc")
		var dmg_txt := "  -%d PIP" % int(lead_hit.damage) if int(lead_hit.damage) > 0 else ""
		hud.show_callout(
			"%s!%s" % [str(lead_hit.tier).to_upper(), dmg_txt],
			" | ".join(lines),
			accent
		)
	log_text = (run.upgrade + "  ·  " if run.upgrade else "") + "  |  ".join(lines) + "  ·  " + a.posture + " / " + b.posture
	refresh()
