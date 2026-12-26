extends CanvasLayer
## Minimal stylized keyboard-only HUD with Pip HP, 4 attributes, Freeze-Frame Move Selector,
## and an explicit Disco-Elysium-style animated 2d6 Dice Roll widget.

const Beat = preload("res://beat.gd")
const MoveCatalog = preload("res://move_catalog.gd")
const Relics = preload("res://relics.gd")

const INK := Color("#0d121d")
const TRACK := Color("#1c2434")
const TEXT := Color("#f2f4fa")
const MUTED := Color("#9fb0c8")
const CYAN := Color("#53e2dc")
const CORAL := Color("#f27266")
const GOLD := Color("#f5c66c")
const AMBER := Color("#f5a653")
const MAX_PIP_SLOTS := 9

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
	Beat.ROUNDHOUSE: "ROUNDHOUSE",
	Beat.ELBOW: "ELBOW",
	Beat.FLURRY: "FLURRY",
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
	Beat.ROUNDHOUSE: "ROUNDHOUSE · HIGH",
	Beat.ELBOW: "ELBOW · FAST",
	Beat.FLURRY: "FLURRY · COMBO",
}

const STAT_SHORT := {
	"force": "FORCE",
	"agility": "AGILITY",
	"insight": "INSIGHT",
	"grit": "GRIT",
}

# Standard 3x3 grid pip positions for die faces 1..6 (0..2 normalized)
const DIE_PIPS := {
	1: [Vector2(1, 1)],
	2: [Vector2(0, 0), Vector2(2, 2)],
	3: [Vector2(0, 0), Vector2(1, 1), Vector2(2, 2)],
	4: [Vector2(0, 0), Vector2(2, 0), Vector2(0, 2), Vector2(2, 2)],
	5: [Vector2(0, 0), Vector2(2, 0), Vector2(1, 1), Vector2(0, 2), Vector2(2, 2)],
	6: [Vector2(0, 0), Vector2(2, 0), Vector2(0, 1), Vector2(2, 1), Vector2(0, 2), Vector2(2, 2)],
}

var log_label: Label
var speed_lines: Control
var _combat_root: Control
var _health: Array[Label] = []
var _pip_rects: Array = [[], []]
var _pip_prev_hp: Array[int] = [6, 3]
var _pip_flash_t: Array[float] = [0.0, 0.0]
var _struct_bars: Array[ColorRect] = []
var _postures: Array[Label] = []
var _stat_labels: Array[Label] = []
var _relic_labels: Array[Label] = []
var _enemy_title: Label
var _fight: Label
var _beat: Label
var _stage_name := ""
var _phase_dot: ColorRect

var _move_bgs: Array[Panel] = []
var _move_bars: Array[ColorRect] = []
var _move_nums: Array[Label] = []
var _move_names: Array[Label] = []
var _move_tags: Array[Label] = []
var _cat_panels: Array[Panel] = []
var _cat_labels: Array[Label] = []
var _cat_page_label: Label
var _support_label: Label
var _move_style_normal: StyleBoxFlat
var _move_style_selected: StyleBoxFlat
var _move_style_empowered: StyleBoxFlat
var _cat_style_normal: StyleBoxFlat
var _cat_style_active: StyleBoxFlat
var _selected_move_idx := 0

var _odds_panel: Panel
var _odds_label: Label
var _matchup_panel: Panel
var _matchup_label: Label

var _telegraph_box: Panel
var _telegraph_label: Label
var _callout_box: Panel
var _callout_title: Label
var _callout_detail: Label

# Animated Disco-Elysium 2d6 Dice Roller
var _dice_root: Control
var _dice_box: Panel
var _die_panels: Array[Panel] = []
var _die_dots: Array = [[], []]
var _dice_header: Label
var _dice_math: Label
var _dice_verdict: Label
var _dice_active := false
var _dice_elapsed := 0.0
var _dice_roll_dur := 0.22
var _dice_hold_dur := 0.22
var _dice_final := [4, 3]
var _dice_tier := "PASS"
var _dice_shuffle_rng := RandomNumberGenerator.new()
var _dice_shuffle_acc := 0.0

# Hitstop Clash-Stamp 2d6 (non-blocking impact popup)
var _clash_dice_root: Control
var _clash_dice_box: Panel
var _clash_die_labels: Array[Label] = []
var _clash_dice_text: Label
var _clash_dice_tier: Label
var _clash_dice_timer := 0.0
var _clash_dice_max := 0.65

# Momentum Combo Escalation badge
var _combo_box: Panel
var _combo_label: Label
var _combo_pop_t := 0.0
var _combo_value := 0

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
	_dice_shuffle_rng.seed = 4242
	_move_style_normal = _panel_style(Color("#0c111cd4"), Color("#2c3c5699"), 1, 3)
	_move_style_selected = _panel_style(Color("#122a3bf5"), CYAN, 3, 4)
	_move_style_empowered = _panel_style(Color("#2a2212e0"), GOLD, 2, 3)
	_cat_style_normal = _panel_style(Color("#0b0f18b8"), Color("#2c3c5688"), 1, 2)
	_cat_style_active = _panel_style(Color("#1d2b3ce8"), GOLD, 2, 3)

	_build_combat_hud()
	_build_dice_widget()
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

	speed_lines = preload("res://speed_lines.gd").new()
	_combat_root.add_child(speed_lines)

	_fighter_panel(36, "PLAYER", CYAN, false)
	_enemy_title = _fighter_panel(824, "OPPONENT", CORAL, true)

	_fight = _label_in(_combat_root, Rect2(476, 14, 328, 18), "", 11, MUTED)
	_beat = _label_in(_combat_root, Rect2(540, 28, 200, 34), "", 26, TEXT)
	_phase_dot = _box_in(_combat_root, Rect2(624, 66, 32, 3), CYAN)

	# Compact enemy wind-up / Insight pill under center beat (wider for Insight candidate cues)
	_telegraph_box = _styled_panel(_combat_root, Rect2(370, 76, 540, 30), _panel_style(Color("#241219e4"), CORAL, 2, 3))
	_telegraph_label = _label_in(_combat_root, Rect2(380, 76, 520, 30), "", 14, CORAL)
	_telegraph_box.visible = false
	_telegraph_label.visible = false

	# Compact clash callout banner
	_callout_box = _styled_panel(_combat_root, Rect2(260, 78, 760, 56), _panel_style(Color("#0d121de0"), GOLD, 1, 2))
	_callout_title = _label_in(_combat_root, Rect2(274, 82, 732, 28), "", 22, GOLD)
	_callout_detail = _label_in(_combat_root, Rect2(274, 110, 732, 20), "", 12, MUTED)
	clear_callout()

	# Brief stage entry banner
	_stage_card_box = _box_in(_combat_root, Rect2(0, 296, 1280, 56), Color("#0b0f18c8"))
	_stage_card_label = _label_in(_combat_root, Rect2(0, 296, 1280, 56), "", 26, GOLD)
	_stage_card_box.visible = false
	_stage_card_label.visible = false

	# High-contrast surgical matchup & anatomical verdict strip
	_matchup_panel = _styled_panel(_combat_root, Rect2(350, 514, 580, 30), _panel_style(Color("#0a0f18f0"), CYAN, 2, 3))
	_matchup_label = _label_in(_combat_root, Rect2(360, 514, 560, 30), "", 15, CYAN)
	_matchup_panel.visible = false
	_matchup_label.visible = false

	# Selected move spec + check odds + support/stance readout
	_odds_panel = _styled_panel(_combat_root, Rect2(350, 548, 580, 26), _panel_style(Color("#0b101be6"), GOLD, 1, 2))
	_odds_label = _label_in(_combat_root, Rect2(360, 548, 560, 26), "", 13, GOLD)
	_odds_panel.visible = false
	_odds_label.visible = false

	# 6-tab posture-gated category selector strip ([Q] CORE / PUNCH / KICK / SLIP / GUARD / STEP [E])
	_cat_panels.clear()
	_cat_labels.clear()
	var tab_names := ["CORE", "PUNCH", "KICK", "SLIP", "GUARD", "STEP"]
	var tab_w := 92.0
	var tab_gap := 8.0
	var tab_total := tab_w * 6.0 + tab_gap * 5.0
	var tab_x := (1280.0 - tab_total) * 0.5
	_label_in(_combat_root, Rect2(tab_x - 36, 580, 32, 24), "[Q]", 12, GOLD)
	for c in 6:
		var cx := tab_x + c * (tab_w + tab_gap)
		var cp := _styled_panel(_combat_root, Rect2(cx, 580, tab_w, 24), _cat_style_normal)
		var cl := _label_in(cp, Rect2(0, 0, tab_w, 24), tab_names[c], 12, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		_cat_panels.append(cp)
		_cat_labels.append(cl)
	_label_in(_combat_root, Rect2(tab_x + tab_total + 4, 580, 32, 24), "[E]", 12, GOLD)
	_cat_page_label = _label_in(_combat_root, Rect2(tab_x + tab_total + 40, 580, 150, 24), "", 12, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	_support_label = _label_in(_combat_root, Rect2(40, 580, 260, 24), "", 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT)

	# Bold Ink-Lantern tactical move cards (tall, high-contrast, selected card pops upward!)
	var strip_w := 162.0
	var gap := 10.0
	var total_w := strip_w * 6.0 + gap * 5.0
	var start_x := (1280.0 - total_w) * 0.5
	for i in 6:
		var rx := start_x + i * (strip_w + gap)
		var bg := _styled_panel(_combat_root, Rect2(rx, 616, strip_w, 68), _move_style_normal)
		_move_bgs.append(bg)
		var bar := _box_in(bg, Rect2(0, 0, strip_w, 4), CYAN)
		bar.visible = false
		_move_bars.append(bar)
		var num := _label_in(bg, Rect2(8, 8, 22, 24), str(i + 1), 15, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
		_move_nums.append(num)
		var nm := _label_in(bg, Rect2(28, 7, strip_w - 34, 28), "", 15, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		_move_names.append(nm)
		var tg := _label_in(bg, Rect2(8, 38, strip_w - 16, 22), "", 11, MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		_move_tags.append(tg)

	# Quiet bottom ticker line (preserves combat log text & test assertions)
	log_label = _label_in(_combat_root, Rect2(40, 694, 1200, 20), "", 12, Color("#abbad2c8"))


func _build_dice_widget() -> void:
	_dice_root = Control.new()
	_dice_root.size = Vector2(1280, 720)
	_dice_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_root.visible = false
	add_child(_dice_root)

	# Compact upper-center dice strip so both fighters stay 100% visible during rolls!
	_dice_box = _styled_panel(_dice_root, Rect2(485, 82, 310, 118), _panel_style(Color("#0c111ce8"), GOLD, 2, 3))
	_dice_header = _label_in(_dice_root, Rect2(493, 86, 294, 18), "CHECK", 11, MUTED)

	_die_panels.clear()
	_die_dots = [[], []]
	for d in 2:
		var dx := 574.0 + d * 80.0
		var dp := _styled_panel(_dice_root, Rect2(dx, 108, 52, 52), _panel_style(Color("#f4efe2"), Color("#1a202c"), 2, 3))
		dp.pivot_offset = Vector2(26, 26)
		_die_panels.append(dp)
		for row in 3:
			for col in 3:
				var dot := _box_in(dp, Rect2(10 + col * 13, 10 + row * 13, 7, 7), Color("#151a24"))
				dot.visible = false
				_die_dots[d].append(dot)

	_dice_math = _label_in(_dice_root, Rect2(493, 162, 294, 16), "", 12, TEXT)
	_dice_verdict = _label_in(_dice_root, Rect2(493, 178, 294, 20), "", 15, GOLD)

	# Hitstop 2d6 Clash Stamp (snaps beside contact point during freeze frame, non-blocking)
	_clash_dice_root = Control.new()
	_clash_dice_root.size = Vector2(260, 68)
	_clash_dice_root.pivot_offset = Vector2(130, 34)
	_clash_dice_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clash_dice_root.visible = false
	add_child(_clash_dice_root)
	_clash_dice_box = _styled_panel(_clash_dice_root, Rect2(0, 0, 260, 68), _panel_style(Color("#0c111ce8"), GOLD, 2, 3))
	_clash_die_labels.clear()
	for d in 2:
		var badge := _styled_panel(_clash_dice_root, Rect2(10 + d * 36, 15, 30, 36), _panel_style(Color("#f4efe2"), Color("#1a202c"), 2, 3))
		var lbl := _label_in(badge, Rect2(0, 0, 30, 36), "4", 18, Color("#151a24"), HORIZONTAL_ALIGNMENT_CENTER)
		_clash_die_labels.append(lbl)
	_clash_dice_tier = _label_in(_clash_dice_root, Rect2(86, 10, 166, 22), "", 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_clash_dice_text = _label_in(_clash_dice_root, Rect2(86, 34, 166, 20), "", 11, TEXT, HORIZONTAL_ALIGNMENT_LEFT)

	# Momentum Combo Escalation badge (top-left under P1 bar)
	_combo_box = _styled_panel(_combat_root, Rect2(32, 122, 232, 38), _panel_style(Color("#121722e4"), GOLD, 2, 3))
	_combo_box.pivot_offset = Vector2(116, 19)
	_combo_box.visible = false
	_combo_label = _label_in(_combo_box, Rect2(0, 0, 232, 38), "", 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)


func _set_die_face(die_idx: int, value: int) -> void:
	var v := clampi(value, 1, 6)
	var active: Array = DIE_PIPS[v]
	var dots: Array = _die_dots[die_idx]
	for idx in dots.size():
		var col := idx % 3
		var row := idx / 3
		var show := false
		for p in active:
			if int(p.x) == col and int(p.y) == row:
				show = true
				break
		(dots[idx] as ColorRect).visible = show


func start_dice_roll(exec: Dictionary) -> void:
	_hide_stage_card()
	clear_callout()
	_dice_active = true
	_dice_elapsed = 0.0
	_dice_shuffle_acc = 0.0
	_dice_final = exec.get("dice", [4, 3])
	_dice_tier = str(exec.get("tier", "PASS"))
	var stat_name := str(STAT_SHORT.get(str(exec.get("stat", "force")), "FORCE"))
	var mv := str(SHORT_MOVE_NAMES.get(str(exec.get("move", "")), str(exec.get("move", ""))))
	_dice_header.text = "%s  ·  %s  (DC %d)" % [mv, stat_name, int(exec.get("dc", 6))]
	_dice_math.text = "ROLLING..."
	_dice_verdict.text = ""
	_dice_root.visible = true
	_set_die_face(0, _dice_shuffle_rng.randi_range(1, 6))
	_set_die_face(1, _dice_shuffle_rng.randi_range(1, 6))
	_dice_math.text = "2d6 + %d  vs  DC %d" % [int(exec.get("mod", 0)), int(exec.get("dc", 6))]
	_dice_root.set_meta("exec", exec)


func hide_dice_roll() -> void:
	_dice_active = false
	if _dice_root:
		_dice_root.visible = false
	for dp in _die_panels:
		dp.rotation_degrees = 0.0
		dp.scale = Vector2.ONE


func is_dice_rolling() -> bool:
	return _dice_active


func show_hitstop_dice(hit: Dictionary, screen_pos: Vector2) -> void:
	if not _clash_dice_root:
		return
	var atk_dice: Array = hit.get("atk_dice", [4, 3])
	if atk_dice.size() >= 2 and _clash_die_labels.size() >= 2:
		_clash_die_labels[0].text = str(int(atk_dice[0]))
		_clash_die_labels[1].text = str(int(atk_dice[1]))
	var tier := str(hit.get("tier", "Clean Hit"))
	var col := GOLD
	if tier == "Guard Break":
		col = CORAL
	elif tier == "Parried Off-Balance":
		col = CYAN
	elif tier == "Graze/Exchange":
		col = MUTED
	var combo_n := int(hit.get("combo_count", 0))
	var suffix := " · %d HIT" % combo_n if combo_n >= 2 else ""
	_clash_dice_tier.text = "%s%s" % [tier.to_upper(), suffix]
	_clash_dice_tier.add_theme_color_override("font_color", col)
	_clash_dice_text.text = str(hit.get("math", ""))
	var cx := clampf(screen_pos.x - 130.0, 28.0, 990.0)
	var cy := clampf(screen_pos.y - 118.0, 92.0, 540.0)
	_clash_dice_root.position = Vector2(cx, cy)
	_clash_dice_root.scale = Vector2.ONE * 1.24
	_clash_dice_root.modulate.a = 1.0
	_clash_dice_root.visible = true
	_clash_dice_timer = _clash_dice_max


func hide_hitstop_dice() -> void:
	_clash_dice_timer = 0.0
	if _clash_dice_root:
		_clash_dice_root.visible = false


func set_combo_badge(combo_count: int) -> void:
	_combo_value = maxi(0, combo_count)
	if not _combo_box:
		return
	if _combo_value < 2:
		_combo_box.visible = false
		return
	var tier_tag := "MOMENTUM" if _combo_value == 2 else ("ON FIRE!" if _combo_value == 3 else "OVERDRIVE!")
	var col := GOLD if _combo_value == 2 else (AMBER if _combo_value == 3 else CORAL)
	_combo_label.text = "%d HIT  ·  %s" % [_combo_value, tier_tag]
	_combo_label.add_theme_color_override("font_color", col)
	_combo_box.scale = Vector2.ONE * 1.28
	_combo_pop_t = 0.22
	_combo_box.visible = true


func _build_title_screen() -> void:
	_title_root = Control.new()
	_title_root.size = Vector2(1280, 720)
	_title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_root)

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
	var idx := 1 if mirrored else 0
	var outer := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	var inner := HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	var title_lbl := _label_in(_combat_root, Rect2(x, 12, 420, 26), title, 18, tint, outer)
	_health.append(_label_in(_combat_root, Rect2(x, 12, 420, 26), "", 16, TEXT, inner))

	# Discrete Pip HP slots (up to MAX_PIP_SLOTS)
	_pip_rects[idx] = []
	var pip_w := 38.0
	var pip_gap := 6.0
	for p in MAX_PIP_SLOTS:
		var px := (x + 420.0 - pip_w - p * (pip_w + pip_gap)) if mirrored else (x + p * (pip_w + pip_gap))
		var frame := _box_in(_combat_root, Rect2(px - 2, 40, pip_w + 4, 18), Color("#0a0e16e0"))
		var pip := _box_in(_combat_root, Rect2(px, 42, pip_w, 14), tint)
		_pip_rects[idx].append({"frame": frame, "fill": pip, "tint": tint})

	# Thin Sifu-style Structure pressure bar right beneath Pip HP
	_box_in(_combat_root, Rect2(x, 60, 420, 4), Color("#0a0e16d0"))
	var sb := _box_in(_combat_root, Rect2(x + (420.0 if mirrored else 0.0), 60, 0, 4), AMBER)
	_struct_bars.append(sb)

	_postures.append(_label_in(_combat_root, Rect2(x + (170 if mirrored else 0), 67, 250, 18), "", 12, MUTED, outer))
	_stat_labels.append(_label_in(_combat_root, Rect2(x + (0 if mirrored else 255), 67, 165, 18), "", 11, MUTED, inner))
	_relic_labels.append(_label_in(_combat_root, Rect2(x, 86, 420, 18), "", 11, GOLD, outer))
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
	hide_dice_roll()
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


func set_matchup_badge(text: String, kind: String, show: bool) -> void:
	_matchup_panel.visible = show and not text.is_empty()
	_matchup_label.visible = show and not text.is_empty()
	if show and not text.is_empty():
		var col := CYAN
		match kind:
			"win":
				col = CYAN
			"danger":
				col = CORAL
			"trade":
				col = GOLD
			_:
				col = MUTED
		_matchup_label.text = text
		_matchup_label.add_theme_color_override("font_color", col)


func set_category_state(cat_idx: int, support: String, stance: String, page_idx: int, page_total: int, deciding: bool) -> void:
	var is_grounded := support in MoveCatalog.SUPPORT_GROUNDED
	for c in _cat_panels.size():
		_cat_panels[c].visible = deciding and not is_grounded
		var active := (c == cat_idx)
		_cat_panels[c].add_theme_stylebox_override("panel", _cat_style_active if active else _cat_style_normal)
		_cat_labels[c].add_theme_color_override("font_color", GOLD if active else MUTED)
	if _cat_page_label:
		_cat_page_label.visible = deciding
		if is_grounded:
			_cat_page_label.text = "GROUNDED RECOVERY"
		elif page_total > 1:
			_cat_page_label.text = "PAGE %d/%d  (←/→)" % [page_idx + 1, page_total]
		else:
			_cat_page_label.text = ""
	if _support_label:
		_support_label.visible = deciding
		_support_label.text = "%s · %s" % [support.replace("_", " "), stance]


func set_selected_move(index: int, move_name: String, check_info: Dictionary, deciding: bool) -> void:
	_selected_move_idx = index
	for i in _move_bgs.size():
		var is_sel := deciding and (i == _selected_move_idx)
		_move_bgs[i].position.y = 602.0 if is_sel else 616.0
		_move_bgs[i].modulate.a = 1.0 if (is_sel or not deciding) else 0.72
		if i < _move_bars.size():
			_move_bars[i].visible = is_sel
		if is_sel:
			_move_bgs[i].add_theme_stylebox_override("panel", _move_style_selected)
		else:
			_move_bgs[i].add_theme_stylebox_override("panel", _move_style_normal)
	if deciding and not check_info.is_empty():
		var stat_name := str(STAT_SHORT.get(str(check_info.stat), "FORCE"))
		var pct := int(check_info.pct)
		var accent := CYAN if pct >= 70 else (GOLD if pct >= 45 else CORAL)
		var m := MoveCatalog.get_move(move_name)
		var speed_f := int(m.get("active_start", 0))
		if speed_f <= 0:
			speed_f = int(m.get("iasa", 18))
		var risky_tag := "ROLL %d%%" % pct if bool(m.get("risky", false)) else "INSTANT"
		var end_sup := str(m.get("end_support", "TWO_FEET")).replace("_", " ")
		_odds_label.text = "%s · %dF · %s (%s %+d) · END: %s" % [
			str(m.get("short", SHORT_MOVE_NAMES.get(move_name, move_name.to_upper()))),
			speed_f,
			risky_tag,
			stat_name,
			int(check_info.mod),
			end_sup,
		]
		_odds_label.add_theme_color_override("font_color", accent)
		_odds_panel.visible = true
		_odds_label.visible = true
	else:
		_odds_panel.visible = false
		_odds_label.visible = false


func set_moves(hand: Array, _deck_mode: bool, _draw_count: int, _discard_count: int,
		enemy_title: String, units: Array = []) -> void:
	for i in _move_bgs.size():
		if i >= hand.size():
			_move_bgs[i].visible = false
			continue
		_move_bgs[i].visible = true
		var m := str(hand[i])
		var mdata := MoveCatalog.get_move(m)
		_move_names[i].text = str(mdata.get("short", SHORT_MOVE_NAMES.get(m, m.to_upper())))
		if i < _move_tags.size():
			_move_tags[i].text = str(mdata.get("tag", Beat.MOVE_TAGS.get(m, "")))
		var empowered := false
		if units.size() == 2:
			empowered = Relics.is_empowered(units[0], units[1], m, Beat.STRIKES)
		_move_names[i].add_theme_color_override("font_color", GOLD if empowered else TEXT)
		_move_nums[i].add_theme_color_override("font_color", GOLD if empowered else CYAN)
		if i == _selected_move_idx:
			_move_bgs[i].add_theme_stylebox_override("panel", _move_style_selected)
			_move_bgs[i].position.y = 602.0
			_move_bgs[i].modulate.a = 1.0
			if i < _move_bars.size():
				_move_bars[i].visible = true
		else:
			_move_bgs[i].add_theme_stylebox_override("panel", _move_style_empowered if empowered else _move_style_normal)
			_move_bgs[i].position.y = 616.0
			_move_bgs[i].modulate.a = 0.72
			if i < _move_bars.size():
				_move_bars[i].visible = false
	_enemy_title.text = enemy_title


func set_stage_toggles(_pixel_on: bool, _muted: bool) -> void:
	pass


func set_telegraph(intent: String, blurred: bool = false, custom_override: String = "") -> void:
	var show := not intent.is_empty() or not custom_override.is_empty()
	_telegraph_box.visible = show
	_telegraph_label.visible = show
	if show:
		if not custom_override.is_empty():
			_telegraph_label.text = custom_override
		elif blurred:
			if intent in Beat.STRIKES:
				_telegraph_label.text = "HIGH STRIKE ?" if bool(Beat.STRIKES[intent].get("high", false)) else "LOW / WIDE ?"
			else:
				_telegraph_label.text = "FOOTWORK / GUARD ?"
		else:
			_telegraph_label.text = TELEGRAPH_LABELS.get(intent, intent.to_upper())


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


func show_dice_burst(_screen_pos: Vector2, _text: String, _accent: Color) -> void:
	pass


func clear_dice_burst() -> void:
	pass


func show_stage_card(fight_no: int, enemy: String, stage_name: String, accent: Color) -> void:
	_stage_card_label.text = "FIGHT %02d  —  %s  ·  %s" % [fight_no, enemy, stage_name]
	_stage_card_label.add_theme_color_override("font_color", accent.lightened(0.28))
	_stage_card_box.modulate.a = 1.0
	_stage_card_label.modulate.a = 1.0
	_stage_card_box.visible = true
	_stage_card_label.visible = true
	_stage_card_timer = 1.15


func clear_stage_card() -> void:
	_hide_stage_card()


func _hide_stage_card() -> void:
	_stage_card_timer = 0.0
	if _stage_card_box:
		_stage_card_box.visible = false
	if _stage_card_label:
		_stage_card_label.visible = false


func pulse_speed_lines(strength: float = 1.0) -> void:
	if speed_lines:
		speed_lines.pulse(strength)


func set_speed_line_anchors(p0: Vector2, p1: Vector2) -> void:
	if speed_lines:
		speed_lines.set_fighter_anchors(p0, p1)


func step_fx(delta: float) -> void:
	if speed_lines:
		speed_lines.step(delta)
	for i in 2:
		if _pip_flash_t[i] > 0.0:
			_pip_flash_t[i] = maxf(0.0, _pip_flash_t[i] - delta)

	if _stage_card_timer > 0.0:
		_stage_card_timer = maxf(0.0, _stage_card_timer - delta)
		var alpha := clampf(_stage_card_timer / 0.42, 0.0, 1.0)
		_stage_card_box.modulate.a = alpha
		_stage_card_label.modulate.a = alpha
		if _stage_card_timer <= 0.0:
			_hide_stage_card()

	if _clash_dice_timer > 0.0 and _clash_dice_root:
		_clash_dice_timer = maxf(0.0, _clash_dice_timer - delta)
		var prog := 1.0 - clampf(_clash_dice_timer / maxf(_clash_dice_max, 0.001), 0.0, 1.0)
		var pop := lerpf(1.24, 1.0, clampf(prog * 6.0, 0.0, 1.0))
		_clash_dice_root.scale = Vector2.ONE * pop
		_clash_dice_root.modulate.a = clampf((1.0 - prog) * 3.0, 0.0, 1.0)
		if _clash_dice_timer <= 0.0:
			_clash_dice_root.visible = false

	if _combo_pop_t > 0.0 and _combo_box:
		_combo_pop_t = maxf(0.0, _combo_pop_t - delta)
		var cp := clampf(_combo_pop_t / 0.22, 0.0, 1.0)
		_combo_box.scale = Vector2.ONE * lerpf(1.0, 1.28, cp)

	if _dice_active:
		_dice_elapsed += delta
		if _dice_elapsed < _dice_roll_dur:
			_dice_shuffle_acc += delta
			if _dice_shuffle_acc >= 0.06:
				_dice_shuffle_acc = 0.0
				_set_die_face(0, _dice_shuffle_rng.randi_range(1, 6))
				_set_die_face(1, _dice_shuffle_rng.randi_range(1, 6))
			var wobble := sin(_dice_elapsed * 42.0) * 14.0
			_die_panels[0].rotation_degrees = wobble
			_die_panels[1].rotation_degrees = -wobble * 1.15
			var s := 1.0 + sin(_dice_elapsed * 26.0) * 0.08
			_die_panels[0].scale = Vector2.ONE * s
			_die_panels[1].scale = Vector2.ONE * s
		else:
			_set_die_face(0, int(_dice_final[0]))
			_set_die_face(1, int(_dice_final[1]))
			_die_panels[0].rotation_degrees = 0.0
			_die_panels[1].rotation_degrees = 0.0
			_die_panels[0].scale = Vector2.ONE * 1.08
			_die_panels[1].scale = Vector2.ONE * 1.08
			var exec: Dictionary = _dice_root.get_meta("exec", {})
			_dice_math.text = "%d + %d + %d = %d   vs   DC %d" % [
				int(_dice_final[0]), int(_dice_final[1]),
				int(exec.get("mod", 0)), int(exec.get("total", 0)), int(exec.get("dc", 6))
			]
			match _dice_tier:
				"CRITICAL":
					_dice_verdict.text = "CRITICAL!"
					_dice_verdict.add_theme_color_override("font_color", GOLD)
				"PASS":
					_dice_verdict.text = "CHECK PASSED"
					_dice_verdict.add_theme_color_override("font_color", CYAN)
				"PARTIAL":
					_dice_verdict.text = "PARTIAL"
					_dice_verdict.add_theme_color_override("font_color", AMBER)
				_:
					_dice_verdict.text = "FUMBLE!"
					_dice_verdict.add_theme_color_override("font_color", CORAL)
			if _dice_elapsed >= _dice_roll_dur + _dice_hold_dur:
				hide_dice_roll()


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
		var hp: int = int(units[i].hp)
		var max_hp: int = int(units[i].get("max_hp", 6))
		if hp < _pip_prev_hp[i]:
			_pip_flash_t[i] = 0.25
		_pip_prev_hp[i] = hp
		_health[i].text = "%d/%d" % [hp, max_hp]
		var slots: Array = _pip_rects[i]
		for p in MAX_PIP_SLOTS:
			var entry: Dictionary = slots[p]
			var show_slot := p < max_hp
			(entry.frame as ColorRect).visible = show_slot
			var fill: ColorRect = entry.fill
			fill.visible = show_slot
			if show_slot:
				fill.color = (entry.tint as Color) if p < hp else (Color("#ffffffcc") if _pip_flash_t[i] > 0.0 and p == hp else TRACK)

		var p_name: String = str(units[i].posture)
		var sup_name: String = str(units[i].get("support", "TWO_FEET"))
		var st_val := int(units[i].get("structure", 0))
		var st_max := maxi(1, int(units[i].get("max_structure", 100)))
		var st_frac := clampf(float(st_val) / float(st_max), 0.0, 1.0)
		var st_w := 420.0 * st_frac
		_struct_bars[i].size.x = st_w
		_struct_bars[i].position.x = (1244.0 - st_w) if i == 1 else 36.0
		_struct_bars[i].color = CORAL if st_frac >= 0.72 else AMBER
		var sup_tag := "2-FEET"
		match sup_name:
			"GROUNDED_BACK", "GROUNDED_FACE":
				sup_tag = "DOWN!"
			"SINGLE_LEG_L", "SINGLE_LEG_R":
				sup_tag = "1-LEG"
			"CROUCHED":
				sup_tag = "CROUCH"
			_:
				sup_tag = "2-FEET"
		_postures[i].text = "%s · %s" % [p_name.to_upper(), sup_tag]
		var p_color := MUTED
		if sup_name in ["GROUNDED_BACK", "GROUNDED_FACE"] or p_name == "Off-Balance":
			p_color = CORAL
		elif sup_name in ["SINGLE_LEG_L", "SINGLE_LEG_R"] or p_name == "Forward":
			p_color = AMBER
		elif sup_name == "CROUCHED":
			p_color = CYAN
		_postures[i].add_theme_color_override("font_color", p_color)
		_stat_labels[i].text = "F%d  A%d  I%d  G%d" % [
			int(units[i].force), int(units[i].agility),
			int(units[i].get("insight", 2)), int(units[i].get("grit", 2))
		]
		_relic_labels[i].text = _format_relic_line(units[i].get("relics", []))

	var fight_txt := "REPLAY" if replay_mode else ("%02d · %s" % [fight_number, _stage_name] if not _stage_name.is_empty() else "%02d" % fight_number)
	_fight.text = fight_txt
	_beat.text = "%02d" % beat_number
	log_label.text = log_text
	_phase_dot.color = CYAN if deciding else (GOLD if replay_mode else CORAL)
	for i in _move_bgs.size():
		_move_bgs[i].modulate.a = 1.0 if deciding else 0.35
		_move_nums[i].modulate.a = 1.0 if deciding else 0.40
		_move_names[i].modulate.a = 1.0 if deciding else 0.40
	if not deciding:
		_odds_panel.visible = false
		_odds_label.visible = false
		_matchup_panel.visible = false
		_matchup_label.visible = false


func countdown(_fraction: float) -> void:
	# Freeze-frame turn-based mode has no countdown bar.
	pass


func set_upgrade(text: String) -> void:
	if not upgrade_label:
		upgrade_label = _label_in(_combat_root, Rect2(36, 102, 420, 18), "", 11, CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	upgrade_label.text = text


func clear_result() -> void:
	_hide_stage_card()
	hide_dice_roll()
	if overlay:
		overlay.hide()
		overlay.queue_free()
		overlay = null


func show_result(result: String, offers: Array = [], fight_number: int = 1,
		relic_offers: Array = [], special_label: String = "Meditate (+1 All)",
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
