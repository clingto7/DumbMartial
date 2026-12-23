extends CanvasLayer

signal picked(index: int)
signal upgraded(index: int)
signal deck_toggled()
signal pixel_toggled()
signal mute_toggled()
signal replay_requested()
signal gauntlet_requested()
signal move_hovered(index: int)

const Beat = preload("res://beat.gd")
const Relics = preload("res://relics.gd")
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
	Beat.JAB: "OPPONENT WIND-UP:  STRAIGHT JAB  (FAST · HIGH)",
	Beat.SWEEP: "OPPONENT WIND-UP:  LOW SWEEP  (WIDE · LOW)",
	Beat.GUARD: "OPPONENT WIND-UP:  GUARD  (+3 DEF)",
	Beat.STEP: "OPPONENT WIND-UP:  STEP-IN  (CLOSING IN)",
	"Left": "OPPONENT WIND-UP:  SIDESTEP LEFT  (DEPTH EVADE)",
	"Right": "OPPONENT WIND-UP:  SIDESTEP RIGHT  (DEPTH EVADE)",
	Beat.CROSS: "OPPONENT WIND-UP:  HEAVY CROSS  (+2F · HIGH)",
	Beat.HOOK: "OPPONENT WIND-UP:  WIDE HOOK  (CATCHES SIDESTEP)",
	Beat.RUSH: "OPPONENT WIND-UP:  SHOULDER RUSH  (GAP CLOSER)",
	Beat.SLIDE: "OPPONENT WIND-UP:  LOW SLIDE  (DUCKS HIGH)",
	Beat.ROLL: "OPPONENT WIND-UP:  EVASIVE ROLL  (EVADE + CLEANSE)",
}

var log_label: Label
var _health: Array[Label] = []
var _chips: Array[ColorRect] = []
var _chip_targets: Array[float] = [float(BAR_WIDTH), float(BAR_WIDTH)]
var _bars: Array[ColorRect] = []
var _postures: Array[Label] = []
var _relic_labels: Array[Label] = []
var _enemy_title: Label
var _buttons: Array[Button] = []
var _fight: Label
var _beat: Label
var _phase: Label
var _timer: ColorRect
var _deck_button: Button
var _pixel_button: Button
var _mute_button: Button
var _stage_name := ""

var _telegraph_box: ColorRect
var _telegraph_label: Label
var _hover_box: ColorRect
var _hover_label: Label
var _callout_box: ColorRect
var _callout_title: Label
var _callout_detail: Label

var _dice_box: ColorRect
var _dice_label: Label
var _dice_timer := 0.0
var _dice_base_pos := Vector2.ZERO

var _stage_card_box: ColorRect
var _stage_card_label: Label
var _stage_card_timer := 0.0

var _btn_normal_style: StyleBoxFlat
var _btn_hover_style: StyleBoxFlat
var _btn_pressed_style: StyleBoxFlat
var _btn_disabled_style: StyleBoxFlat
var _btn_empowered_style: StyleBoxFlat

var overlay: Control
var upgrade_label: Label


func _ready() -> void:
	_btn_normal_style = _style(Color("#202d42"))
	_btn_hover_style = _style(Color("#325065"))
	_btn_pressed_style = _style(Color("#236170"))
	_btn_disabled_style = _style(Color("#192235"))
	_btn_empowered_style = _style(Color("#38311f"), true)
	_box(Rect2(0, 0, 1280, 128), INK)
	_box(Rect2(0, 126, 640, 2), CYAN)
	_box(Rect2(640, 126, 640, 2), CORAL)
	_fighter_panel(40, "PLAYER", CYAN, false)
	_enemy_title = _fighter_panel(740, "OPPONENT", CORAL, true)
	_fight = _label(Rect2(544, 8, 192, 20), "", 12, MUTED)
	_beat = _label(Rect2(540, 30, 200, 36), "", 26, TEXT)

	_deck_button = _make_pill(Rect2(545, 70, 190, 24), "[D] DECK: OFF", CYAN, deck_toggled)
	_pixel_button = _make_pill(Rect2(545, 98, 92, 22), "[P] PIXEL", MUTED, pixel_toggled)
	_mute_button = _make_pill(Rect2(643, 98, 92, 22), "[M] SFX", CYAN, mute_toggled)

	_telegraph_box = _box(Rect2(340, 134, 600, 36), Color("#26151ce6"))
	_telegraph_label = _label(Rect2(350, 134, 580, 36), "", 16, CORAL)
	_telegraph_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telegraph_box.visible = false
	_telegraph_label.visible = false

	_hover_box = _box(Rect2(390, 174, 500, 28), Color("#112630e0"))
	_hover_label = _label(Rect2(400, 174, 480, 28), "", 14, CYAN)
	_hover_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_box.visible = false
	_hover_label.visible = false

	_callout_box = _box(Rect2(260, 134, 760, 74), PANEL_BG)
	_callout_title = _label(Rect2(276, 138, 728, 38), "", 28, GOLD)
	_callout_detail = _label(Rect2(276, 176, 728, 26), "", 15, TEXT)
	_callout_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_callout()

	_dice_box = _box(Rect2(480, 240, 320, 44), Color("#0d131ff0"))
	_dice_label = _label(Rect2(486, 242, 308, 40), "", 16, GOLD)
	_dice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_box.visible = false
	_dice_label.visible = false

	_stage_card_box = _box(Rect2(0, 300, 1280, 56), Color("#0d131fc0"))
	_stage_card_label = _label(Rect2(0, 300, 1280, 56), "", 26, GOLD)
	_stage_card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_card_box.visible = false
	_stage_card_label.visible = false

	_box(Rect2(0, 550, 1280, 170), INK)
	_box(Rect2(0, 550, 1280, 2), TRACK)
	log_label = _label(Rect2(40, 556, 1200, 32), "", 18, TEXT)
	_phase = _label(Rect2(40, 594, 210, 24), "", 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_box(Rect2(260, 603, 860, 6), TRACK)
	_timer = _box(Rect2(260, 603, 860, 6), GOLD)
	_label(Rect2(1120, 594, 120, 24), "R   RESTART", 15, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Beat.MOVES.size():
		_move_button(i, Beat.MOVES[i])


func _make_pill(rect: Rect2, text: String, tint: Color, sig: Signal) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", tint)
	btn.add_theme_stylebox_override("normal", _flat_style(Color("#1c293d")))
	btn.add_theme_stylebox_override("hover", _flat_style(Color("#2a4058")))
	btn.pressed.connect(sig.emit)
	_place(btn, rect)
	return btn


func _fighter_panel(x: int, title: String, tint: Color, mirrored: bool) -> Label:
	var outer := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	var inner := HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	var title_lbl := _label(Rect2(x, 12, BAR_WIDTH, 32), title, 21, tint, outer)
	_health.append(_label(Rect2(x, 12, BAR_WIDTH, 32), "", 20, TEXT, inner))
	var track := Rect2(x, 48, BAR_WIDTH, 16)
	_box(track, TRACK)
	_chips.append(_box(track, Color("#ffffffb0")))
	_bars.append(_box(track, tint))
	for mark in range(1, 10):
		_box(Rect2(x + mark * 50 - 1, 48, 2, 16), INK)
	_postures.append(_label(Rect2(x, 70, BAR_WIDTH, 26), "", 15, MUTED, outer))
	_relic_labels.append(_label(Rect2(x, 96, BAR_WIDTH, 22), "", 13, GOLD, outer))
	return title_lbl


func _move_button(index: int, move: String) -> void:
	var button := Button.new()
	button.text = _format_move_label(move)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", _btn_normal_style)
	button.add_theme_stylebox_override("hover", _btn_hover_style)
	button.add_theme_stylebox_override("pressed", _btn_pressed_style)
	button.add_theme_stylebox_override("disabled", _btn_disabled_style)
	button.disabled = true
	button.pressed.connect(picked.emit.bind(index))
	button.mouse_entered.connect(move_hovered.emit.bind(index))
	button.mouse_exited.connect(move_hovered.emit.bind(-1))
	button.focus_entered.connect(move_hovered.emit.bind(index))
	_place(button, Rect2(40 + index * 202, 632, 190, 62))
	_buttons.append(button)
	var key := _label(Rect2(50 + index * 202, 647, 28, 32), str(index + 1), 18, CYAN)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _format_move_label(move: String) -> String:
	var title := "Sidestep " + move if move in ["Left", "Right"] else move
	var tag := str(Beat.MOVE_TAGS.get(move, ""))
	return title if tag.is_empty() else "%s\n%s" % [title, tag]


func _style(fill: Color, empowered: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(5)
	style.content_margin_left = 36
	style.border_width_bottom = 3
	if empowered:
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_color = GOLD
	else:
		style.border_color = fill.darkened(0.4)
	return style


func _flat_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(4)
	style.border_width_bottom = 3
	style.border_color = fill.darkened(0.4)
	return style


func set_moves(hand: Array, deck_mode: bool, draw_count: int, discard_count: int, enemy_title: String, units: Array = []) -> void:
	for i in mini(_buttons.size(), hand.size()):
		var m := str(hand[i])
		_buttons[i].text = _format_move_label(m)
		var empowered := false
		if units.size() == 2:
			empowered = Relics.is_empowered(units[0], units[1], m, Beat.STRIKES)
		_buttons[i].add_theme_color_override("font_color", GOLD if empowered else TEXT)
		_buttons[i].add_theme_stylebox_override("normal", _btn_empowered_style if empowered else _btn_normal_style)
	_deck_button.text = "[D] DECK: ON (%d/%d)" % [draw_count, discard_count] if deck_mode else "[D] DECK: OFF (FIXED)"
	_deck_button.add_theme_color_override("font_color", GOLD if deck_mode else CYAN)
	_enemy_title.text = enemy_title


func set_stage_toggles(pixel_on: bool, muted: bool) -> void:
	_pixel_button.text = "[P] PIXEL: ON" if pixel_on else "[P] PIXEL: OFF"
	_pixel_button.add_theme_color_override("font_color", GOLD if pixel_on else MUTED)
	_mute_button.text = "[M] MUTE" if muted else "[M] SFX: ON"
	_mute_button.add_theme_color_override("font_color", CORAL if muted else CYAN)


func set_telegraph(intent: String) -> void:
	var show := not intent.is_empty()
	_telegraph_box.visible = show
	_telegraph_label.visible = show
	if show:
		_telegraph_label.text = TELEGRAPH_HINTS.get(intent, "OPPONENT WIND-UP: " + intent.to_upper())
	else:
		set_hover_preview("", CYAN)


func set_hover_preview(verdict: String, accent: Color) -> void:
	var show := not verdict.is_empty()
	_hover_box.visible = show
	_hover_label.visible = show
	if show:
		_hover_label.text = verdict
		_hover_label.add_theme_color_override("font_color", accent)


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


func show_dice_burst(screen_pos: Vector2, text: String, accent: Color) -> void:
	var x := clampf(screen_pos.x - 160.0, 40.0, 920.0)
	var y := clampf(screen_pos.y - 72.0, 212.0, 470.0)
	_dice_base_pos = Vector2(x, y)
	_dice_box.position = _dice_base_pos
	_dice_label.position = _dice_base_pos + Vector2(6.0, 2.0)
	_dice_label.text = text
	_dice_label.add_theme_color_override("font_color", accent)
	_dice_box.visible = true
	_dice_label.visible = true
	_dice_timer = 0.85


func clear_dice_burst() -> void:
	_dice_timer = 0.0
	_dice_box.visible = false
	_dice_label.visible = false


func set_stage_name(stage_name: String) -> void:
	_stage_name = stage_name


func show_stage_card(fight_no: int, enemy: String, stage_name: String, accent: Color) -> void:
	_stage_card_label.text = "FIGHT %02d  —  %s  ·  %s" % [fight_no, enemy, stage_name]
	_stage_card_label.add_theme_color_override("font_color", accent.lightened(0.28))
	_stage_card_box.modulate.a = 1.0
	_stage_card_label.modulate.a = 1.0
	_stage_card_box.visible = true
	_stage_card_label.visible = true
	_stage_card_timer = 1.2


func _hide_stage_card() -> void:
	_stage_card_timer = 0.0
	if _stage_card_box:
		_stage_card_box.visible = false
	if _stage_card_label:
		_stage_card_label.visible = false


func step_fx(delta: float) -> void:
	for i in mini(2, _chips.size()):
		var target_w: float = _chip_targets[i]
		if _chips[i].size.x > target_w:
			_chips[i].size.x = lerpf(_chips[i].size.x, target_w, clampf(delta * 3.0, 0.0, 1.0))
			if absf(_chips[i].size.x - target_w) < 0.5:
				_chips[i].size.x = target_w
		else:
			_chips[i].size.x = target_w
		if i == 1:
			_chips[1].position.x = 1240.0 - _chips[1].size.x

	if _stage_card_timer > 0.0:
		_stage_card_timer = maxf(0.0, _stage_card_timer - delta)
		var alpha := clampf(_stage_card_timer / 0.45, 0.0, 1.0)
		_stage_card_box.modulate.a = alpha
		_stage_card_label.modulate.a = alpha
		if _stage_card_timer <= 0.0:
			_hide_stage_card()

	if _dice_timer <= 0.0:
		return
	_dice_timer = maxf(0.0, _dice_timer - delta)
	var elapsed := 0.85 - _dice_timer
	var lift := minf(elapsed * 28.0, 26.0)
	var pos := _dice_base_pos - Vector2(0.0, lift)
	_dice_box.position = pos
	_dice_label.position = pos + Vector2(6.0, 2.0)
	if _dice_timer <= 0.0:
		clear_dice_burst()


func _format_relic_line(relic_ids: Array, is_player: bool) -> String:
	if relic_ids.is_empty():
		return ""
	var names := PackedStringArray()
	for rid in relic_ids:
		var info: Dictionary = Relics.CATALOG.get(str(rid), {})
		names.append(str(info.get("name", rid)))
	return ("RELICS: " if is_player else "FOE RELIC: ") + " · ".join(names)


func refresh(units: Array, fight_number: int, beat_number: int, log_text: String, deciding: bool, replay_mode: bool = false) -> void:
	for i in 2:
		var hp: int = units[i].hp
		var p_name: String = units[i].posture
		var p_mod: int = Beat.DEFENSE.get(p_name, 0)
		var mod_str := "(0)" if p_mod == 0 else "(%d)" % p_mod
		_health[i].text = "%d HP" % hp
		var bar_w: float = BAR_WIDTH * hp / 100.0
		_bars[i].size.x = bar_w
		_chip_targets[i] = bar_w
		if _chips[i].size.x < bar_w:
			_chips[i].size.x = bar_w
		if i == 1:
			_bars[i].position.x = 1240 - _bars[i].size.x
			_chips[1].position.x = 1240 - _chips[1].size.x
		_postures[i].text = "POSTURE  %s %s    F %d   A %d" % [
			p_name.to_upper(), mod_str, units[i].force, units[i].agility]
		var p_color := MUTED
		if p_name == "Off-Balance":
			p_color = CORAL
		elif p_name == "Forward":
			p_color = AMBER
		_postures[i].add_theme_color_override("font_color", p_color)
		_relic_labels[i].text = _format_relic_line(units[i].get("relics", []), i == 0)
	var fight_txt := "REPLAY" if replay_mode else ("FIGHT %02d · %s" % [fight_number, _stage_name] if not _stage_name.is_empty() else "FIGHT  %02d" % fight_number)
	_fight.text = fight_txt
	var fight_font := _fight.get_theme_font("font")
	var fpx := 12
	while fpx > 8 and fight_font.get_string_size(fight_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fpx).x > 188:
		fpx -= 1
	_fight.add_theme_font_size_override("font_size", fpx)
	_beat.text = "BEAT %02d" % beat_number
	log_label.text = log_text
	var font := log_label.get_theme_font("font")
	var pixels := 18
	while pixels > 9 and font.get_string_size(log_text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > 1200:
		pixels -= 1
	log_label.add_theme_font_size_override("font_size", pixels)
	_phase.text = "FULL-SPEED REPLAY [SPACE]" if replay_mode else ("DECISION WINDOW" if deciding else "RESOLVING")
	if not replay_mode and (units[0].hp <= 0 or units[1].hp <= 0):
		_phase.text = "FIGHT OVER"
	_timer.visible = deciding
	for button in _buttons:
		button.disabled = not deciding


func countdown(fraction: float) -> void:
	_timer.size.x = roundf(860 * clampf(fraction, 0, 1))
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
		upgrade_label = _label(Rect2(40, 114, 440, 18), "", 12, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	upgrade_label.text = text


func clear_result() -> void:
	_hide_stage_card()
	if overlay:
		overlay.hide()
		overlay.queue_free()
		overlay = null


func show_result(result: String, offers: Array = [], fight_number: int = 1,
		relic_offers: Array = [], special_label: String = "Meditate (+1 Force · +1 Agility)",
		can_replay: bool = false, can_gauntlet: bool = false) -> void:
	clear_result()
	clear_callout()
	set_telegraph("")
	overlay = Control.new()
	add_child(overlay)
	overlay.size = Vector2(1280, 720)
	var panel := _box(Rect2(0, 130, 1280, 412), Color("101624f5"))
	panel.reparent(overlay)
	var picking := result == "Upgrade"
	var title := "VICTORY    /    FIGHT %02d" % fight_number if picking else result.to_upper()
	var heading := _label(Rect2(0, 144, 1280, 50), title, 38, CYAN if picking or result == "Victory" else CORAL)
	heading.reparent(overlay)
	var detail := "1-3 Stats   |   4-6 Techniques   |   7-8 Relics   |   9 Special" if picking else (
		"Select an action below or press [R] Restart"
	)
	var hint := _label(Rect2(0, 198, 1280, 28), detail, 18, TEXT)
	hint.reparent(overlay)
	if picking:
		var upgrades: Array = preload("res://run.gd").UPGRADES
		for i in 3:
			var button := Button.new()
			button.text = "%d   %s" % [i + 1, upgrades[i]]
			button.add_theme_font_size_override("font_size", 18)
			button.add_theme_stylebox_override("normal", _flat_style(TRACK))
			button.add_theme_stylebox_override("hover", _flat_style(Color("325065")))
			button.pressed.connect(upgraded.emit.bind(i))
			overlay.add_child(button)
			button.position = Vector2(130 + i * 345, 240)
			button.size = Vector2(320, 58)
		for i in mini(3, offers.size()):
			var offer: Dictionary = offers[i]
			var button := Button.new()
			button.text = "%d   %s" % [i + 4, offer.label]
			button.add_theme_font_size_override("font_size", 16)
			button.add_theme_color_override("font_color", GOLD)
			button.add_theme_stylebox_override("normal", _flat_style(Color("#25364a")))
			button.add_theme_stylebox_override("hover", _flat_style(Color("#35506d")))
			button.pressed.connect(upgraded.emit.bind(i + 3))
			overlay.add_child(button)
			button.position = Vector2(130 + i * 345, 312)
			button.size = Vector2(320, 62)
		for i in mini(2, relic_offers.size()):
			var r: Dictionary = relic_offers[i]
			var button := Button.new()
			button.text = "%d   Relic: %s (%s)" % [i + 7, r.name, r.tag]
			button.add_theme_font_size_override("font_size", 14)
			button.add_theme_color_override("font_color", CYAN)
			button.add_theme_stylebox_override("normal", _flat_style(Color("#1d323a")))
			button.add_theme_stylebox_override("hover", _flat_style(Color("#294a55")))
			button.pressed.connect(upgraded.emit.bind(i + 6))
			overlay.add_child(button)
			button.position = Vector2(130 + i * 345, 390)
			button.size = Vector2(320, 62)
		var sp := Button.new()
		sp.text = "9   %s" % special_label
		sp.add_theme_font_size_override("font_size", 14)
		sp.add_theme_color_override("font_color", AMBER)
		sp.add_theme_stylebox_override("normal", _flat_style(Color("#332920")))
		sp.add_theme_stylebox_override("hover", _flat_style(Color("#4c3c2c")))
		sp.pressed.connect(upgraded.emit.bind(8))
		overlay.add_child(sp)
		sp.position = Vector2(820, 390)
		sp.size = Vector2(320, 62)
		if can_replay:
			var rep := Button.new()
			rep.text = "[SPACE] WATCH FULL-SPEED REPLAY"
			rep.add_theme_font_size_override("font_size", 15)
			rep.add_theme_color_override("font_color", TEXT)
			rep.add_theme_stylebox_override("normal", _flat_style(Color("#1d2638")))
			rep.add_theme_stylebox_override("hover", _flat_style(Color("#2c3c56")))
			rep.pressed.connect(replay_requested.emit)
			overlay.add_child(rep)
			rep.position = Vector2(440, 470)
			rep.size = Vector2(400, 46)
	else:
		var y_btn := 264
		if can_gauntlet:
			var cont := Button.new()
			cont.text = "[N] NEXT DOJO CHALLENGER (FIGHT %02d)" % (fight_number + 1)
			cont.add_theme_font_size_override("font_size", 20)
			cont.add_theme_color_override("font_color", GOLD)
			cont.add_theme_stylebox_override("normal", _flat_style(Color("#263b4f")))
			cont.add_theme_stylebox_override("hover", _flat_style(Color("#345572")))
			cont.pressed.connect(gauntlet_requested.emit)
			overlay.add_child(cont)
			cont.position = Vector2(400, y_btn)
			cont.size = Vector2(480, 64)
			y_btn += 82
		if can_replay:
			var rep := Button.new()
			rep.text = "[SPACE] WATCH FULL-SPEED REPLAY"
			rep.add_theme_font_size_override("font_size", 18)
			rep.add_theme_color_override("font_color", CYAN)
			rep.add_theme_stylebox_override("normal", _flat_style(Color("#1d2b3b")))
			rep.add_theme_stylebox_override("hover", _flat_style(Color("#2c415a")))
			rep.pressed.connect(replay_requested.emit)
			overlay.add_child(rep)
			rep.position = Vector2(430, y_btn)
			rep.size = Vector2(420, 56)
