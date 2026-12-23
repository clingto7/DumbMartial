extends Node3D

const Beat = preload("res://beat.gd")
const RIG_SCENE := preload("res://assets/characters/fighter_rig.glb")

const CLIP_MAP := {
	Beat.JAB: {"clip": "Punch_Jab", "windup": 0.11, "contact": 0.24, "end": 0.833, "contact_tick": 18.0, "trail": "hand_l", "high": true},
	Beat.SWEEP: {"clip": "Low_Sweep", "windup": 0.42, "contact": 0.75, "end": 1.250, "contact_tick": 26.0, "trail": "foot_r", "high": false},
	Beat.GUARD: {"clip": "Idle_Shield", "windup": 0.18, "contact": 0.90, "end": 2.200, "contact_tick": 20.0},
	Beat.HASTY: {"clip": "Idle_Shield", "windup": 0.04, "contact": 0.45, "end": 1.350, "contact_tick": 20.0},
	Beat.STEP: {"clip": "Jog_Fwd", "windup": 0.18, "contact": 0.46, "end": 0.917, "contact_tick": 14.0},
	"Left": {"clip": "Sidestep_Left", "windup": 0.34, "contact": 0.68, "end": 1.167, "contact_tick": 16.0},
	"Right": {"clip": "Sidestep_Right", "windup": 0.34, "contact": 0.68, "end": 1.167, "contact_tick": 16.0},
	Beat.CROSS: {"clip": "Punch_Cross", "windup": 0.14, "contact": 0.375, "end": 1.000, "contact_tick": 22.0, "trail": "hand_r", "high": true},
	Beat.HOOK: {"clip": "Melee_Hook", "windup": 0.14, "contact": 0.286, "end": 0.458, "contact_tick": 21.0, "trail": "hand_r", "high": false},
	Beat.RUSH: {"clip": "Shield_Dash", "windup": 0.22, "contact": 0.56, "end": 1.083, "contact_tick": 20.0, "trail": "hand_l", "high": false},
	Beat.SLIDE: {"clip": "Slide_Start", "windup": 0.18, "contact": 0.48, "end": 0.833, "contact_tick": 24.0, "trail": "foot_r", "high": false},
	Beat.ROLL: {"clip": "Roll", "windup": 0.18, "contact": 0.72, "end": 1.458, "contact_tick": 18.0, "trail": "", "high": false},
}

const REACTION_MAP := {
	"Guard Break": {"clip": "Idle_Shield_Break", "start": 0.06, "end": 0.98, "ticks": 14.0},
	"Clean Hit": {"clip": "Hit_Head", "start": 0.0, "end": 0.41, "ticks": 14.0},
	"Graze/Exchange": {"clip": "Hit_Chest", "start": 0.0, "end": 0.33, "ticks": 14.0},
	"Parried Off-Balance": {"clip": "Hit_Knockback", "start": 0.05, "end": 0.78, "ticks": 14.0},
	"KO": {"clip": "Death01", "start": 0.05, "end": 2.25, "ticks": 24.0},
}

var rig_root: Node3D
var rig: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var last_reaction := ""
var impact_tick := 0.0
var visual_offset := Vector3.ZERO
var _current_clip := ""
var _is_player := true

var _body_mat: StandardMaterial3D
var _joint_mat: StandardMaterial3D
var _marker_mat: StandardMaterial3D
var _wrap_mat: StandardMaterial3D
var _contact_shadow: MeshInstance3D
var _rig_meshes: Array[MeshInstance3D] = []
var _marker_meshes: Array[MeshInstance3D] = []
var _trail_bars: Dictionary = {}
var _trail_mats: Dictionary = {}
var _flash_mats: Dictionary = {}


func setup(player: bool) -> void:
	_is_player = player
	rig_root = Node3D.new()
	add_child(rig_root)
	# Packed glTF rig punches along +Z; rotate PI so local -Z faces the opponent.
	rig_root.rotation.y = PI

	rig = RIG_SCENE.instantiate()
	rig_root.add_child(rig)

	var players := rig.find_children("*", "AnimationPlayer", true, false)
	var skeletons := rig.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty():
		push_error("fighter_rig.glb missing AnimationPlayer or Skeleton3D")
		return
	anim_player = players[0]
	skeleton = skeletons[0]
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var body_color := Color("cfc7b8") if player else Color("c2aa9c")
	var joint_color := Color("1dbdb0") if player else Color("e0533c")
	var wrap_color := Color("22303a") if player else Color("2b2b33")
	_apply_studio_materials(body_color, joint_color, wrap_color)
	_attach_team_markers(joint_color)
	_attach_contact_shadow()
	_attach_strike_trails()
	_init_flash_materials()
	pose("", "Stable", 0.0, "")


func _make_toon_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	mat.rim_enabled = true
	mat.rim = 0.55
	mat.rim_tint = 0.5
	return mat


func _apply_studio_materials(body_color: Color, joint_color: Color, wrap_color: Color) -> void:
	_body_mat = _make_toon_mat(body_color)
	_joint_mat = _make_toon_mat(joint_color)
	_wrap_mat = _make_toon_mat(wrap_color)

	_rig_meshes.clear()
	for mesh_node in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh_node as MeshInstance3D
		if not mi:
			continue
		_rig_meshes.append(mi)
		if mi.mesh and mi.mesh.get_surface_count() >= 1:
			mi.set_surface_override_material(0, _body_mat)
		if mi.mesh and mi.mesh.get_surface_count() >= 2:
			mi.set_surface_override_material(1, _joint_mat)


func _attach_team_markers(accent: Color) -> void:
	_marker_mat = _make_toon_mat(accent)
	_marker_meshes.clear()

	if skeleton.find_bone("Head") >= 0:
		var head_attach := BoneAttachment3D.new()
		head_attach.bone_name = "Head"
		skeleton.add_child(head_attach)
		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.108
		cyl.bottom_radius = 0.108
		cyl.height = 0.036
		cyl.material = _marker_mat
		band.mesh = cyl
		band.position = Vector3(0, 0.08, 0.01)
		head_attach.add_child(band)
		_marker_meshes.append(band)

		# Two trailing headband tails behind the head
		for side in [-1.0, 1.0]:
			var tail := MeshInstance3D.new()
			var tbox := BoxMesh.new()
			tbox.size = Vector3(0.035, 0.012, 0.22)
			tbox.material = _marker_mat
			tail.mesh = tbox
			tail.position = Vector3(0.035 * side, 0.045, -0.16)
			tail.rotation_degrees = Vector3(-26.0, 16.0 * side, 0.0)
			head_attach.add_child(tail)
			_marker_meshes.append(tail)

	if skeleton.find_bone("pelvis") >= 0:
		var waist_attach := BoneAttachment3D.new()
		waist_attach.bone_name = "pelvis"
		skeleton.add_child(waist_attach)
		var sash := MeshInstance3D.new()
		var belt := CylinderMesh.new()
		belt.top_radius = 0.155
		belt.bottom_radius = 0.155
		belt.height = 0.055
		belt.material = _marker_mat
		sash.mesh = belt
		sash.position = Vector3(0, 0.06, 0)
		sash.scale = Vector3(1.12, 1.0, 0.86)
		waist_attach.add_child(sash)
		_marker_meshes.append(sash)

		# Two short hanging belt ends in front of waist
		for side: float in [-1.0, 1.0]:
			var end_strip := MeshInstance3D.new()
			var sbox := BoxMesh.new()
			sbox.size = Vector3(0.040, 0.18, 0.015)
			sbox.material = _marker_mat
			end_strip.mesh = sbox
			end_strip.position = Vector3(0.036 * side, -0.075, 0.118)
			end_strip.rotation_degrees = Vector3(4.0, 0.0, 8.0 * side)
			waist_attach.add_child(end_strip)
			_marker_meshes.append(end_strip)

	# Hand/wrist wraps on hand_l and hand_r
	for hand_bone in ["hand_l", "hand_r"]:
		if skeleton.find_bone(hand_bone) >= 0:
			var hand_attach := BoneAttachment3D.new()
			hand_attach.bone_name = hand_bone
			skeleton.add_child(hand_attach)
			var wrap := MeshInstance3D.new()
			var wcyl := CylinderMesh.new()
			wcyl.top_radius = 0.048
			wcyl.bottom_radius = 0.048
			wcyl.height = 0.10
			wcyl.radial_segments = 10
			wcyl.material = _wrap_mat
			wrap.mesh = wcyl
			wrap.position = Vector3(0.0, 0.02, 0.0)
			hand_attach.add_child(wrap)
			_marker_meshes.append(wrap)


func _attach_contact_shadow() -> void:
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.004
	disc.radial_segments = 20
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.0, 0.0, 0.0, 0.42)
	disc.material = smat
	_contact_shadow.mesh = disc
	_contact_shadow.position = Vector3(0.0, 0.008, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func _attach_strike_trails() -> void:
	_trail_bars.clear()
	_trail_mats.clear()
	for bone_name in ["hand_l", "hand_r", "foot_r"]:
		if skeleton.find_bone(bone_name) < 0:
			continue
		var attach := BoneAttachment3D.new()
		attach.bone_name = bone_name
		skeleton.add_child(attach)
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.06, 0.46)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color = Color(0.28, 0.92, 1.0, 1.0)
		mi.mesh = box
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		attach.add_child(mi)
		_trail_bars[bone_name] = mi
		_trail_mats[bone_name] = mat


func _init_flash_materials() -> void:
	_flash_mats.clear()
	var tiers := {
		"Guard Break": Color(1.0, 0.82, 0.22),
		"Parried Off-Balance": Color(0.32, 0.92, 1.0),
		"Clean Hit": Color(1.0, 1.0, 1.0),
		"Graze/Exchange": Color(0.76, 0.78, 0.82),
		"KO": Color(0.95, 0.16, 0.22),
	}
	for tier_name in tiers:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = tiers[tier_name]
		_flash_mats[tier_name] = mat


func apply_profile(visual: Dictionary) -> void:
	if rig_root:
		rig_root.scale = Vector3.ONE * float(visual.get("scale", 1.0))
	if _body_mat and visual.has("body"):
		_body_mat.albedo_color = visual["body"]
	var accent_col: Variant = visual.get("accent", visual.get("joint", null))
	if accent_col != null:
		if _joint_mat:
			_joint_mat.albedo_color = accent_col
		if _marker_mat:
			_marker_mat.albedo_color = accent_col
	if _wrap_mat:
		_wrap_mat.albedo_color = visual.get("wrap", Color("2b2b33"))


func set_flash(on: bool, tier: String = "Clean Hit") -> void:
	if on:
		var fmat: StandardMaterial3D = _flash_mats.get(tier, _flash_mats.get("Clean Hit", null))
		if not fmat:
			return
		for mi in _rig_meshes:
			if mi.mesh and mi.mesh.get_surface_count() >= 1:
				mi.set_surface_override_material(0, fmat)
			if mi.mesh and mi.mesh.get_surface_count() >= 2:
				mi.set_surface_override_material(1, fmat)
		for mmi in _marker_meshes:
			mmi.material_override = fmat
	else:
		for mi in _rig_meshes:
			if mi.mesh and mi.mesh.get_surface_count() >= 1:
				mi.set_surface_override_material(0, _body_mat)
			if mi.mesh and mi.mesh.get_surface_count() >= 2:
				mi.set_surface_override_material(1, _joint_mat)
		for mmi in _marker_meshes:
			mmi.material_override = null


func _hide_trails() -> void:
	for bar in _trail_bars.values():
		(bar as MeshInstance3D).visible = false


func _seek_clip(clip: String, time_sec: float) -> void:
	if not anim_player or not anim_player.has_animation(clip):
		return
	var anim := anim_player.get_animation(clip)
	var clamped := clampf(time_sec, 0.0, maxf(anim.length - 0.001, 0.0))
	if _current_clip != clip:
		_current_clip = clip
		anim_player.play(clip)
	anim_player.seek(clamped, true)
	anim_player.advance(0.0)


func pose(move: String, posture: String, tick: float, reaction: String) -> void:
	if rig_root:
		rig_root.position = visual_offset
	_hide_trails()
	if not anim_player:
		return

	if reaction != last_reaction:
		last_reaction = reaction
		impact_tick = tick

	var is_window := tick <= 1.0
	if is_window:
		if move != "" and move in CLIP_MAP:
			var cfg: Dictionary = CLIP_MAP[move]
			var windup_t: float = lerpf(0.0, cfg.windup, smoothstep(0.0, 0.72, tick))
			_seek_clip(cfg.clip, windup_t)
		else:
			match posture:
				"Forward":
					_seek_clip("Punch_Cross", 0.56 + 0.04 * sin(tick * PI))
				"Off-Balance":
					_seek_clip("Idle_Shield_Break", 0.44 + 0.05 * sin(tick * PI))
				_:
					_seek_clip("Idle", tick * 1.1)
		return

	# Execution phase (tick > 1.0)
	if reaction != "" and reaction in REACTION_MAP:
		var rcfg: Dictionary = REACTION_MAP[reaction]
		var r_frac := clampf((tick - impact_tick) / float(rcfg.ticks), 0.0, 1.0)
		_seek_clip(rcfg.clip, lerpf(rcfg.start, rcfg.end, r_frac))
		return

	if move in CLIP_MAP:
		var cfg: Dictionary = CLIP_MAP[move]
		var c_tick: float = cfg.contact_tick
		var anim_t := 0.0
		if move == Beat.HASTY and tick < 10.0:
			_seek_clip("Idle", tick * 0.03)
			return
		var is_strike := move in Beat.STRIKES
		if tick <= c_tick:
			var frac := clampf((tick - 1.0) / maxf(c_tick - 1.0, 1.0), 0.0, 1.0)
			if is_strike:
				frac = pow(frac, 2.3)
			anim_t = lerpf(cfg.windup, cfg.contact, frac)
		else:
			var frac := clampf((tick - c_tick) / maxf(45.0 - c_tick, 1.0), 0.0, 1.0)
			if is_strike:
				frac = 1.0 - pow(1.0 - frac, 3.0)
			anim_t = lerpf(cfg.contact, cfg.end, frac)
		_seek_clip(cfg.clip, anim_t)

		var trail_bone: String = str(cfg.get("trail", ""))
		if tick > 1.0 and reaction == "" and trail_bone != "" and trail_bone in _trail_bars:
			if tick >= c_tick - 6.0 and tick <= c_tick + 3.0:
				var bar: MeshInstance3D = _trail_bars[trail_bone]
				var tmat: StandardMaterial3D = _trail_mats[trail_bone]
				if bool(cfg.get("high", false)):
					tmat.albedo_color = Color(0.28, 0.92, 1.0, 1.0) if _is_player else Color(1.0, 0.36, 0.28, 1.0)
				else:
					tmat.albedo_color = Color(1.0, 0.80, 0.22, 1.0)
				bar.visible = true
		return

	_seek_clip("Idle", tick * 0.03)
