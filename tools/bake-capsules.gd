extends SceneTree
## Headless 3D bone-capsule baker for DumbMartial.
## Samples every animation clip in assets/characters/fighter_rig.glb on the real 65-bone Skeleton3D
## into root-relative 3D anatomical capsules (7 hurtboxes + 8 limb hitbox segments) in fighter facing space (-Z forward).
##
## Run: /opt/homebrew/bin/godot --headless --path . --script tools/bake-capsules.gd

const RIG_PATH := "res://assets/characters/fighter_rig.glb"
const OUT_PATH := "res://assets/moves/capsules.json"
const SAMPLES := 21  # u = 0.0, 0.05, ..., 1.0 (interpolated smoothly at 60Hz in capsule_solver.gd)

# [zone_name, bone_a, bone_b, radius_m, tip_extend_m]
const HURTBOX_SPEC := [
	["head", "neck_01", "Head", 0.165, 0.14],
	["torso_upper", "spine_02", "spine_03", 0.205, 0.06],
	["torso_lower", "pelvis", "spine_02", 0.195, 0.0],
	["arm_l", "lowerarm_l", "hand_l", 0.100, 0.04],
	["arm_r", "lowerarm_r", "hand_r", 0.100, 0.04],
	["leg_l", "thigh_l", "foot_l", 0.125, 0.0],
	["leg_r", "thigh_r", "foot_r", 0.125, 0.0],
]

const HITBOX_SPEC := [
	["hand_l", "lowerarm_l", "hand_l", 0.135, 0.12],
	["hand_r", "lowerarm_r", "hand_r", 0.135, 0.12],
	["elbow_l", "upperarm_l", "lowerarm_l", 0.120, 0.05],
	["elbow_r", "upperarm_r", "lowerarm_r", 0.120, 0.05],
	["foot_l", "calf_l", "foot_l", 0.140, 0.12],
	["foot_r", "calf_r", "foot_r", 0.140, 0.12],
	["knee_l", "thigh_l", "calf_l", 0.125, 0.05],
	["knee_r", "thigh_r", "calf_r", 0.125, 0.05],
]


func _r3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


func _rel_transform(ancestor: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _sample_seg(sk: Skeleton3D, sk_to_host: Transform3D, spec: Array) -> Array:
	var b0 := sk.find_bone(str(spec[1]))
	var b1 := sk.find_bone(str(spec[2]))
	var p0 := Vector3(0.0, 1.0, 0.0)
	var p1 := Vector3(0.0, 1.1, 0.0)
	if b0 >= 0:
		p0 = sk_to_host * sk.get_bone_global_pose(b0).origin
	if b1 >= 0:
		p1 = sk_to_host * sk.get_bone_global_pose(b1).origin
	var ext: float = float(spec[4])
	if ext > 0.0001:
		var d := p1 - p0
		if d.length_squared() > 0.00001:
			p1 += d.normalized() * ext
		else:
			p1.y += ext
	return [_r3(p0), _r3(p1), float(spec[3])]


var _host: Node3D
var _baked := false


func _initialize() -> void:
	_host = Node3D.new()
	root.add_child(_host)
	var rig_root := Node3D.new()
	# Exact same PI Y-rotation as fighter.gd so baked coordinates are in fighter space (-Z faces opponent!)
	rig_root.rotation.y = PI
	_host.add_child(rig_root)

	var scene: PackedScene = load(RIG_PATH)
	var rig: Node3D = scene.instantiate()
	rig_root.add_child(rig)


func _process(_delta: float) -> bool:
	if _baked:
		return true
	_baked = true
	var players := _host.find_children("*", "AnimationPlayer", true, false)
	var skeletons := _host.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty():
		push_error("fighter_rig.glb missing AnimationPlayer or Skeleton3D")
		quit(1)
		return true

	var anim_player: AnimationPlayer = players[0]
	var skeleton: Skeleton3D = skeletons[0]
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var anim_list := anim_player.get_animation_list()
	var clips_out := {}
	var sk_to_host := _rel_transform(_host, skeleton)

	for clip_name in anim_list:
		var anim := anim_player.get_animation(clip_name)
		var length := maxf(anim.length, 0.001)
		anim_player.play(clip_name)
		var frames := []
		for s in SAMPLES:
			var u := float(s) / float(SAMPLES - 1)
			var t := clampf(u * length, 0.0, maxf(length - 0.001, 0.0))
			anim_player.seek(t, true)
			anim_player.advance(0.0)
			skeleton.force_update_all_bone_transforms()

			var hurt := {}
			for sp in HURTBOX_SPEC:
				hurt[str(sp[0])] = _sample_seg(skeleton, sk_to_host, sp)
			var hit := {}
			for sp in HITBOX_SPEC:
				hit[str(sp[0])] = _sample_seg(skeleton, sk_to_host, sp)
			frames.append({"hurt": hurt, "hit": hit})
		clips_out[str(clip_name)] = {
			"length": snappedf(length, 0.001),
			"samples": SAMPLES,
			"frames": frames,
		}

	var payload := {
		"version": 1,
		"samples": SAMPLES,
		"clips": clips_out,
	}
	var out_file := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if not out_file:
		push_error("Failed to open output: " + OUT_PATH)
		quit(1)
		return true
	out_file.store_string(JSON.stringify(payload))
	out_file.close()
	print("BAKED CAPSULES: ", clips_out.size(), " clips -> ", OUT_PATH)
	quit(0)
	return true
