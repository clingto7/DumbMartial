extends CanvasLayer

signal picked(index: int)
signal upgraded(index: int)

const Beat = preload("res://beat.gd")
const INK := Color("#101624")
const PANEL_BG := Color("#101624e8")
const TRACK := Color("#2c394f")
const TEXT := Color("#f2f6ff")
const MUTED := Color("#abbad2")
const CYAN := Color("#59e6e5")
const CORAL := Color("#ff8077")
const GOLD := Color("#ffce78")
const AMBER := Color("#ffae57")
const BAR_WIDTH := 500

const TELEGRAPH_HINTS := {
	Beat.JAB: "OPPONENT WIND-UP:  STRAIGHT JAB  (FAST · LINEAR)",
	Beat.SWEEP: "OPPONENT WIND-UP:  LOW SWEEP  (WIDE · LOW)",
	Beat.GUARD: "OPPONENT WIND-UP:  GUARD  (+3 DEF)",
	Beat.STEP: "OPPONENT WIND-UP:  STEP-IN  (CLOSING IN)",
	"Left": "OPPONENT WIND-UP:  SIDESTEP LEFT  (DEPTH EVADE)",
	"Right": "OPPONENT WIND-UP:  SIDESTEP RIGHT  (DEPTH EVADE)",
}

var log_label: Label
var _health: Array[Label] = []
var _bars: Array[ColorRect] = []
var _postures: Array[Label] = []
var _buttons: Array[Button] = []
var _fight: Label
var _beat: Label
var _phase: Label
var _timer: ColorRect

var _telegraph_box: ColorRect
var _telegraph_label: Label
var _callout_box: ColorRect
var _callout_title: Label
var _callout_detail: Label

var overlay: Control
var upgrade_label: Label


func _ready() -> void:
	_box(Rect2(0, 0, 1280, 125), INK)
	_fighter_panel(40, "PLAYER", CYAN, false)
	_fighter_panel(740, "OPPONENT", CORAL, true)
	_fight = _label(Rect2(540, 20, 200, 24), "", 15, MUTED)
	_beat = _label(Rect2(540, 42, 200, 44), "", 30, TEXT)

	_telegraph_box = _box(Rect2(340, 134, 600, 38), Color("#26151ce6"))
	_telegraph_label = _label(Rect2(350, 134, 580, 38), "", 17, CORAL)
	_telegraph_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telegraph_box.visible = false
	_telegraph_label.visible = false

	_callout_box = _box(Rect2(260, 134, 760, 74), PANEL_BG)
	_callout_title = _label(Rect2(276, 138, 728, 38), "", 28, GOLD)
	_callout_detail = _label(Rect2(276, 176, 728, 26), "", 15, TEXT)
	_callout_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_callout()

	_box(Rect2(0, 550, 1280, 170), INK)
	log_label = _label(Rect2(40, 556, 1200, 32), "", 18, TEXT)
	_phase = _label(Rect2(40, 594, 180, 24), "", 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_box(Rect2(220, 603, 900, 6), TRACK)
	_timer = _box(Rect2(220, 603, 900, 6), GOLD)
	_label(Rect2(1120, 594, 120, 24), "R   RESTART", 15, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Beat.MOVES.size():
		_move_button(i, Beat.MOVES[i])


func _fighter_panel(x: int, title: String, tint: Color, mirrored: bool) -> void:
	var outer := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	var inner := HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	_label(Rect2(x, 14, BAR_WIDTH, 34), title, 22, tint, outer)
	_health.append(_label(Rect2(x, 14, BAR_WIDTH, 34), "", 20, TEXT, inner))
	var track := Rect2(x, 54, BAR_WIDTH, 16)
	_box(track, TRACK)
	_bars.append(_box(track, tint))
	for mark in range(1, 10):
		_box(Rect2(x + mark * 50 - 1, 54, 2, 16), INK)
	_postures.append(_label(Rect2(x, 77, BAR_WIDTH, 30), "", 16, MUTED, outer))


func _move_button(index: int, move: String) -> void:
	var button := Button.new()
	button.text = "Sidestep " + move if move in ["Left", "Right"] else move
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", _style(Color("#202d42")))
	button.add_theme_stylebox_override("hover", _style(Color("#325065")))
	button.add_theme_stylebox_override("pressed", _style(Color("#236170")))
	button.add_theme_stylebox_override("disabled", _style(Color("#192235")))
	button.disabled = true
	button.pressed.connect(picked.emit.bind(index))
	_place(button, Rect2(40 + index * 202, 632, 190, 62))
	_buttons.append(button)
	var key := _label(Rect2(50 + index * 202, 647, 28, 32), str(index + 1), 18, CYAN)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(5)
	style.content_margin_left = 38
	return style


func set_telegraph(intent: String) -> void:
	var show := not intent.is_empty()
	_telegraph_box.visible = show
	_telegraph_label.visible = show
	if show:
		_telegraph_label.text = TELEGRAPH_HINTS.get(intent, "OPPONENT WIND-UP: " + intent.to_upper())


func show_callout(headline: String, detail: String, accent: Color) -> void:
	_callout_box.visible = true
	_callout_title.visible = true
	_callout_detail.visible = true
	_callout_title.text = headline
	_callout_title.add_theme_color_override("font_color", accent)
	_callout_detail.text = detail


func clear_callout() -> void:
	_callout_box.visible = false
	_callout_title.visible = false
	_callout_detail.visible = false


func refresh(units: Array, fight_number: int, beat_number: int, log_text: String, deciding: bool) -> void:
	for i in 2:
		var hp: int = units[i].hp
		var p_name: String = units[i].posture
		var p_mod: int = Beat.DEFENSE.get(p_name, 0)
		var mod_str := "(0)" if p_mod == 0 else "(%d)" % p_mod
		_health[i].text = "%d HP" % hp
		_bars[i].size.x = BAR_WIDTH * hp / 100.0
		if i == 1:
			_bars[i].position.x = 1240 - _bars[i].size.x
		_postures[i].text = "POSTURE  %s %s    F %d   A %d" % [
			p_name.to_upper(), mod_str, units[i].force, units[i].agility]
		var p_color := MUTED
		if p_name == "Off-Balance":
			p_color = CORAL
		elif p_name == "Forward":
			p_color = AMBER
		_postures[i].add_theme_color_override("font_color", p_color)
	_fight.text = "FIGHT  %02d" % fight_number
	_beat.text = "BEAT %02d" % beat_number
	log_label.text = log_text
	var font := log_label.get_theme_font("font")
	var pixels := 18
	while pixels > 9 and font.get_string_size(log_text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > 1200:
		pixels -= 1
	log_label.add_theme_font_size_override("font_size", pixels)
	_phase.text = "DECISION WINDOW" if deciding else "RESOLVING"
	if units[0].hp <= 0 or units[1].hp <= 0:
		_phase.text = "FIGHT OVER"
	_timer.visible = deciding
	for button in _buttons:
		button.disabled = not deciding


func countdown(fraction: float) -> void:
	_timer.size.x = roundf(900 * clampf(fraction, 0, 1))
	_timer.color = CORAL if fraction < 0.25 else GOLD


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	add_child(control)


func _box(rect: Rect2, tint: Color) -> ColorRect:
	var box := ColorRect.new()
	box.color = tint
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(box, rect)
	return box


func _label(rect: Rect2, value: String, pixels: int, tint: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = value
	label.clip_text = true
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	_place(label, rect)
	return label


func set_upgrade(text: String) -> void:
	if not upgrade_label:
		upgrade_label = _label(Rect2(40, 104, 440, 22), "", 15, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	upgrade_label.text = text


func clear_result() -> void:
	if overlay:
		overlay.hide()
		overlay.queue_free()
		overlay = null


func show_result(result: String) -> void:
	clear_result()
	clear_callout()
	set_telegraph("")
	overlay = Control.new()
	add_child(overlay)
	overlay.size = Vector2(1280, 720)
	var panel := _box(Rect2(0, 156, 1280, 350), Color("101624f5"))
	panel.reparent(overlay)
	var picking := result == "Upgrade"
	var title := "VICTORY    /    FIGHT 01" if picking else result.to_upper()
	var heading := _label(Rect2(0, 205, 1280, 65), title, 44, CYAN if picking or result == "Victory" else CORAL)
	heading.reparent(overlay)
	var detail := "Choose one upgrade for Fight 02" if picking else "Run complete     /     R to restart"
	var hint := _label(Rect2(0, 280, 1280, 38), detail, 22, TEXT)
	hint.reparent(overlay)
	if picking:
		for i in 3:
			var button := Button.new()
			button.text = "%d     %s" % [i + 1, preload("res://run.gd").UPGRADES[i]]
			button.add_theme_font_size_override("font_size", 22)
			button.add_theme_stylebox_override("normal", _style(TRACK))
			button.add_theme_stylebox_override("hover", _style(Color("325065")))
			button.pressed.connect(upgraded.emit.bind(i))
			overlay.add_child(button)
			button.position = Vector2(196 + i * 300, 360)
			button.size = Vector2(284, 72)
