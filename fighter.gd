extends Node3D

const Beat = preload("res://beat.gd")
const RIG_SCENE := preload("res://assets/characters/fighter_rig.glb")

const CLIP_MAP := {
	Beat.JAB: {"clip": "Punch_Jab", "windup": 0.11, "contact": 0.24, "end": 0.833, "contact_tick": 18.0},
	Beat.SWEEP: {"clip": "Low_Sweep", "windup": 0.42, "contact": 0.75, "end": 1.250, "contact_tick": 26.0},
	Beat.GUARD: {"clip": "Idle_Shield", "windup": 0.18, "contact": 0.90, "end": 2.200, "contact_tick": 20.0},
	Beat.HASTY: {"clip": "Idle_Shield", "windup": 0.04, "contact": 0.45, "end": 1.350, "contact_tick": 20.0},
	Beat.STEP: {"clip": "Jog_Fwd", "windup": 0.18, "contact": 0.46, "end": 0.917, "contact_tick": 14.0},
	"Left": {"clip": "Sidestep_Left", "windup": 0.34, "contact": 0.68, "end": 1.167, "contact_tick": 16.0},
	"Right": {"clip": "Sidestep_Right", "windup": 0.34, "contact": 0.68, "end": 1.167, "contact_tick": 16.0},
	Beat.CROSS: {"clip": "Punch_Cross", "windup": 0.14, "contact": 0.375, "end": 1.000, "contact_tick": 22.0},
	Beat.HOOK: {"clip": "Melee_Hook", "windup": 0.14, "contact": 0.286, "end": 0.458, "contact_tick": 21.0},
	Beat.RUSH: {"clip": "Shield_Dash", "windup": 0.22, "contact": 0.56, "end": 1.083, "contact_tick": 20.0},
	Beat.SLIDE: {"clip": "Slide_Start", "windup": 0.18, "contact": 0.48, "end": 0.833, "contact_tick": 24.0},
	Beat.ROLL: {"clip": "Roll", "windup": 0.18, "contact": 0.72, "end": 1.458, "contact_tick": 18.0},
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


func setup(player: bool) -> void:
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

	var body_color := Color("dce4ea") if player else Color("d6c4ba")
	var joint_color := Color("1dbdb0") if player else Color("e0533c")
	_apply_studio_materials(body_color, joint_color)
	_attach_team_markers(joint_color)
	pose("", "Stable", 0.0, "")


func _apply_studio_materials(body_color: Color, joint_color: Color) -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = body_color
	body_mat.roughness = 0.68
	body_mat.metallic = 0.06

	var joint_mat := StandardMaterial3D.new()
	joint_mat.albedo_color = joint_color
	joint_mat.roughness = 0.55
	joint_mat.metallic = 0.12

	for mesh_node in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh_node as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() >= 1:
			mi.set_surface_override_material(0, body_mat)
		if mi.mesh and mi.mesh.get_surface_count() >= 2:
			mi.set_surface_override_material(1, joint_mat)


func _attach_team_markers(accent: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.roughness = 0.45

	if skeleton.find_bone("Head") >= 0:
		var head_attach := BoneAttachment3D.new()
		head_attach.bone_name = "Head"
		skeleton.add_child(head_attach)
		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.108
		cyl.bottom_radius = 0.108
		cyl.height = 0.036
		cyl.material = mat
		band.mesh = cyl
		band.position = Vector3(0, 0.08, 0.01)
		head_attach.add_child(band)

	if skeleton.find_bone("pelvis") >= 0:
		var waist_attach := BoneAttachment3D.new()
		waist_attach.bone_name = "pelvis"
		skeleton.add_child(waist_attach)
		var sash := MeshInstance3D.new()
		var belt := CylinderMesh.new()
		belt.top_radius = 0.155
		belt.bottom_radius = 0.155
		belt.height = 0.055
		belt.material = mat
		sash.mesh = belt
		sash.position = Vector3(0, 0.06, 0)
		sash.scale = Vector3(1.12, 1.0, 0.86)
		waist_attach.add_child(sash)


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
		if tick <= c_tick:
			var frac := clampf((tick - 1.0) / maxf(c_tick - 1.0, 1.0), 0.0, 1.0)
			anim_t = lerpf(cfg.windup, cfg.contact, frac)
		else:
			var frac := clampf((tick - c_tick) / maxf(45.0 - c_tick, 1.0), 0.0, 1.0)
			anim_t = lerpf(cfg.contact, cfg.end, frac)
		_seek_clip(cfg.clip, anim_t)
		return

	_seek_clip("Idle", tick * 0.03)
