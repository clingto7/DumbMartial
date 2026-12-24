extends SkeletonModifier3D
## Procedural directional hit-reaction layer executed after AnimationPlayer poses.
## Applies spring-damped rotational impulses to spine/neck/head along the real impact vector.

var _spine_idx := -1
var _chest_idx := -1
var _head_idx := -1

var _torso_offset := Quaternion.IDENTITY
var _head_offset := Quaternion.IDENTITY
var _recoil_decay := 11.0
var paused := false


func setup_bones() -> void:
	var sk := get_skeleton()
	if not sk:
		return
	_spine_idx = sk.find_bone("spine_02")
	_chest_idx = sk.find_bone("spine_03")
	_head_idx = sk.find_bone("Head")


func apply_impulse(world_dir: Vector3, strength: float, high_hit: bool = true) -> void:
	var sk := get_skeleton()
	if not sk:
		return
	if _spine_idx < 0:
		setup_bones()
	var local_dir := sk.global_transform.basis.inverse() * world_dir
	local_dir.y = 0.0
	if local_dir.length_squared() <= 0.0001:
		local_dir = Vector3.BACK
	else:
		local_dir = local_dir.normalized()

	var axis := Vector3.UP.cross(local_dir)
	if axis.length_squared() <= 0.0001:
		axis = Vector3.RIGHT
	else:
		axis = axis.normalized()

	var torso_ang := clampf(strength * (0.28 if high_hit else 0.42), 0.05, 0.55)
	var head_ang := clampf(strength * (0.52 if high_hit else 0.24), 0.08, 0.72)
	_torso_offset = (Quaternion(axis, torso_ang) * _torso_offset).normalized()
	_head_offset = (Quaternion(axis, head_ang) * _head_offset).normalized()


func reset_impulses() -> void:
	_torso_offset = Quaternion.IDENTITY
	_head_offset = Quaternion.IDENTITY


func _apply_local_rot(sk: Skeleton3D, bone_idx: int, skel_rot: Quaternion) -> void:
	if bone_idx < 0:
		return
	var parent_idx := sk.get_bone_parent(bone_idx)
	var parent_basis := Basis.IDENTITY
	if parent_idx >= 0:
		parent_basis = sk.get_bone_global_pose(parent_idx).basis
	var local_axis := parent_basis.inverse() * skel_rot.get_axis()
	if local_axis.length_squared() <= 0.0001:
		return
	var local_delta := Quaternion(local_axis.normalized(), skel_rot.get_angle())
	var q: Quaternion = sk.get_bone_pose_rotation(bone_idx)
	sk.set_bone_pose_rotation(bone_idx, (local_delta * q).normalized())


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if not sk:
		return
	if _spine_idx < 0:
		setup_bones()

	if _torso_offset.angle_to(Quaternion.IDENTITY) < 0.002 and _head_offset.angle_to(Quaternion.IDENTITY) < 0.002:
		return

	_apply_local_rot(sk, _spine_idx, _torso_offset)
	_apply_local_rot(sk, _chest_idx, Quaternion.IDENTITY.slerp(_torso_offset, 0.55))
	_apply_local_rot(sk, _head_idx, _head_offset)

	if paused:
		return
	var decay := clampf(delta * _recoil_decay, 0.0, 1.0)
	_torso_offset = _torso_offset.slerp(Quaternion.IDENTITY, decay)
	_head_offset = _head_offset.slerp(Quaternion.IDENTITY, decay)
