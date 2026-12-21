extends Node3D

const Beat = preload("res://beat.gd")
const Run = preload("res://run.gd")
const WINDOW = 1.8

var arena
var run
var fighters := []
var hurtboxes := []
var hitboxes := []
var hud
var beat
var number := 0
var phase := ""
var intent := ""
var remaining := 0.0
var deadline_ms := 0
var hitstop := 0.0
var cam_shake := 0.0
var last_msec := 0
var reactions := ["", ""]
var log_text := ""
var run_seed := 0
var deck_mode := false


func _ready() -> void:
	arena = preload("res://arena.gd").new()
	add_child(arena)
	for i in 2:
		var fighter := preload("res://fighter.gd").new()
		add_child(fighter)
		fighter.setup(i == 0)
		fighters.append(fighter)
		hurtboxes.append(volume(fighter, true))
		hitboxes.append(volume(fighter, false))
	hud = preload("res://hud.gd").new()
	add_child(hud)
	hud.picked.connect(choose)
	hud.upgraded.connect(upgrade)
	hud.deck_toggled.connect(toggle_deck_mode)
	hud.gauntlet_requested.connect(enter_gauntlet)
	last_msec = Time.get_ticks_msec()
	restart()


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
	Engine.time_scale = 1


func toggle_deck_mode() -> void:
	deck_mode = not deck_mode
	restart()


func enter_gauntlet() -> void:
	if run and run.continue_gauntlet():
		start_fight()


func restart() -> void:
	cam_shake = 0.0
	arena.impact_timer = 0.0
	arena.impact_root.visible = false
	for fighter in fighters:
		fighter.visual_offset = Vector3.ZERO
		flash(fighter, false)
	hud.clear_callout()
	run = Run.new(run_seed if run_seed else randi(), deck_mode)
	start_fight()


func upgrade(index: int) -> void:
	if run.pick(index):
		start_fight()


func start_fight() -> void:
	hud.clear_result()
	hud.clear_callout()
	hud.set_upgrade(run.upgrade)
	beat = run.beat
	number = 0
	hitstop = 0.0
	cam_shake = 0.0
	log_text = "Read the wind-up. Pick a move before time runs out."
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
	deadline_ms = Time.get_ticks_msec() + int(WINDOW * 1000)
	reactions = ["", ""]
	Engine.time_scale = 0.08
	_reset_hurtboxes()
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].visual_offset = Vector3.ZERO
		fighters[i].position = Vector3(u.pos.x, 0, u.pos.y)
		fighters[i].rotation.y = atan2(-u.facing.x, -u.facing.y)
		fighters[i].pose("" if i == 0 else intent, u.posture, 0.0, "")
	arena.set_telegraph(beat.units[1].pos, beat.units[1].facing, intent, true)
	arena.set_postures(beat.units)
	hud.clear_callout()
	hud.set_telegraph(intent)
	hud.countdown(1.0)
	refresh()


func refresh() -> void:
	hud.set_moves(run.hand, run.deck_mode, run.draw_pile.size(), run.discard_pile.size(), run.enemy_name())
	hud.refresh(beat.units, run.fight, number, log_text, phase == "DecisionWindow")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			restart()
		elif event.keycode == KEY_D:
			toggle_deck_mode()
		elif event.keycode == KEY_N and phase == "Victory":
			enter_gauntlet()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			if phase == "Upgrade":
				upgrade(event.keycode - KEY_1)
			else:
				choose(event.keycode - KEY_1)


func choose(index: int) -> void:
	if phase != "DecisionWindow":
		return
	if Time.get_ticks_msec() >= deadline_ms:
		index = -1
	phase = "Execution"
	Engine.time_scale = 1.0
	var picked_move := ""
	if index >= 0 and index < run.hand.size():
		picked_move = run.hand[index]
	beat.commit(picked_move, intent)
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
	arena.set_postures(beat.units)
	hud.set_telegraph("")
	hud.countdown(0.0)
	refresh()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var wall_dt := clampf((now - last_msec) / 1000.0, 0.0, 0.05)
	last_msec = now
	cam_shake = maxf(0.0, cam_shake - wall_dt * 1.35)
	arena.step_vfx(wall_dt)
	for fighter in fighters:
		fighter.visual_offset = fighter.visual_offset.lerp(Vector3.ZERO, clampf(wall_dt * 14.0, 0.0, 1.0))
	if fighters.size() == 2:
		arena.frame_fighters(fighters[0].position, fighters[1].position, phase == "DecisionWindow", cam_shake, wall_dt)


func _physics_process(delta: float) -> void:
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
		if hitstop <= 0.0:
			for fighter in fighters:
				flash(fighter, false)
		return
	beat.advance()
	var hits := []
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].position = Vector3(u.pos.x, 0, u.pos.y)
		if beat.active(i) and hitboxes[i].overlaps_area(hurtboxes[1 - i]):
			hits.append(i)
	if hits:
		var count: int = beat.contacts.size()
		beat.resolve_tick(hits)
		arena.set_postures(beat.units)
		var max_stop := 0.05
		for hit in beat.contacts.slice(count):
			var target: int = hit.attacker if hit.tier == "Parried Off-Balance" else 1 - hit.attacker
			reactions[target] = "KO" if beat.units[target].hp == 0 else hit.tier
			flash(fighters[target], true)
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
			if hit.tier == "Parried Off-Balance":
				fighters[target].visual_offset = -push_dir * push_mag
			else:
				fighters[target].visual_offset = push_dir * push_mag
			cam_shake = maxf(cam_shake, float({"Guard Break": 0.22, "Parried Off-Balance": 0.16, "Clean Hit": 0.14}.get(hit.tier, 0.07)))
			max_stop = maxf(max_stop, float({"Guard Break": 0.13, "Parried Off-Balance": 0.10, "Clean Hit": 0.09}.get(hit.tier, 0.05)))
		hitstop = max_stop
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].pose(u.move, u.posture, beat.elapsed, reactions[i])
	if hits or beat.elapsed == 27:
		describe()
	if beat.elapsed >= 45:
		var result: String = run.outcome()
		if result.is_empty():
			opening()
		else:
			phase = result
			refresh()
			hud.show_result(result, run.draft_offers, run.fight)


func flash(fighter: Node, on: bool) -> void:
	for mesh in fighter.find_children("*", "MeshInstance3D", true, false):
		if on:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.material_overlay = mat
		else:
			mesh.material_overlay = null


func describe() -> void:
	var lines := PackedStringArray()
	for hit in beat.contacts:
		var loss := " −%d" % hit.damage if hit.damage else ""
		lines.append("%s %s · %s · %s%s" % [
			"P1" if hit.attacker == 0 else "P2", hit.move, hit.math, hit.tier, loss])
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
