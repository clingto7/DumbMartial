extends Control
## Procedural speed lines inspired by YOMI Hustle's SpeedLines.gd:
## frame-rate-independent smoothing, hold-time gate, and dual-fighter elliptical fadeout.

const LINE_COUNT := 64

var _intensity := 0.0
var _target := 0.0
var _hold_timer := 0.0
var _scroll := 0.0
var _anchors: Array[Vector2] = [Vector2(480, 360), Vector2(800, 360)]
var _seeds: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280, 720)
	_seeds.resize(LINE_COUNT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for i in LINE_COUNT:
		_seeds[i] = rng.randf()


func set_target(value: float) -> void:
	_target = clampf(value, 0.0, 1.0)


func set_fighter_anchors(p0: Vector2, p1: Vector2) -> void:
	_anchors[0] = p0
	_anchors[1] = p1


func pulse(strength: float = 1.0) -> void:
	_target = maxf(_target, clampf(strength, 0.0, 1.0))
	_hold_timer = 0.08


func step(dt: float) -> void:
	if _hold_timer > 0.0:
		_hold_timer = maxf(0.0, _hold_timer - dt)
		if _hold_timer <= 0.0:
			_target = 0.0
	var smooth := 1.0 - pow(1.0 - 0.18, clampf(dt * 60.0, 0.0, 4.0))
	_intensity = lerpf(_intensity, _target, smooth)
	_scroll += dt * (420.0 + _intensity * 1200.0)
	visible = _intensity > 0.02
	if visible:
		queue_redraw()


func _draw() -> void:
	if _intensity <= 0.02:
		return
	var center := size * 0.5
	var alpha_base := _intensity * _intensity * 0.55
	for i in LINE_COUNT:
		var angle := (TAU * float(i) / float(LINE_COUNT)) + (_seeds[i] - 0.5) * 0.08
		var dir := Vector2(cos(angle), sin(angle))
		var r_offset := fposmod(_scroll * (0.65 + _seeds[i] * 0.7) + _seeds[i] * 700.0, 480.0)
		var start_pt := center + dir * (210.0 + r_offset * 0.65)
		var end_pt := start_pt + dir * (75.0 + 130.0 * _intensity)

		# Elliptical fadeout around both fighters' projected screen positions.
		var mid_pt := (start_pt + end_pt) * 0.5
		var clear := 1.0
		for a_pt in _anchors:
			var dx := (mid_pt.x - a_pt.x) / 260.0
			var dy := (mid_pt.y - a_pt.y) / 200.0
			var d := sqrt(dx * dx + dy * dy)
			clear = minf(clear, clampf((d - 0.45) / 0.75, 0.0, 1.0))
		var a := alpha_base * clear
		if a <= 0.01:
			continue
		var col := Color(0.95, 0.96, 1.0, a)
		draw_line(start_pt, end_pt, col, 1.5 + _intensity * 1.2)
