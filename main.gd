extends Node3D

const Beat = preload("res://beat.gd")
const WINDOW = 1.8
const Run = preload("res://run.gd")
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
var reactions := ["",""]
var log_text := ""
var run_seed := 0

func _ready() -> void:
	add_child(preload("res://arena.gd").new())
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
	restart()

func volume(parent: Node3D, hurt: bool) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 1 if hurt else 0
	area.collision_mask = 0 if hurt else 1
	area.monitoring = not hurt
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.4, 1.65, .4)
	shape.shape = box
	area.add_child(shape)
	parent.add_child(area)
	area.position.y = .86
	return area

func _exit_tree() -> void:
	Engine.time_scale = 1

func restart() -> void:
	for fighter in fighters:
		flash(fighter, false)
	run = Run.new(run_seed if run_seed else randi())
	start_fight()

func upgrade(index: int) -> void:
	if run.pick(index):
		start_fight()

func start_fight() -> void:
	hud.clear_result()
	hud.set_upgrade(run.upgrade)
	beat = run.beat
	number = 0
	hitstop = 0
	log_text = "Read the wind-up. Pick a move before time runs out."
	opening()

func opening() -> void:
	beat.begin()
	number += 1
	intent = run.telegraph(number)
	phase = "DecisionWindow"
	remaining = WINDOW
	deadline_ms = Time.get_ticks_msec() + int(WINDOW * 1000)
	reactions = ["",""]
	Engine.time_scale = .08
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].position = Vector3(u.pos.x,0,u.pos.y)
		fighters[i].rotation.y = atan2(-u.facing.x,-u.facing.y)
		fighters[i].pose("" if i == 0 else intent, u.posture, 0, "")
	hud.countdown(1)
	refresh()

func refresh() -> void:
	hud.refresh(beat.units, run.fight, number, log_text, phase == "DecisionWindow")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			restart()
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
	Engine.time_scale = 1
	beat.commit(Beat.MOVES[index] if index >= 0 else "", intent)
	for i in 2:
		var move: String = beat.units[i].move
		if move in Beat.STRIKES:
			var s: Dictionary = Beat.STRIKES[move]
			var length: float = s.reach - .2
			hitboxes[i].position = Vector3(0,1.32 if move == Beat.JAB else .31,-length/2)
			hitboxes[i].get_child(0).shape.size = Vector3(2*(s.width-.2),.28,length)
	hud.countdown(0)
	refresh()

func _physics_process(delta: float) -> void:
	if phase == "DecisionWindow":
		remaining = (deadline_ms - Time.get_ticks_msec()) / 1000.0
		hud.countdown(maxf(0,remaining/WINDOW))
		for i in 2:
			fighters[i].pose("" if i == 0 else intent,beat.units[i].posture,1-remaining/WINDOW,"")
		if remaining <= 0:
			choose(-1)
		return
	if phase != "Execution":
		return
	if hitstop > 0:
		hitstop -= delta
		if hitstop <= 0:
			for fighter in fighters:
				flash(fighter, false)
		return
	beat.advance()
	var hits := []
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].position = Vector3(u.pos.x,0,u.pos.y)
		if beat.active(i) and hitboxes[i].overlaps_area(hurtboxes[1-i]):
			hits.append(i)
	if hits:
		var count: int = beat.contacts.size()
		beat.resolve_tick(hits)
		for hit in beat.contacts.slice(count):
			var target: int = hit.attacker if hit.tier == "Parried Off-Balance" else 1-hit.attacker
			reactions[target] = hit.tier
			flash(fighters[target], true)
		hitstop = .09
	for i in 2:
		var u: Dictionary = beat.units[i]
		fighters[i].pose(u.move,u.posture,beat.elapsed,reactions[i])
	if hits or beat.elapsed == 27:
		describe()
	if beat.elapsed >= 45:
		var result: String = run.outcome()
		if result.is_empty():
			opening()
		else:
			phase = result
			refresh()
			hud.show_result(result)

func flash(fighter: Node, on: bool) -> void:
	for mesh in fighter.find_children("*","MeshInstance3D",true,false):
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
			if a.move in ["Left","Right"] or b.move in ["Left","Right"]:
				reason = "Depth Sidestep"
		lines.append("%s / %s · %s · No contact · No Check" % [a.move,b.move,reason])
	elif beat.contacts.size() == 1:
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
