extends Node3D

const Beat = preload("res://beat.gd")
const Relics = preload("res://relics.gd")
const Replay = preload("res://replay.gd")
const Run = preload("res://run.gd")
const WINDOW = 1.8

var arena
var vfx
var sfx
var pixel_stage
var replay
var run
var fighters := []
var hurtboxes := []
var hitboxes := []
var hud
var beat
var number := 0
var phase := ""
var saved_result := ""
var saved_phase := ""
var saved_time_scale := 1.0
var paused_remaining_ms := 0
var title_cursor := 0
var pause_cursor := 0
var _dragging_cam := false
var _title_idle_t := 0.0
var intent := ""
var remaining := 0.0
var deadline_ms := 0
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
		hurtboxes.append(volume(fighter, true))
		hitboxes.append(volume(fighter, false))

	hud = preload("res://hud.gd").new()
	add_child(hud)
	hud.set_stage_toggles(pixel_stage.enabled, sfx.muted)
	last_msec = Time.get_ticks_msec()
	show_title()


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


func show_title() -> void:
	phase = "Title"
	saved_phase = ""
	title_cursor = 0
	Engine.time_scale = 1.0
	pixel_stage.set_slowmo(0.0)
	sfx.set_slowmo(false)
	sfx.set_pulse(false)
	arena.reset_camera()
	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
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


func toggle_pause() -> void:
	if phase == "Paused":
		phase = saved_phase
		Engine.time_scale = saved_time_scale
		if phase == "DecisionWindow":
			deadline_ms = Time.get_ticks_msec() + paused_remaining_ms
			pixel_stage.set_slowmo(1.0)
			sfx.set_slowmo(true)
		hud.hide_pause()
		sfx.play("ui_click")
		return
	if phase in ["DecisionWindow", "Execution", "Replay"]:
		saved_phase = phase
		saved_time_scale = Engine.time_scale
		if phase == "DecisionWindow":
			paused_remaining_ms = maxi(0, deadline_ms - Time.get_ticks_msec())
		phase = "Paused"
		pause_cursor = 0
		Engine.time_scale = 0.0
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


func volume(parent: Node3D, hurt: bool) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 1 if hurt else 0
	area.collision_mask = 0 if hurt else 1
	area.monitoring = not hurt
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 1.65, 0.4)
	shape.shape = box
	area.add_child(shape)
	parent.add_child(area)
	area.position.y = 0.86
	return area


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func toggle_deck_mode() -> void:
	sfx.play("ui_click")
	deck_mode = not deck_mode
	restart()


func toggle_pixel_mode() -> void:
	var on: bool = pixel_stage.toggle()
	hud.set_stage_toggles(on, sfx.muted)
	sfx.play("ui_click")


func toggle_mute_mode() -> void:
	var muted: bool = sfx.toggle_mute()
	hud.set_stage_toggles(pixel_stage.enabled, muted)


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
	pixel_stage.set_slowmo(0.0)
	sfx.set_slowmo(false)
	hud.clear_result()
	hud.clear_callout()
	hud.clear_dice_burst()
	hud.set_telegraph("")
	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)


func _stop_replay() -> void:
	replay.stop_playback()
	phase = saved_result
	for fighter in fighters:
		fighter.visual_offset = Vector3.ZERO
		fighter.set_flash(false)
	refresh()
	_show_current_result()


func _show_current_result() -> void:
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
	arena.reset_camera()
	arena.impact_timer = 0.0
	arena.impact_root.visible = false
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	vfx.reset()
	for fighter in fighters:
		fighter.visual_offset = Vector3.ZERO
		fighter.set_flash(false)
	fighters[0].apply_profile(_player_visual())
	hud.clear_callout()
	hud.clear_dice_burst()
	run = Run.new(run_seed if run_seed else randi(), deck_mode)
	start_fight()


func upgrade(index: int) -> void:
	if run.pick(index):
		sfx.play("ui_click")
		start_fight()


func start_fight() -> void:
	hud.clear_result()
	hud.clear_callout()
	hud.clear_dice_burst()
	hud.set_upgrade(run.upgrade)
	replay.clear()
	beat = run.beat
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
	log_text = "Read the wind-up. Pick a move before time runs out."
	sfx.set_pulse(true)
	opening()


func _reset_hurtboxes() -> void:
	for hb in hurtboxes:
		hb.collision_layer = 1
		hb.position.y = 0.86
		hb.get_child(0).shape.size = Vector3(0.4, 1.65, 0.4)


func opening() -> void:
	beat.begin()
	number += 1
	if number > 1:
		run.deal_hand()
	intent = run.telegraph(number)
	phase = "DecisionWindow"
	remaining = WINDOW
	reactions = ["", ""]
	shake_target = -1
	Engine.time_scale = 0.08
	pixel_stage.set_slowmo(1.0)
	sfx.set_slowmo(true)
	sfx.play("slowmo_dive", 1.0, -7.0)
	_reset_hurtboxes()
	replay.begin_beat(beat.units)
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].visual_offset = Vector3.ZERO
		fighters[i].position = Vector3(u.pos.x, 0, u.pos.y)
		fighters[i].rotation.y = atan2(-u.facing.x, -u.facing.y)
		fighters[i].pose("" if i == 0 else intent, u.posture, 0.0, "")
	arena.set_telegraph(beat.units[1].pos, beat.units[1].facing, intent, true)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_postures(beat.units)
	hud.clear_callout()
	hud.clear_dice_burst()
	hud.set_telegraph(intent)
	hud.countdown(1.0)
	refresh()
	deadline_ms = Time.get_ticks_msec() + int(WINDOW * 1000)


func refresh() -> void:
	hud.set_moves(run.hand, run.deck_mode, run.draw_pile.size(), run.discard_pile.size(), run.enemy_name(), beat.units)
	hud.refresh(beat.units, run.fight, number, log_text, phase == "DecisionWindow", phase == "Replay")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging_cam = event.pressed
		if event.pressed and event.double_click:
			arena.reset_camera()
		return
	if event is InputEventMouseMotion:
		if _dragging_cam:
			arena.orbit_by(event.relative)
		else:
			var vp_size := get_viewport().get_visible_rect().size
			if vp_size.x > 1.0 and vp_size.y > 1.0:
				var norm := Vector2(event.position.x / vp_size.x * 2.0 - 1.0, event.position.y / vp_size.y * 2.0 - 1.0)
				arena.set_mouse_parallax(norm)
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
		if phase in ["DecisionWindow", "Execution", "Replay"]:
			toggle_pause()
		elif phase in ["Upgrade", "Victory", "Defeat", "Double KO"]:
			show_title()
	elif event.keycode == KEY_R:
		restart()
	elif event.keycode == KEY_C:
		arena.reset_camera()
	elif event.keycode == KEY_D:
		toggle_deck_mode()
	elif event.keycode == KEY_P:
		toggle_pixel_mode()
	elif event.keycode == KEY_M:
		toggle_mute_mode()
	elif event.keycode == KEY_SPACE:
		if phase == "Replay":
			_stop_replay()
		elif phase in ["Upgrade", "Victory", "Defeat", "Double KO"] and replay.has_frames():
			start_replay()
	elif event.keycode == KEY_N and phase == "Victory":
		enter_gauntlet()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		if phase == "Upgrade":
			upgrade(event.keycode - KEY_1)
		elif event.keycode <= KEY_6:
			choose(event.keycode - KEY_1)


func choose(index: int) -> void:
	if phase != "DecisionWindow":
		return
	if Time.get_ticks_msec() >= deadline_ms:
		index = -1
	phase = "Execution"
	Engine.time_scale = 1.0
	pixel_stage.set_slowmo(0.0)
	sfx.set_slowmo(false)

	var picked_move := ""
	if index >= 0 and index < run.hand.size():
		picked_move = run.hand[index]
	run.record_player_move(picked_move)
	beat.commit(picked_move, intent)
	replay.set_moves(beat.units[0].move, beat.units[1].move)
	_play_move_whoosh(beat.units[0].move)

	_reset_hurtboxes()
	for i in 2:
		var move: String = beat.units[i].move
		if move == Beat.ROLL:
			hurtboxes[i].collision_layer = 0
		elif move == Beat.SLIDE:
			hurtboxes[i].position.y = 0.40
			hurtboxes[i].get_child(0).shape.size = Vector3(0.4, 0.80, 0.4)
		if move in Beat.STRIKES:
			var s: Dictionary = Beat.STRIKES[move]
			var length: float = s.reach - 0.2
			var hit_y := 1.32 if s.get("high", false) else (0.31 if move in [Beat.SWEEP, Beat.SLIDE] else 0.88)
			var hit_h := 0.48 if move in [Beat.HOOK, Beat.RUSH] else 0.28
			hitboxes[i].position = Vector3(0, hit_y, -length / 2.0)
			hitboxes[i].get_child(0).shape.size = Vector3(2.0 * (s.width - 0.2), hit_h, length)
	arena.set_telegraph(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_player_preview(Vector2.ZERO, Vector2.RIGHT, "", false)
	arena.set_postures(beat.units)
	hud.clear_stage_card()
	hud.set_telegraph("")
	hud.countdown(0.0)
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
	cam_shake = maxf(0.0, cam_shake - wall_dt * 1.35)
	arena.step_vfx(wall_dt)
	vfx.step(wall_dt)
	hud.step_fx(wall_dt)
	if hitstop <= 0.0:
		for fighter in fighters:
			fighter.visual_offset = fighter.visual_offset.lerp(Vector3.ZERO, clampf(wall_dt * 14.0, 0.0, 1.0))
	if fighters.size() == 2:
		arena.frame_fighters(fighters[0].position, fighters[1].position, phase == "DecisionWindow", cam_shake, wall_dt, false)


func _step_replay() -> void:
	var frame: Dictionary = replay.step_playback()
	if not frame.get("active", false):
		_stop_replay()
		return
	var pos: Array = frame.pos
	var facing: Array = frame.facing
	var moves: Array = frame.moves
	var postures: Array = frame.postures
	var reacts: Array = frame.reactions
	for i in 2:
		fighters[i].position = Vector3(pos[i].x, 0, pos[i].y)
		fighters[i].rotation.y = atan2(-facing[i].x, -facing[i].y)
		fighters[i].pose(moves[i], postures[i], float(frame.tick), reacts[i])
		fighters[i].set_flash(false)
	for hit_ev in frame.hits:
		arena.trigger_impact(hit_ev.contact_pt, hit_ev.tier)
		var r_tier := "KO" if bool(hit_ev.ko) else str(hit_ev.tier)
		vfx.burst(hit_ev.contact_pt, hit_ev.push_dir, r_tier)
		if r_tier == "Guard Break" or r_tier == "KO":
			var r_wave_col := Color("ff4a4a") if r_tier == "KO" else Color("ffd36b")
			vfx.shockwave(Vector3(hit_ev.contact_pt.x, 0.02, hit_ev.contact_pt.z), r_wave_col)
		arena.punch_camera(hit_ev.push_dir, hit_ev.push_mag * 0.6, -2.5 if hit_ev.tier == "Guard Break" else 0.0)
		_play_tier_sfx(hit_ev.tier, hit_ev.ko)
	hud.refresh(beat.units, run.fight, int(frame.beat_idx) + 1, "FULL-SPEED REPLAY  ·  BEAT %d/%d  ·  [SPACE] EXIT" % [int(frame.beat_idx) + 1, int(frame.beat_total)], false, true)


func _physics_process(delta: float) -> void:
	if phase == "Replay":
		_step_replay()
		return
	if phase == "DecisionWindow":
		remaining = (deadline_ms - Time.get_ticks_msec()) / 1000.0
		hud.countdown(maxf(0.0, remaining / WINDOW))
		for i in 2:
			fighters[i].pose("" if i == 0 else intent, beat.units[i].posture, 1.0 - remaining / WINDOW, "")
		if remaining <= 0.0:
			choose(-1)
		return
	if phase != "Execution":
		return
	if hitstop > 0.0:
		hitstop -= delta
		if shake_target >= 0 and hitstop_max > 0.0:
			var vib := sin((hitstop / hitstop_max) * PI * 6.0) * 0.055 * (hitstop / hitstop_max)
			fighters[shake_target].visual_offset = shake_dir * vib
		if hitstop <= 0.0:
			shake_target = -1
			for fighter in fighters:
				fighter.set_flash(false)
		return

	beat.advance()
	var hits := []
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].position = Vector3(u.pos.x, 0, u.pos.y)
		if beat.active(i) and hitboxes[i].overlaps_area(hurtboxes[1 - i]):
			hits.append(i)
	if beat.active(0) or beat.active(1):
		beat.note_evasions(hits)

	var frame_hit_events := []
	if hits:
		var count: int = beat.contacts.size()
		beat.resolve_tick(hits)
		arena.set_postures(beat.units)
		var max_stop := 0.05
		for hit in beat.contacts.slice(count):
			var target: int = hit.attacker if hit.tier == "Parried Off-Balance" else 1 - hit.attacker
			var is_ko: bool = beat.units[target].hp == 0 or beat.units[hit.attacker].hp == 0
			reactions[target] = "KO" if beat.units[target].hp == 0 else hit.tier
			if beat.units[hit.attacker].hp == 0:
				reactions[hit.attacker] = "KO"
			fighters[target].set_flash(true, "KO" if beat.units[target].hp == 0 else hit.tier)

			var atk_pos: Vector3 = fighters[hit.attacker].position
			var def_pos: Vector3 = fighters[1 - hit.attacker].position
			var contact_y := 1.28 if Beat.STRIKES[hit.move].get("high", false) else (0.42 if hit.move in [Beat.SWEEP, Beat.SLIDE] else 0.96)
			var contact_pt := (atk_pos + def_pos) * 0.5 + Vector3(0.0, contact_y, 0.0)
			arena.trigger_impact(contact_pt, hit.tier)

			var push_dir := (def_pos - atk_pos)
			push_dir.y = 0.0
			if push_dir.length() > 0.001:
				push_dir = push_dir.normalized()
			var push_mag := float({"Guard Break": 0.28, "Clean Hit": 0.18, "Parried Off-Balance": 0.14}.get(hit.tier, 0.08))
			var impulse_dir := -push_dir if hit.tier == "Parried Off-Balance" else push_dir
			var vfx_tier := "KO" if beat.units[target].hp == 0 else str(hit.tier)
			vfx.burst(contact_pt, impulse_dir, vfx_tier)
			if vfx_tier == "Guard Break" or vfx_tier == "KO":
				var wave_col := Color("ff4a4a") if vfx_tier == "KO" else Color("ffd36b")
				vfx.shockwave(Vector3(def_pos.x, 0.02, def_pos.z), wave_col)
			fighters[target].visual_offset = impulse_dir * push_mag
			shake_target = target
			shake_dir = impulse_dir

			var fov_kick := -3.0 if hit.tier == "Guard Break" else (-1.5 if hit.tier == "Clean Hit" else 0.0)
			var roll_deg := 2.2 if hit.tier == "Guard Break" else (1.4 if hit.tier == "Parried Off-Balance" else 0.8)
			arena.punch_camera(impulse_dir, push_mag * 0.75, fov_kick, roll_deg if hit.attacker == 0 else -roll_deg)
			cam_shake = maxf(cam_shake, float({"Guard Break": 0.22, "Parried Off-Balance": 0.16, "Clean Hit": 0.14}.get(hit.tier, 0.07)))
			max_stop = maxf(max_stop, float({"Guard Break": 0.13, "Parried Off-Balance": 0.10, "Clean Hit": 0.09}.get(hit.tier, 0.05)))

			_play_tier_sfx(hit.tier, is_ko)
			_show_world_dice_burst(contact_pt, hit)
			frame_hit_events.append({
				"contact_pt": contact_pt,
				"tier": hit.tier,
				"push_dir": impulse_dir,
				"push_mag": push_mag,
				"ko": is_ko,
			})
		hitstop = max_stop
		hitstop_max = max_stop

	replay.record_tick(beat.elapsed, beat.units, reactions, frame_hit_events)
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].pose(u.move, u.posture, beat.elapsed, reactions[i])
		var mv: String = u.move
		if mv in [Beat.STEP, "Left", "Right", Beat.ROLL, Beat.SLIDE, Beat.RUSH, Beat.SWEEP]:
			var c_tick := int(fighters[i].CLIP_MAP[mv].contact_tick)
			if beat.elapsed == 4 or beat.elapsed == c_tick:
				vfx.dust(fighters[i].position)
	if hits or beat.elapsed == 27:
		describe()
	if beat.elapsed >= 45:
		var result: String = run.outcome()
		if result.is_empty():
			opening()
		else:
			phase = result
			sfx.set_pulse(false)
			refresh()
			_show_current_result()


func _play_tier_sfx(tier: String, is_ko: bool) -> void:
	sfx.play("dice_tick", 1.0, -5.0)
	match tier:
		"Guard Break":
			sfx.play("guard_break", 1.0, -2.0)
		"Parried Off-Balance":
			sfx.play("parry", 1.0, -3.0)
		"Clean Hit":
			sfx.play("clean_hit", 1.0, -3.0)
		_:
			sfx.play("graze", 1.0, -5.0)
	if is_ko:
		sfx.play("ko_gong", 1.0, -2.0)


func _show_world_dice_burst(contact_pt: Vector3, hit: Dictionary) -> void:
	if not arena.camera or DisplayServer.get_name() == "headless":
		return
	var screen_pt: Vector2 = arena.camera.unproject_position(contact_pt + Vector3(0.0, 0.35, 0.0))
	var ad: Array = hit.get("atk_dice", [0, 0])
	var dd: Array = hit.get("def_dice", [0, 0])
	var txt := "[%d][%d]%+d vs [%d][%d]%+d  ·  %s" % [
		ad[0], ad[1], int(hit.get("atk_mod", 0)),
		dd[0], dd[1], int(hit.get("def_mod", 0)),
		str(hit.tier).to_upper(),
	]
	var accent := Color("#ffce78")
	if hit.tier == "Guard Break":
		accent = Color("#ff8077")
	elif hit.tier == "Parried Off-Balance":
		accent = Color("#59e6e5")
	hud.show_dice_burst(screen_pt, txt, accent)


func flash(fighter: Node, on: bool, tier: String = "Clean Hit") -> void:
	fighter.set_flash(on, tier)


func describe() -> void:
	var lines := PackedStringArray()
	for hit in beat.contacts:
		var loss := " −%d" % hit.damage if hit.damage else ""
		var extra := ""
		if int(hit.get("counter_damage", 0)) > 0:
			extra += " (Counter -%d)" % int(hit.counter_damage)
		if int(hit.get("heal", 0)) > 0:
			extra += " (+%d HP)" % int(hit.heal)
		lines.append("%s %s · %s · %s%s%s" % [
			"P1" if hit.attacker == 0 else "P2", hit.move, hit.math, hit.tier, loss, extra])
	var a: Dictionary = beat.units[0]
	var b: Dictionary = beat.units[1]
	if lines.is_empty():
		var reason := "No strike"
		if a.move in Beat.STRIKES or b.move in Beat.STRIKES:
			reason = "Outside reach"
			if a.move in ["Left", "Right"] or b.move in ["Left", "Right"]:
				reason = "Depth Sidestep"
			elif a.move == Beat.ROLL or b.move == Beat.ROLL:
				reason = "Evasive Roll"
			elif a.move == Beat.SLIDE or b.move == Beat.SLIDE:
				reason = "High/Low Duck"
		lines.append("%s / %s · %s · No contact · No Check" % [a.move, b.move, reason])
		var evaded := reason in ["Depth Sidestep", "Evasive Roll", "High/Low Duck"]
		hud.show_callout(
			"EVADED — %s" % reason.to_upper() if evaded else reason.to_upper(),
			"%s vs %s  ·  No contact  ·  Posture: %s / %s" % [a.move, b.move, a.posture, b.posture],
			Color("#59e6e5") if evaded else Color("#abbad2")
		)
	else:
		var lead_hit: Dictionary = beat.contacts[-1]
		var accent := Color("#ffce78")
		if lead_hit.tier == "Guard Break":
			accent = Color("#ff8077")
		elif lead_hit.tier == "Parried Off-Balance":
			accent = Color("#59e6e5")
		var dmg_txt := "  -%d HP" % lead_hit.damage if lead_hit.damage > 0 else ""
		hud.show_callout(
			"%s!%s" % [lead_hit.tier.to_upper(), dmg_txt],
			" | ".join(lines) + "  ·  Posture: %s / %s" % [a.posture, b.posture],
			accent
		)
		if beat.contacts.size() == 1:
			var responder: Dictionary = beat.units[1 - beat.contacts[0].attacker]
			var response: String = responder.move
			if response in Beat.STRIKES:
				var tick: int = Beat.STRIKES[response].tick
				if responder.hp == 0 and tick > beat.contacts[0].tick:
					response += " cancelled by KO"
				elif tick > beat.elapsed:
					response += " pending"
				else:
					response += " missed"
			lines.append(response)
	log_text = (run.upgrade + "   ·   " if run.upgrade else "") + "   |   ".join(lines) + "   ·   " + a.posture + " / " + b.posture
	refresh()
