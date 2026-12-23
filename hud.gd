extends CanvasLayer
## Minimal stylized keyboard-only HUD, Title Screen, Pause Menu, and Post-Fight Overlays.

const Beat = preload("res://beat.gd")
const Relics = preload("res://relics.gd")

const INK := Color("#0d121d")
const PANEL_BG := Color("#0d121dd8")
const SCRIM := Color("#0b0f18b8")
const TRACK := Color("#232e42")
const TEXT := Color("#f2f4fa")
const MUTED := Color("#9fb0c8")
const CYAN := Color("#53e2dc")
const CORAL := Color("#f27266")
const GOLD := Color("#f5c66c")
const AMBER := Color("#f5a653")
const BAR_WIDTH := 420

const SHORT_MOVE_NAMES := {
	Beat.JAB: "JAB",
	Beat.SWEEP: "SWEEP",
	Beat.GUARD: "GUARD",
	Beat.STEP: "STEP",
	"Left": "LEFT",
	"Right": "RIGHT",
	Beat.CROSS: "CROSS",
	Beat.HOOK: "HOOK",
	Beat.RUSH: "RUSH",
	Beat.SLIDE: "SLIDE",
	Beat.ROLL: "ROLL",
}

const TELEGRAPH_LABELS := {
	Beat.JAB: "JAB  ·  HIGH",
	Beat.SWEEP: "SWEEP  ·  LOW",
	Beat.GUARD: "GUARD",
	Beat.STEP: "STEP-IN",
	"Left": "SIDESTEP L",
	"Right": "SIDESTEP R",
	Beat.CROSS: "CROSS  ·  HIGH",
	Beat.HOOK: "HOOK  ·  WIDE",
	Beat.RUSH: "RUSH",
	Beat.SLIDE: "SLIDE  ·  LOW",
	Beat.ROLL: "ROLL",
}

var log_label: Label
var _combat_root: Control
var _health: Array[Label] = []
var _chips: Array[ColorRect] = []
var _chip_targets: Array[float] = [float(BAR_WIDTH), float(BAR_WIDTH)]
var _bars: Array[ColorRect] = []
var _postures: Array[Label] = []
var _relic_labels: Array[Label] = []
var _enemy_title: Label
var _fight: Label
var _beat: Label
var _stage_name := ""
var _timer_track: ColorRect
var _timer: ColorRect
var _phase_dot: ColorRect

var _move_bgs: Array[Panel] = []
var _move_nums: Array[Label] = []
var _move_names: Array[Label] = []
var _move_style_normal: StyleBoxFlat
var _move_style_empowered: StyleBoxFlat
var _move_style_dim: StyleBoxFlat

var _telegraph_box: Panel
var _telegraph_label: Label
var _callout_box: Panel
var _callout_title: Label
var _callout_detail: Label

var _dice_box: ColorRect
var _dice_label: Label
var _dice_timer := 0.0
var _dice_base_pos := Vector2.ZERO

var _stage_card_box: ColorRect
var _stage_card_label: Label
var _stage_card_timer := 0.0

var _title_root: Control
var _title_items: Array[Label] = []
var _title_cursors: Array[ColorRect] = []

var _pause_root: Control
var _pause_items: Array[Label] = []
var _pause_cursors: Array[ColorRect] = []

var overlay: Control
var upgrade_label: Label


func _ready() -> void:
	_move_style_normal = _panel_style(Color("#121a28c8"), Color("#2c3c56a8"), 1, 2)
	_move_style_empowered = _panel_style(Color("#2a2415d8"), GOLD, 1, 3)
	_move_style_dim = _panel_style(Color("#10162288"), Color("#1e293b88"), 1, 1)

	_build_combat_hud()
	_build_title_screen()
	_build_pause_screen()
	_combat_root.visible = false
	_title_root.visible = false
	_pause_root.visible = false


func _build_combat_hud() -> void:
	_combat_root = Control.new()
	_combat_root.size = Vector2(1280, 720)
	_combat_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_combat_root)

	# Subtle top floating bar (no opaque black wall blocking dojo)
	_fighter_panel(36, "PLAYER", CYAN, false)
	_enemy_title = _fighter_panel(824, "OPPONENT", CORAL, true)

	_fight = _label_in(_combat_root, Rect2(476, 14, 328, 18), "", 11, MUTED)
	_beat = _label_in(_combat_root, Rect2(540, 28, 200, 34), "", 26, TEXT)
	_timer_track = _box_in(_combat_root, Rect2(500, 66, 280, 4), Color("#101624c8"))
	_timer = _box_in(_combat_root, Rect2(500, 66, 280, 4), GOLD)
	_phase_dot = _box_in(_combat_root, Rect2(636, 74, 8, 2), GOLD)

	# Compact enemy wind-up pill under center timer
	_telegraph_box = _styled_panel(_combat_root, Rect2(500, 82, 280, 28), _panel_style(Color("#241219d8"), CORAL, 1, 2))
	_telegraph_label = _label_in(_combat_root, Rect2(506, 82, 268, 28), "", 13, CORAL)
	_telegraph_box.visible = false
	_telegraph_label.visible = false

	# Compact clash callout banner
	_callout_box = _styled_panel(_combat_root, Rect2(270, 86, 740, 56), _panel_style(Color("#0d121de0"), GOLD, 1, 2))
	_callout_title = _label_in(_combat_root, Rect2(284, 90, 712, 28), "", 22, GOLD)
	_callout_detail = _label_in(_combat_root, Rect2(284, 118, 712, 20), "", 12, MUTED)
	clear_callout()

	# Floating world-projected dice check burst
	_dice_box = _box_in(_combat_root, Rect2(480, 240, 300, 34), Color("#0d121de8"))
	_dice_label = _label_in(_combat_root, Rect2(486, 242, 288, 30), "", 14, GOLD)
	_dice_box.visible = false
	_dice_label.visible = false

	# Brief stage entry banner
	_stage_card_box = _box_in(_combat_root, Rect2(0, 296, 1280, 56), Color("#0b0f18c8"))
	_stage_card_label = _label_in(_combat_root, Rect2(0, 296, 1280, 56), "", 26, GOLD)
	_stage_card_box.visible = false
	_stage_card_label.visible = false

	# Minimal bottom floating move strip (display only — keyboard controlled)
	var strip_w := 134.0
	var gap := 10.0
	var total_w := strip_w * 6.0 + gap * 5.0
	var start_x := (1280.0 - total_w) * 0.5
	for i in 6:
		var rx := start_x + i * (strip_w + gap)
		var bg := _styled_panel(_combat_root, Rect2(rx, 650, strip_w, 36), _move_style_normal)
		_move_bgs.append(bg)
		var num := _label_in(_combat_root, Rect2(rx + 8, 650, 22, 36), str(i + 1), 15, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		_move_nums.append(num)
		var nm := _label_in(_combat_root, Rect2(rx + 28, 650, strip_w - 34, 36), "", 13, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_move_names.append(nm)

	# Quiet bottom ticker line (preserves combat log text & test assertions)
	log_label = _label_in(_combat_root, Rect2(40, 692, 1200, 20), "", 12, Color("#abbad2c8"))


func _build_title_screen() -> void:
	_title_root = Control.new()
	_title_root.size = Vector2(1280, 720)
	_title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_root)

	# Atmospheric left-side dark ink backdrop so the live 3D dojo shines on the right
	_box_in(_title_root, Rect2(0, 0, 440, 720), Color("#0b0f18b8"))
	_box_in(_title_root, Rect2(440, 0, 2, 720), Color("#f5c66c44"))
	_box_in(_title_root, Rect2(64, 156, 320, 3), GOLD)

	_label_in(_title_root, Rect2(64, 108, 360, 44), "DUMBMARTIAL", 42, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_label_in(_title_root, Rect2(66, 168, 320, 28), "墨灯道场", 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT)

	_title_items.clear()
	_title_cursors.clear()
	for i in 5:
		var yy := 284 + i * 56
		var cursor := _box_in(_title_root, Rect2(64, yy + 10, 4, 24), GOLD)
		_title_cursors.append(cursor)
		var item := _label_in(_title_root, Rect2(82, yy, 320, 44), "", 21, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		_title_items.append(item)


func _build_pause_screen() -> void:
	_pause_root = Control.new()
	_pause_root.size = Vector2(1280, 720)
	_pause_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pause_root)

	_box_in(_pause_root, Rect2(0, 0, 1280, 720), Color("#070a10b8"))
	_styled_panel(_pause_root, Rect2(440, 138, 400, 444), _panel_style(Color("#0d131fe8"), Color("#f5c66c88"), 1, 3))
	_label_in(_pause_root, Rect2(440, 164, 400, 44), "PAUSED", 30, GOLD)
	_box_in(_pause_root, Rect2(500, 214, 280, 2), Color("#f5c66c44"))

	_pause_items.clear()
	_pause_cursors.clear()
	for i in 6:
		var yy := 240 + i * 50
		var cursor := _box_in(_pause_root, Rect2(490, yy + 10, 4, 22), CYAN)
		_pause_cursors.append(cursor)
		var item := _label_in(_pause_root, Rect2(508, yy, 290, 42), "", 18, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		_pause_items.append(item)


func _fighter_panel(x: int, title: String, tint: Color, mirrored: bool) -> Label:
	var outer := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	var inner := HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	var title_lbl := _label_in(_combat_root, Rect2(x, 12, BAR_WIDTH, 26), title, 18, tint, outer)
	_health.append(_label_in(_combat_root, Rect2(x, 12, BAR_WIDTH, 26), "", 18, TEXT, inner))

	# Bar track with dark frame
	_box_in(_combat_root, Rect2(x - 2, 40, BAR_WIDTH + 4, 18), Color("#0a0e16d8"))
	var track := Rect2(x, 42, BAR_WIDTH, 14)
	_box_in(_combat_root, track, TRACK)
	_chips.append(_box_in(_combat_root, track, Color("#ffffffb8")))
	_bars.append(_box_in(_combat_root, track, tint))
	for mark in range(1, 5):
		_box_in(_combat_root, Rect2(x + mark * (BAR_WIDTH / 5) - 1, 42, 2, 14), INK)

	_postures.append(_label_in(_combat_root, Rect2(x, 62, BAR_WIDTH, 20), "", 12, MUTED, outer))
	_relic_labels.append(_label_in(_combat_root, Rect2(x, 82, BAR_WIDTH, 18), "", 11, GOLD, outer))
	return title_lbl


func _panel_style(fill: Color, border: Color, bw: int = 1, bottom_bw: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.border_width_left = bw
	s.border_width_right = bw
	s.border_width_top = bw
	s.border_width_bottom = bottom_bw
	s.set_corner_radius_all(3)
	return s


func _styled_panel(parent: Node, rect: Rect2, style: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	return p


func _box_in(parent: Node, rect: Rect2, tint: Color) -> ColorRect:
	var box := ColorRect.new()
	box.position = rect.position
	box.size = rect.size
	box.color = tint
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _label_in(parent: Node, rect: Rect2, value: String, pixels: int, tint: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var lbl := Label.new()
	lbl.position = rect.position
	lbl.size = rect.size
	lbl.text = value
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", pixels)
	lbl.add_theme_color_override("font_color", tint)
	lbl.add_theme_color_override("font_shadow_color", Color("#000000b0"))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(lbl)
	return lbl


# --- Screen Visibility ---

func show_title(items: Array[String], selected: int) -> void:
	_combat_root.visible = false
	_pause_root.visible = false
	clear_result()
	_title_root.visible = true
	update_title_menu(items, selected)


func update_title_menu(items: Array[String], selected: int) -> void:
	for i in mini(_title_items.size(), items.size()):
		var active := i == selected
		_title_items[i].text = items[i]
		_title_items[i].add_theme_color_override("font_color", GOLD if active else TEXT)
		_title_cursors[i].visible = active


func hide_title() -> void:
	_title_root.visible = false
	_combat_root.visible = true


func show_pause(items: Array[String], selected: int) -> void:
	_pause_root.visible = true
	update_pause_menu(items, selected)


func update_pause_menu(items: Array[String], selected: int) -> void:
	for i in mini(_pause_items.size(), items.size()):
		var active := i == selected
		_pause_items[i].text = items[i]
		_pause_items[i].add_theme_color_override("font_color", CYAN if active else TEXT)
		_pause_cursors[i].visible = active


func hide_pause() -> void:
	_pause_root.visible = false


# --- Combat HUD Updates ---

func set_stage_name(stage_name: String) -> void:
	_stage_name = stage_name


func set_moves(hand: Array, _deck_mode: bool, _draw_count: int, _discard_count: int,
		enemy_title: String, units: Array = []) -> void:
	for i in mini(_move_names.size(), hand.size()):
		var m := str(hand[i])
		_move_names[i].text = SHORT_MOVE_NAMES.get(m, m.to_upper())
		var empowered := false
		if units.size() == 2:
			empowered = Relics.is_empowered(units[0], units[1], m, Beat.STRIKES)
		_move_names[i].add_theme_color_override("font_color", GOLD if empowered else TEXT)
		_move_nums[i].add_theme_color_override("font_color", GOLD if empowered else CYAN)
		_move_bgs[i].add_theme_stylebox_override("panel", _move_style_empowered if empowered else _move_style_normal)
	_enemy_title.text = enemy_title


func set_stage_toggles(_pixel_on: bool, _muted: bool) -> void:
	# Toggles now live cleanly in Title / Pause menus rather than cluttering the combat HUD.
	pass


func set_telegraph(intent: String) -> void:
	var show := not intent.is_empty()
	_telegraph_box.visible = show
	_telegraph_label.visible = show
	if show:
		_telegraph_label.text = TELEGRAPH_LABELS.get(intent, intent.to_upper())


func clear_stage_card() -> void:
	_hide_stage_card()


func show_callout(headline: String, detail: String, accent: Color) -> void:
	_hide_stage_card()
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
	var x := clampf(screen_pos.x - 150.0, 40.0, 940.0)
	var y := clampf(screen_pos.y - 68.0, 152.0, 560.0)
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


func show_stage_card(fight_no: int, enemy: String, stage_name: String, accent: Color) -> void:
	_stage_card_label.text = "FIGHT %02d  —  %s  ·  %s" % [fight_no, enemy, stage_name]
	_stage_card_label.add_theme_color_override("font_color", accent.lightened(0.28))
	_stage_card_box.modulate.a = 1.0
	_stage_card_label.modulate.a = 1.0
	_stage_card_box.visible = true
	_stage_card_label.visible = true
	_stage_card_timer = 1.15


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
			_chips[1].position.x = 1244.0 - _chips[1].size.x

	if _stage_card_timer > 0.0:
		_stage_card_timer = maxf(0.0, _stage_card_timer - delta)
		var alpha := clampf(_stage_card_timer / 0.42, 0.0, 1.0)
		_stage_card_box.modulate.a = alpha
		_stage_card_label.modulate.a = alpha
		if _stage_card_timer <= 0.0:
			_hide_stage_card()

	if _dice_timer <= 0.0:
		return
	_dice_timer = maxf(0.0, _dice_timer - delta)
	var elapsed := 0.85 - _dice_timer
	var lift := minf(elapsed * 26.0, 24.0)
	var pos := _dice_base_pos - Vector2(0.0, lift)
	_dice_box.position = pos
	_dice_label.position = pos + Vector2(6.0, 2.0)
	if _dice_timer <= 0.0:
		clear_dice_burst()


func _format_relic_line(relic_ids: Array) -> String:
	if relic_ids.is_empty():
		return ""
	var names := PackedStringArray()
	for rid in relic_ids:
		var info: Dictionary = Relics.CATALOG.get(str(rid), {})
		names.append(str(info.get("name", rid)))
	return " · ".join(names)


func refresh(units: Array, fight_number: int, beat_number: int, log_text: String,
		deciding: bool, replay_mode: bool = false) -> void:
	for i in 2:
		var hp: int = units[i].hp
		var p_name: String = units[i].posture
		var bar_w: float = BAR_WIDTH * hp / 100.0
		_health[i].text = "%d" % hp
		_bars[i].size.x = bar_w
		_chip_targets[i] = bar_w
		if _chips[i].size.x < bar_w:
			_chips[i].size.x = bar_w
		if i == 1:
			_bars[i].position.x = 1244.0 - _bars[i].size.x
			_chips[1].position.x = 1244.0 - _chips[1].size.x
		_postures[i].text = p_name.to_upper()
		var p_color := MUTED
		if p_name == "Off-Balance":
			p_color = CORAL
		elif p_name == "Forward":
			p_color = AMBER
		_postures[i].add_theme_color_override("font_color", p_color)
		_relic_labels[i].text = _format_relic_line(units[i].get("relics", []))

	var fight_txt := "REPLAY" if replay_mode else ("%02d · %s" % [fight_number, _stage_name] if not _stage_name.is_empty() else "%02d" % fight_number)
	_fight.text = fight_txt
	_beat.text = "%02d" % beat_number
	log_label.text = log_text
	_timer_track.visible = deciding
	_timer.visible = deciding
	_phase_dot.color = GOLD if deciding else (CYAN if replay_mode else CORAL)
	for i in _move_bgs.size():
		_move_bgs[i].modulate.a = 1.0 if deciding else 0.42
		_move_nums[i].modulate.a = 1.0 if deciding else 0.45
		_move_names[i].modulate.a = 1.0 if deciding else 0.45


func countdown(fraction: float) -> void:
	_timer.size.x = roundf(280.0 * clampf(fraction, 0.0, 1.0))
	_timer.color = CORAL if fraction < 0.25 else GOLD


func set_upgrade(text: String) -> void:
	if not upgrade_label:
		upgrade_label = _label_in(_combat_root, Rect2(36, 102, 420, 18), "", 11, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	upgrade_label.text = text


func clear_result() -> void:
	_hide_stage_card()
	if overlay:
		overlay.hide()
		overlay.queue_free()
		overlay = null


func show_result(result: String, offers: Array = [], fight_number: int = 1,
		relic_offers: Array = [], special_label: String = "Meditate (+1F · +1A)",
		can_replay: bool = false, can_gauntlet: bool = false) -> void:
	clear_result()
	clear_callout()
	set_telegraph("")
	overlay = Control.new()
	overlay.size = Vector2(1280, 720)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	_box_in(overlay, Rect2(0, 128, 1280, 444), Color("#0b0f18e6"))
	_box_in(overlay, Rect2(0, 128, 1280, 2), Color("#f5c66c66"))
	_box_in(overlay, Rect2(0, 570, 1280, 2), Color("#f5c66c66"))

	var picking := result == "Upgrade"
	var title := "VICTORY  ·  FIGHT %02d" % fight_number if picking else result.to_upper()
	_label_in(overlay, Rect2(0, 152, 1280, 48), title, 36, CYAN if picking or result == "Victory" else CORAL)

	if picking:
		var upgrades: Array = preload("res://run.gd").UPGRADES
		for i in 3:
			_styled_panel(overlay, Rect2(130 + i * 345, 232, 320, 56), _panel_style(TRACK, Color("#4e6588"), 1, 2))
			_label_in(overlay, Rect2(146 + i * 345, 232, 288, 56), "%d   %s" % [i + 1, upgrades[i]], 17, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		for i in mini(3, offers.size()):
			var offer: Dictionary = offers[i]
			_styled_panel(overlay, Rect2(130 + i * 345, 308, 320, 60), _panel_style(Color("#243247"), GOLD, 1, 2))
			_label_in(overlay, Rect2(146 + i * 345, 308, 288, 60), "%d   %s" % [i + 4, offer.label], 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		for i in mini(2, relic_offers.size()):
			var r: Dictionary = relic_offers[i]
			_styled_panel(overlay, Rect2(130 + i * 345, 388, 320, 60), _panel_style(Color("#192e36"), CYAN, 1, 2))
			_label_in(overlay, Rect2(146 + i * 345, 388, 288, 60), "%d   %s · %s" % [i + 7, r.name, r.tag], 14, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
		_styled_panel(overlay, Rect2(820, 388, 320, 60), _panel_style(Color("#30261d"), AMBER, 1, 2))
		_label_in(overlay, Rect2(836, 388, 288, 60), "9   %s" % special_label, 14, AMBER, HORIZONTAL_ALIGNMENT_LEFT)
		if can_replay:
			_label_in(overlay, Rect2(440, 480, 400, 36), "SPACE   REPLAY", 14, MUTED)
	else:
		var y_line := 268
		if can_gauntlet:
			_styled_panel(overlay, Rect2(410, y_line, 460, 56), _panel_style(Color("#223447"), GOLD, 1, 2))
			_label_in(overlay, Rect2(420, y_line, 440, 56), "N   NEXT CHALLENGER", 18, GOLD)
			y_line += 78
		if can_replay:
			_styled_panel(overlay, Rect2(410, y_line, 460, 50), _panel_style(Color("#1a2736"), CYAN, 1, 2))
			_label_in(overlay, Rect2(420, y_line, 440, 50), "SPACE   REPLAY", 16, CYAN)
			y_line += 70
		_label_in(overlay, Rect2(410, y_line, 460, 36), "R   RESTART      ESC   MENU", 14, MUTED)
