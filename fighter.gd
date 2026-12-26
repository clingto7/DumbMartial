extends Node3D

const Beat = preload("res://beat.gd")
const MoveCatalog = preload("res://move_catalog.gd")
const RIG_SCENE := preload("res://assets/characters/fighter_rig.glb")

const CLIP_MAP := {
	Beat.JAB: {"clip": "Punch_Jab", "windup": 0.11, "contact": 0.24, "end": 0.833, "contact_tick": 18.0, "trail": "hand_l", "high": true},
	Beat.SWEEP: {"clip": "Low_Sweep", "windup": 0.0, "contact": 0.46, "end": 1.000, "contact_tick": 26.0, "trail": "foot_r", "high": false},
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
	Beat.ROUNDHOUSE: {"clip": "Mixamo_Roundhouse", "windup": 0.36, "contact": 0.86, "end": 1.62, "contact_tick": 25.0, "trail": "foot_r", "high": true},
	Beat.ELBOW: {"clip": "Mixamo_Elbow", "windup": 0.20, "contact": 0.56, "end": 1.12, "contact_tick": 16.0, "trail": "hand_r", "high": true},
	Beat.FLURRY: {"clip": "Mixamo_PunchCombo", "windup": 0.18, "contact": 0.72, "end": 1.46, "contact_tick": 19.0, "trail": "hand_l", "high": true},
}

const REACTION_MAP := {
	"Guard Break": {"clip": "Mixamo_ShovedSpin", "start": 0.06, "end": 1.25, "ticks": 18.0},
	"Knockdown": {"clip": "Mixamo_KnockedDown", "start": 0.06, "end": 1.68, "ticks": 22.0},
	"Clean Hit": {"clip": "Mixamo_StomachHit", "start": 0.04, "end": 0.78, "ticks": 14.0},
	"Graze/Exchange": {"clip": "Hit_Chest", "start": 0.0, "end": 0.33, "ticks": 12.0},
	"Parried Off-Balance": {"clip": "Hit_Knockback", "start": 0.04, "end": 0.68, "ticks": 14.0},
	"KO": {"clip": "Death01", "start": 0.05, "end": 2.15, "ticks": 24.0},
}

var rig_root: Node3D
var rig: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var hit_modifier: SkeletonModifier3D
var last_reaction := ""
var impact_tick := 0.0
var visual_offset := Vector3.ZERO
var knockback_vel := Vector3.ZERO
var stance_name := "ORTHODOX"
var _current_clip := ""
var _is_player := true
var _blend_mode := false

var _body_mat: StandardMaterial3D
var _joint_mat: StandardMaterial3D
var _marker_mat: StandardMaterial3D
var _wrap_mat: StandardMaterial3D
var _garment_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D
var _feature_mat: StandardMaterial3D
var _contact_shadow: MeshInstance3D
var _rig_meshes: Array[MeshInstance3D] = []
var _marker_meshes: Array[MeshInstance3D] = []
var _style_nodes: Dictionary = {}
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
	hit_modifier = preload("res://hit_reaction_modifier.gd").new()
	skeleton.add_child(hit_modifier)
	hit_modifier.setup_bones()

	var skin_color := Color("d8a986") if player else Color("cfa07e")
	var garment_color := Color("d8d3c8") if player else Color("b8a892")
	var pants_color := Color("27364a") if player else Color("4a3b31")
	var accent_color := Color("22bfb5") if player else Color("d94a38")
	var wrap_color := Color("1f2833") if player else Color("2b2320")
	var hair_color := Color("1d1a1f") if player else Color("231c18")
	_apply_studio_materials(skin_color, garment_color, pants_color, accent_color, wrap_color, hair_color)
	_attach_garments()
	_attach_team_markers(accent_color)
	_attach_style_props()
	_set_style("player" if player else "novice")
	_attach_contact_shadow()
	_attach_strike_trails()
	_init_flash_materials()
	pose("", "Stable", 0.0, "")


func setup_ghost(player: bool) -> void:
	_is_player = player
	rig_root = Node3D.new()
	add_child(rig_root)
	rig_root.rotation.y = PI

	rig = RIG_SCENE.instantiate()
	rig_root.add_child(rig)

	var players := rig.find_children("*", "AnimationPlayer", true, false)
	var skeletons := rig.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty():
		return
	anim_player = players[0]
	skeleton = skeletons[0]
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	hit_modifier = preload("res://hit_reaction_modifier.gd").new()
	skeleton.add_child(hit_modifier)
	hit_modifier.setup_bones()

	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(0.24, 0.94, 0.90, 0.36) if player else Color(1.0, 0.34, 0.30, 0.34)
	_body_mat = gmat
	_joint_mat = gmat
	_rig_meshes.clear()
	for mesh_node in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh_node as MeshInstance3D
		if not mi:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = gmat
		_rig_meshes.append(mi)
	visible = false


func _make_toon_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	mat.rim_enabled = true
	mat.rim = 0.48
	mat.rim_tint = 0.45
	return mat


func _apply_studio_materials(skin_color: Color, garment_color: Color, pants_color: Color,
		accent_color: Color, wrap_color: Color, hair_color: Color) -> void:
	_body_mat = _make_toon_mat(skin_color)
	_joint_mat = _make_toon_mat(pants_color)
	_garment_mat = _make_toon_mat(garment_color)
	_pants_mat = _make_toon_mat(pants_color)
	_marker_mat = _make_toon_mat(accent_color)
	_wrap_mat = _make_toon_mat(wrap_color)
	_hair_mat = _make_toon_mat(hair_color)
	_feature_mat = _make_toon_mat(Color("16151a"))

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


func _attach_bone_node(bone_name: String) -> BoneAttachment3D:
	if skeleton.find_bone(bone_name) < 0:
		return null
	var attach := BoneAttachment3D.new()
	attach.bone_name = bone_name
	skeleton.add_child(attach)
	return attach


func _add_bone_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, track_flash: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if track_flash:
		_marker_meshes.append(mi)
	return mi


func _add_bone_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float,
		mat: Material, scale_v: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO,
		segs: int = 12, track_flash: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = segs
	cyl.material = mat
	mi.mesh = cyl
	mi.position = pos
	mi.scale = scale_v
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if track_flash:
		_marker_meshes.append(mi)
	return mi


func apply_hit_impulse(world_dir: Vector3, strength: float, high_hit: bool = true) -> void:
	if hit_modifier:
		hit_modifier.apply_impulse(world_dir, strength, high_hit)


func set_hit_modifier_paused(p: bool) -> void:
	if hit_modifier:
		hit_modifier.paused = p


func reset_hit_impulse() -> void:
	if hit_modifier:
		hit_modifier.paused = false
		hit_modifier.reset_impulses()


func get_bone_world_pos(bone_name: String, fallback_y: float = 1.0) -> Vector3:
	if skeleton and bone_name != "":
		var idx := skeleton.find_bone(bone_name)
		if idx >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(idx).origin
	return global_position + Vector3(0.0, fallback_y, 0.0)


func _clip_cfg(move_name: String) -> Dictionary:
	if move_name in CLIP_MAP:
		return CLIP_MAP[move_name]
	var m := MoveCatalog.get_move(move_name)
	if not m.is_empty():
		var limb := str(m.get("limb", ""))
		var trail := "hand_l" if limb in ["hand_l", "elbow_l"] else ("hand_r" if limb in ["hand_r", "elbow_r"] else ("foot_r" if limb != "" else ""))
		return {
			"clip": str(m.get("clip", "Idle")),
			"windup": float(m.get("windup", 0.12)),
			"contact": float(m.get("contact", 0.35)),
			"end": float(m.get("end", 0.90)),
			"contact_tick": float(m.get("active_start", 18)),
			"trail": trail,
			"high": str(m.get("zone", "HIGH")) == "HIGH",
		}
	return {}


func get_strike_contact_point(move_name: String, defender_fighter, high_hit: bool) -> Vector3:
	var cfg: Dictionary = _clip_cfg(move_name)
	var atk_bone: String = str(cfg.get("trail", "hand_r"))
	var def_bone: String = "spine_03" if high_hit else ("calf_r" if move_name in [Beat.SWEEP, Beat.SLIDE] else "pelvis")
	var atk_pt := get_bone_world_pos(atk_bone, 1.25 if high_hit else 0.75)
	var def_pt: Vector3 = defender_fighter.get_bone_world_pos(def_bone, 1.20 if high_hit else 0.55)
	return atk_pt.lerp(def_pt, 0.38)


func get_active_trail_segment(move_name: String) -> Array:
	var cfg: Dictionary = _clip_cfg(move_name)
	var tip_bone: String = str(cfg.get("trail", ""))
	if tip_bone == "" or not skeleton:
		return []
	var root_bone := "lowerarm_l" if tip_bone == "hand_l" else ("lowerarm_r" if tip_bone == "hand_r" else "calf_r")
	var tip_pt := get_bone_world_pos(tip_bone, 1.0)
	var root_pt := get_bone_world_pos(root_bone, 0.9)
	return [tip_pt, root_pt]


func _attach_garments() -> void:
	_marker_meshes.clear()

	# Torso martial-arts gi tunic + crossed collar lapels (offset outward to avoid z-fighting)
	var torso := _attach_bone_node("spine_02")
	if torso:
		_add_bone_cyl(torso, Vector3(0.0, 0.04, 0.0), 0.192, 0.162, 0.36, _garment_mat, Vector3(1.22, 1.0, 0.88))
		# Diagonal V-neck lapel trim across chest (+Z faces forward on glTF rig)
		_add_bone_box(torso, Vector3(-0.048, 0.075, 0.145), Vector3(0.038, 0.23, 0.028), _marker_mat, Vector3(-8.0, 0.0, -24.0))
		_add_bone_box(torso, Vector3(0.048, 0.075, 0.145), Vector3(0.038, 0.23, 0.028), _marker_mat, Vector3(-8.0, 0.0, 24.0))

	# Upper shoulders / sleeves
	for u_bone in ["upperarm_l", "upperarm_r"]:
		var ua := _attach_bone_node(u_bone)
		if ua:
			_add_bone_cyl(ua, Vector3(0.0, 0.08, 0.0), 0.082, 0.092, 0.19, _garment_mat, Vector3.ONE, Vector3.ZERO, 10)

	# Stylized gi trousers (hakama-inspired tapered thighs & calf wraps)
	for thigh_bone in ["thigh_l", "thigh_r"]:
		var th := _attach_bone_node(thigh_bone)
		if th:
			_add_bone_cyl(th, Vector3(0.0, 0.19, 0.0), 0.104, 0.124, 0.39, _pants_mat, Vector3.ONE, Vector3.ZERO, 10)
	for calf_bone in ["calf_l", "calf_r"]:
		var cf := _attach_bone_node(calf_bone)
		if cf:
			_add_bone_cyl(cf, Vector3(0.0, 0.13, 0.0), 0.078, 0.096, 0.27, _pants_mat, Vector3.ONE, Vector3.ZERO, 10)
			_add_bone_cyl(cf, Vector3(0.0, 0.30, 0.0), 0.068, 0.072, 0.12, _wrap_mat, Vector3.ONE, Vector3.ZERO, 10)

	# Forearm bracers / cloth wrist wraps
	for arm_bone in ["lowerarm_l", "lowerarm_r"]:
		var la := _attach_bone_node(arm_bone)
		if la:
			_add_bone_cyl(la, Vector3(0.0, 0.19, 0.0), 0.056, 0.062, 0.15, _wrap_mat, Vector3.ONE, Vector3.ZERO, 10)

	# Hand wraps on hands
	for hand_bone in ["hand_l", "hand_r"]:
		var hb := _attach_bone_node(hand_bone)
		if hb:
			_add_bone_cyl(hb, Vector3(0.0, 0.02, 0.0), 0.054, 0.054, 0.10, _wrap_mat, Vector3.ONE, Vector3.ZERO, 10)

	# Dark cloth martial-arts shoes / tabi
	for foot_bone in ["foot_l", "foot_r"]:
		var ft := _attach_bone_node(foot_bone)
		if ft:
			_add_bone_box(ft, Vector3(0.0, 0.075, -0.015), Vector3(0.096, 0.18, 0.088), _wrap_mat)

	# Stylized eyes/brow strip on head so facing reads immediately
	var head := _attach_bone_node("Head")
	if head:
		_add_bone_box(head, Vector3(0.0, 0.052, 0.108), Vector3(0.12, 0.022, 0.024), _feature_mat)
		_add_bone_cyl(head, Vector3(0.0, 0.122, -0.008), 0.108, 0.118, 0.095, _hair_mat, Vector3(1.0, 1.0, 1.06))


func _attach_team_markers(_accent: Color) -> void:
	var head_attach := _attach_bone_node("Head")
	if head_attach:
		_add_bone_cyl(head_attach, Vector3(0.0, 0.085, 0.006), 0.122, 0.122, 0.036, _marker_mat)
		for side: float in [-1.0, 1.0]:
			_add_bone_box(head_attach, Vector3(0.035 * side, 0.055, -0.17), Vector3(0.035, 0.012, 0.22),
				_marker_mat, Vector3(-26.0, 16.0 * side, 0.0))

	var waist_attach := _attach_bone_node("pelvis")
	if waist_attach:
		# Lower gi skirt flap over pelvis/hips
		_add_bone_cyl(waist_attach, Vector3(0.0, 0.01, 0.0), 0.178, 0.186, 0.17, _garment_mat, Vector3(1.16, 1.0, 0.92))
		# Obi sash belt
		_add_bone_cyl(waist_attach, Vector3(0.0, 0.072, 0.0), 0.182, 0.182, 0.064, _marker_mat, Vector3(1.20, 1.0, 0.94))
		# Belt knot & trailing ends
		_add_bone_box(waist_attach, Vector3(0.0, 0.068, 0.168), Vector3(0.074, 0.052, 0.05), _marker_mat)
		for side: float in [-1.0, 1.0]:
			_add_bone_box(waist_attach, Vector3(0.038 * side, -0.065, 0.162), Vector3(0.040, 0.19, 0.015),
				_marker_mat, Vector3(6.0, 0.0, 10.0 * side))


func _attach_style_props() -> void:
	_style_nodes.clear()
	for s_name in ["player", "novice", "guard", "master", "shadow", "champion"]:
		_style_nodes[s_name] = []

	var head := _attach_bone_node("Head")
	var torso := _attach_bone_node("spine_02")
	var neck := _attach_bone_node("spine_03")
	var cl_l := _attach_bone_node("clavicle_l")
	var cl_r := _attach_bone_node("clavicle_r")

	# Player: tied martial-arts topknot bun
	if head:
		var bun := _add_bone_cyl(head, Vector3(0.0, 0.185, -0.045), 0.042, 0.032, 0.07, _hair_mat, Vector3.ONE, Vector3(-24.0, 0.0, 0.0), 10)
		_style_nodes["player"].append(bun)
		var bun_tie := _add_bone_cyl(head, Vector3(0.0, 0.16, -0.03), 0.038, 0.038, 0.018, _marker_mat, Vector3.ONE, Vector3(-24.0, 0.0, 0.0), 10)
		_style_nodes["player"].append(bun_tie)

	# Novice: messy hair tuft
	if head:
		var tuft := _add_bone_box(head, Vector3(0.0, 0.17, 0.02), Vector3(0.08, 0.055, 0.10), _hair_mat, Vector3(-18.0, 0.0, 0.0))
		_style_nodes["novice"].append(tuft)

	# Guard: heavy iron shoulder pauldrons
	for cl in [cl_l, cl_r]:
		if cl:
			var pad := _add_bone_box(cl, Vector3(0.0, 0.11, 0.0), Vector3(0.14, 0.075, 0.15), _wrap_mat)
			_style_nodes["guard"].append(pad)
			var trim := _add_bone_box(cl, Vector3(0.0, 0.148, 0.0), Vector3(0.145, 0.02, 0.155), _marker_mat)
			_style_nodes["guard"].append(trim)

	# Iron Master: broad crimson haori shoulder mantle + jaw mask
	if head:
		var mask := _add_bone_box(head, Vector3(0.0, -0.015, 0.078), Vector3(0.135, 0.068, 0.085), _wrap_mat)
		_style_nodes["master"].append(mask)
	if neck:
		var mantle := _add_bone_box(neck, Vector3(0.0, 0.06, -0.01), Vector3(0.42, 0.11, 0.24), _garment_mat)
		_style_nodes["master"].append(mantle)
		var m_trim := _add_bone_box(neck, Vector3(0.0, 0.112, -0.01), Vector3(0.43, 0.024, 0.25), _marker_mat)
		_style_nodes["master"].append(m_trim)

	# Shadow Dancer: wide conical bamboo straw hat (kasa) + neck scarf
	if head:
		var kasa := _add_bone_cyl(head, Vector3(0.0, 0.165, 0.0), 0.045, 0.30, 0.125, _wrap_mat, Vector3.ONE, Vector3.ZERO, 16)
		_style_nodes["shadow"].append(kasa)
		var kasa_rim := _add_bone_cyl(head, Vector3(0.0, 0.105, 0.0), 0.305, 0.312, 0.018, _marker_mat, Vector3.ONE, Vector3.ZERO, 16)
		_style_nodes["shadow"].append(kasa_rim)
	if neck:
		var scarf := _add_bone_cyl(neck, Vector3(0.0, 0.07, 0.0), 0.12, 0.13, 0.09, _marker_mat, Vector3(1.1, 1.0, 1.1))
		_style_nodes["shadow"].append(scarf)
		var scarf_tail := _add_bone_box(neck, Vector3(0.0, -0.06, -0.17), Vector3(0.09, 0.34, 0.02), _marker_mat, Vector3(26.0, 0.0, 0.0))
		_style_nodes["shadow"].append(scarf_tail)

	# Grand Champion: gilded horned crown + wide obsidian-gold pauldrons
	if head:
		var crown := _add_bone_cyl(head, Vector3(0.0, 0.165, 0.0), 0.138, 0.118, 0.065, _marker_mat, Vector3.ONE, Vector3.ZERO, 8)
		_style_nodes["champion"].append(crown)
		for side: float in [-1.0, 1.0]:
			var horn := _add_bone_box(head, Vector3(0.128 * side, 0.245, 0.02), Vector3(0.032, 0.15, 0.032),
				_marker_mat, Vector3(-12.0, 0.0, -30.0 * side))
			_style_nodes["champion"].append(horn)
	if torso:
		var robe_back := _add_bone_box(torso, Vector3(0.0, -0.04, -0.165), Vector3(0.32, 0.42, 0.03), _wrap_mat, Vector3(6.0, 0.0, 0.0))
		_style_nodes["champion"].append(robe_back)
	for cl in [cl_l, cl_r]:
		if cl:
			var gpad := _add_bone_box(cl, Vector3(0.0, 0.115, 0.0), Vector3(0.16, 0.085, 0.17), _wrap_mat)
			_style_nodes["champion"].append(gpad)
			var gtrim := _add_bone_box(cl, Vector3(0.0, 0.16, 0.0), Vector3(0.165, 0.025, 0.175), _marker_mat)
			_style_nodes["champion"].append(gtrim)


func _set_style(style_name: String) -> void:
	for k in _style_nodes:
		var vis: bool = (str(k) == style_name)
		for node in _style_nodes[k]:
			(node as MeshInstance3D).visible = vis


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
	if _body_mat:
		_body_mat.albedo_color = visual.get("skin", Color("d8a986") if _is_player else Color("cfa07e"))
	if _garment_mat and visual.has("body"):
		_garment_mat.albedo_color = visual["body"]
	if _pants_mat and visual.has("pants"):
		_pants_mat.albedo_color = visual["pants"]
	if _joint_mat and visual.has("pants"):
		_joint_mat.albedo_color = visual["pants"]
	var accent_col: Variant = visual.get("accent", visual.get("joint", null))
	if accent_col != null:
		if _marker_mat:
			_marker_mat.albedo_color = accent_col
		if not visual.has("pants") and _joint_mat:
			_joint_mat.albedo_color = accent_col
	if _wrap_mat:
		_wrap_mat.albedo_color = visual.get("wrap", Color("2b2b33"))
	if _hair_mat:
		_hair_mat.albedo_color = visual.get("hair", Color("1d1a1f"))
	_set_style(str(visual.get("style", "player" if _is_player else "novice")))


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


func play_blended(clip: String, blend_sec: float = 0.12, speed: float = 1.0) -> void:
	if not anim_player or not anim_player.has_animation(clip):
		return
	_blend_mode = true
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	if _current_clip != clip:
		_current_clip = clip
		anim_player.play(clip, blend_sec, speed)
	else:
		anim_player.speed_scale = speed


func set_anim_speed(speed: float) -> void:
	if anim_player and _blend_mode:
		anim_player.speed_scale = speed


func apply_stance_visual(st: String) -> void:
	stance_name = st
	if not rig_root:
		return
	match st:
		"SOUTHPAW":
			rig_root.rotation.y = PI + 0.24
			rig_root.rotation.z = 0.0
		"CROUCH":
			rig_root.rotation.y = PI + 0.08
			rig_root.rotation.z = 0.0
		"OFF-BALANCE":
			rig_root.rotation.y = PI - 0.18
			rig_root.rotation.z = -0.09
		_:
			rig_root.rotation.y = PI
			rig_root.rotation.z = 0.0


func _seek_clip(clip: String, time_sec: float) -> void:
	if not anim_player or not anim_player.has_animation(clip):
		return
	if _blend_mode:
		_blend_mode = false
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var anim := anim_player.get_animation(clip)
	var clamped := clampf(time_sec, 0.0, maxf(anim.length - 0.001, 0.0))
	if _current_clip != clip:
		_current_clip = clip
		anim_player.play(clip)
	anim_player.seek(clamped, true)
	anim_player.advance(0.0)


func apply_support_visual(support: String, move_name: String = "", kinetic_pitch: float = 0.0, kinetic_drop: float = 0.0) -> void:
	if not rig_root:
		return
	var m := MoveCatalog.get_move(move_name)
	var mod: Dictionary = m.get("posture_mod", {})
	var drop_y := float(mod.get("drop_y", 0.0))
	var b_shift: Vector3 = mod.get("body_shift", Vector3.ZERO)
	var h_shift: Vector3 = mod.get("head_shift", Vector3.ZERO)
	var is_ground_clip := str(m.get("category", "")) == MoveCatalog.GROUND_CATEGORY
	if support in MoveCatalog.SUPPORT_GROUNDED or bool(mod.get("grounded", false)):
		# Mixamo_KnockedDown / KipUp / GetUp carry real pelvis vertical gravity; no stiff plank rotation!
		rig_root.position = visual_offset
		rig_root.rotation.x = 0.0 if (is_ground_clip or _current_clip in ["Mixamo_KnockedDown", "Mixamo_KipUp", "Mixamo_GetUp", "Death01"]) else -0.18
		rig_root.rotation.z = 0.0
	else:
		if support == "CROUCHED" and drop_y < 0.25:
			drop_y = 0.22
		rig_root.position = visual_offset + Vector3(b_shift.x * 0.45, -drop_y * 0.28 - kinetic_drop, b_shift.z * 0.45)
		rig_root.rotation.x = clampf(h_shift.z * 0.72 + kinetic_pitch, -0.32, 0.36)
		rig_root.rotation.z = clampf(-h_shift.x * 0.85, -0.42, 0.42)


func pose(move: String, posture: String, tick: float, reaction: String, effective_c_tick: float = -1.0, support: String = "TWO_FEET") -> void:
	_hide_trails()
	if not anim_player:
		apply_support_visual(support, move if reaction == "" else "")
		return

	if reaction != last_reaction:
		last_reaction = reaction
		impact_tick = tick

	var cfg: Dictionary = _clip_cfg(move)
	var is_window := tick <= 1.0
	if is_window:
		if not cfg.is_empty():
			var windup_t: float = lerpf(0.0, float(cfg.windup), smoothstep(0.0, 0.72, tick))
			_seek_clip(str(cfg.clip), windup_t)
		elif support in MoveCatalog.SUPPORT_GROUNDED and anim_player.has_animation("Mixamo_KnockedDown"):
			_seek_clip("Mixamo_KnockedDown", 1.62 + 0.03 * sin(tick * PI))
		else:
			match posture:
				"Forward":
					_seek_clip("Punch_Cross", 0.56 + 0.04 * sin(tick * PI))
				"Off-Balance":
					_seek_clip("Idle_Shield_Break", 0.44 + 0.05 * sin(tick * PI))
				_:
					_seek_clip("Idle", tick * 1.1)
		apply_support_visual(support, move if reaction == "" else "")
		return

	# Execution phase (tick > 1.0)
	if reaction != "" and reaction in REACTION_MAP:
		var rcfg: Dictionary = REACTION_MAP[reaction]
		var r_frac := clampf((tick - impact_tick) / float(rcfg.ticks), 0.0, 1.0)
		var r_eased := 1.0 - pow(1.0 - r_frac, 2.2)
		_seek_clip(rcfg.clip, lerpf(rcfg.start, rcfg.end, r_eased))
		apply_support_visual(support, "")
		return

	if not cfg.is_empty():
		var c_tick: float = effective_c_tick if effective_c_tick > 1.0 else float(cfg.contact_tick)
		var anim_t := 0.0
		if move == Beat.HASTY and tick < 10.0:
			_seek_clip("Idle", tick * 0.03)
			apply_support_visual(support, move)
			return
		var is_strike := MoveCatalog.is_strike(move) or (move in Beat.STRIKES)
		var total_f := float(MoveCatalog.get_move(move).get("total", 45))
		var kinetic_pitch := 0.0
		var kinetic_drop := 0.0
		if tick <= c_tick:
			var raw_frac := clampf((tick - 1.0) / maxf(c_tick - 1.0, 1.0), 0.0, 1.0)
			var frac := MoveCatalog.strike_ease(raw_frac, false) if is_strike else raw_frac
			anim_t = lerpf(float(cfg.windup), float(cfg.contact), frac)
			if is_strike:
				if raw_frac <= 0.56:
					# Coiled anticipation dip + slight load-back
					var coil := sin((raw_frac / 0.56) * PI * 0.5)
					kinetic_drop = 0.08 * coil
					kinetic_pitch = -0.09 * coil
				else:
					# Accelerating forward hip/torso whip into strike!
					var snap := pow(clampf((raw_frac - 0.56) / 0.39, 0.0, 1.0), 1.85)
					kinetic_drop = lerpf(0.08, 0.015, snap)
					kinetic_pitch = lerpf(-0.09, 0.15, snap)
		else:
			var raw_frac := clampf((tick - c_tick) / maxf(total_f - c_tick, 1.0), 0.0, 1.0)
			var frac := MoveCatalog.strike_ease(raw_frac, true) if is_strike else raw_frac
			anim_t = lerpf(float(cfg.contact), float(cfg.end), frac)
			if is_strike:
				kinetic_pitch = lerpf(0.14, 0.0, clampf(raw_frac * 2.2, 0.0, 1.0))
		_seek_clip(str(cfg.clip), anim_t)
		apply_support_visual(support, move, kinetic_pitch, kinetic_drop)

		var trail_bone: String = str(cfg.get("trail", ""))
		if tick > 1.0 and reaction == "" and trail_bone != "" and trail_bone in _trail_bars:
			if tick >= c_tick - 4.0 and tick <= c_tick + 3.0:
				var bar: MeshInstance3D = _trail_bars[trail_bone]
				var tmat: StandardMaterial3D = _trail_mats[trail_bone]
				if bool(cfg.get("high", false)):
					tmat.albedo_color = Color(0.28, 0.92, 1.0, 1.0) if _is_player else Color(1.0, 0.36, 0.28, 1.0)
				else:
					tmat.albedo_color = Color(1.0, 0.80, 0.22, 1.0)
				bar.visible = true
		return

	if support in MoveCatalog.SUPPORT_GROUNDED and anim_player.has_animation("Mixamo_KnockedDown"):
		_seek_clip("Mixamo_KnockedDown", 1.65)
	else:
		_seek_clip("Idle", tick * 0.03)
	apply_support_visual(support, "")
