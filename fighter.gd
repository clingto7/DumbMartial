extends Node3D

const Beat = preload("res://beat.gd")

var body := Node3D.new()
var chest := Node3D.new()
var head_pivot: Node3D
var arms := []
var legs := []
var last_reaction := ""
var impact_tick := 0.0
var visual_offset := Vector3.ZERO

var clay := Color("d9d2c5")
var joint_dark := Color("262d3b")
var wrap_color := Color("22d9c8")


func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = at
	return joint


func _mesh(parent: Node3D, at: Vector3, mesh: Mesh, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mat.metallic = 0.05
	mesh.material = mat
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	node.rotation_degrees = rot_deg
	node.scale = scale_vec
	return node


func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 14
	cap.rings = 4
	return _mesh(parent, at, cap, color, rot_deg, scale_vec)


func _sphere(parent: Node3D, at: Vector3, radius: float, color: Color,
		scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 14
	sph.rings = 8
	return _mesh(parent, at, sph, color, Vector3.ZERO, scale_vec)


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 14
	return _mesh(parent, at, cyl, color, rot_deg, scale_vec)


func setup(player: bool) -> void:
	clay = Color("dbd4c8") if player else Color("c9b9ae")
	wrap_color = Color("22d9c8") if player else Color("f05a42")
	add_child(body)
	body.add_child(chest)
	body.position.y = 0.86

	# Pelvis & waist belt
	_capsule(body, Vector3(0, 0.0, 0), 0.125, 0.26, joint_dark, Vector3(0, 0, 90), Vector3(0.85, 1.0, 0.82))
	_cylinder(chest, Vector3(0, 0.08, 0), 0.132, 0.065, wrap_color, Vector3.ZERO, Vector3(1.12, 1.0, 0.84))

	# Abdomen, ribcage & shoulders
	_capsule(chest, Vector3(0, 0.18, 0), 0.112, 0.28, clay, Vector3.ZERO, Vector3(1.06, 1.0, 0.78))
	_capsule(chest, Vector3(0, 0.36, 0), 0.142, 0.34, clay, Vector3.ZERO, Vector3(1.18, 1.0, 0.78))
	_capsule(chest, Vector3(0, 0.48, 0), 0.065, 0.44, clay, Vector3(0, 0, 90))

	# Neck & sculpted head with forward-facing brow wrap
	head_pivot = pivot(chest, Vector3(0, 0.56, -0.01))
	_capsule(head_pivot, Vector3(0, 0.03, 0), 0.048, 0.14, clay)
	_sphere(head_pivot, Vector3(0, 0.17, -0.01), 0.112, clay, Vector3(0.86, 1.08, 0.96))
	_sphere(head_pivot, Vector3(0, 0.10, -0.045), 0.065, clay, Vector3(0.9, 0.85, 1.05))
	_cylinder(head_pivot, Vector3(0, 0.205, -0.015), 0.102, 0.038, wrap_color, Vector3(8, 0, 0), Vector3(0.92, 1.0, 1.02))
	_capsule(head_pivot, Vector3(0, 0.17, -0.102), 0.022, 0.11, joint_dark, Vector3(0, 0, 90))

	for side in [-1, 1]:
		# Arm hierarchy: shoulder -> elbow -> wrist/fist
		var arm := pivot(chest, Vector3(side * 0.225, 0.47, 0))
		_sphere(arm, Vector3.ZERO, 0.062, joint_dark)
		_capsule(arm, Vector3(0, -0.15, 0), 0.052, 0.30, clay)

		var elbow := pivot(arm, Vector3(0, -0.31, 0))
		_sphere(elbow, Vector3.ZERO, 0.048, joint_dark)
		_capsule(elbow, Vector3(0, -0.135, 0), 0.043, 0.28, clay)
		_cylinder(elbow, Vector3(0, -0.22, 0), 0.047, 0.075, wrap_color)

		var hand := pivot(elbow, Vector3(0, -0.295, 0))
		_sphere(hand, Vector3(0, -0.02, -0.01), 0.054, wrap_color, Vector3(0.88, 1.05, 1.18))
		arms.append([arm, elbow, hand])

		# Leg hierarchy: hip -> knee -> ankle/foot
		var leg := pivot(body, Vector3(side * 0.105, -0.04, 0))
		_sphere(leg, Vector3.ZERO, 0.066, joint_dark)
		_capsule(leg, Vector3(0, -0.21, 0), 0.070, 0.42, clay, Vector3.ZERO, Vector3(0.96, 1.0, 1.04))

		var knee := pivot(leg, Vector3(0, -0.43, 0))
		_sphere(knee, Vector3.ZERO, 0.052, joint_dark)
		_capsule(knee, Vector3(0, -0.195, 0), 0.052, 0.39, clay)
		_cylinder(knee, Vector3(0, -0.33, 0), 0.046, 0.065, wrap_color)

		var foot := pivot(knee, Vector3(0, -0.40, 0))
		_capsule(foot, Vector3(0, -0.02, -0.06), 0.044, 0.22, joint_dark, Vector3(90, 0, 0), Vector3(1.15, 1.0, 0.75))
		legs.append([leg, knee, foot])

	pose("", "Stable", 0.0, "")


# Arm keys are shoulder pitch, elbow flexion, and outward flare in radians.
func pose(move: String, posture: String, tick: float, reaction: String) -> void:
	var forward := 1.0 if posture == "Forward" else 0.0
	var unstable := 1.0 if posture == "Off-Balance" else 0.0

	var hip := Vector3(0.09 * unstable, 0.84 - 0.10 * unstable - 0.03 * forward, -0.11 * forward)
	var tilt := Vector3(-0.14 - 0.24 * forward + 0.30 * unstable, 0.18 - 0.12 * unstable, 0.34 * unstable)
	var head_rot := Vector3(0.08 + 0.14 * forward - 0.24 * unstable, -0.15, -0.22 * unstable)
	var rear := Vector3(0.62, 2.15, -0.18)
	var lead := Vector3(1.02, 1.82, 0.16)

	var is_telegraph := tick <= 1.0 and move != ""
	var tele := smoothstep(0.0, 0.52, tick) if is_telegraph else 0.0
	var load := tele if is_telegraph else (1.0 - smoothstep(6, 14, tick))
	var settle := tele if is_telegraph else (1.0 - smoothstep(29, 44, tick))

	var kick := 0.0
	var arc := 0.0
	var stride := 0.0
	var lift := 0.0
	var side := 0.0

	match move:
		Beat.JAB:
			var jab := 0.0 if is_telegraph else smoothstep(10, 17, tick) * (1.0 - smoothstep(21, 33, tick))
			tilt.y -= 0.58 * load
			hip.y -= 0.05 * load
			rear = rear.lerp(Vector3(1.15, 1.85, -0.24), load)
			lead = lead.lerp(Vector3(-0.18, 2.22, 0.38), load)
			hip = hip.lerp(Vector3(0.0, 0.72, -0.48), jab)
			tilt = tilt.lerp(Vector3(-0.42, 0.56, -0.08), jab)
			head_rot = head_rot.lerp(Vector3(0.18, -0.45, 0.05), jab)
			lead = lead.lerp(Vector3(1.86, 0.08, 0.02), jab)
			rear = rear.lerp(Vector3(1.05, 2.32, -0.26), jab)
			stride = 0.42 * jab
		Beat.SWEEP:
			var coil := tele if is_telegraph else (1.0 - smoothstep(12, 22, tick))
			kick = 0.0 if is_telegraph else smoothstep(14, 26, tick) * (1.0 - smoothstep(28, 41, tick))
			arc = 0.72 * cos(PI * smoothstep(16, 37, tick)) * kick
			hip = hip.lerp(Vector3(-0.10, 0.60, 0.08), coil)
			hip = hip.lerp(Vector3(-0.06, 0.52, -0.42), kick)
			tilt = tilt.lerp(Vector3(-0.46, -0.58, -0.24), coil)
			tilt = tilt.lerp(Vector3(0.32, 0.68, 0.48), kick)
			rear = rear.lerp(Vector3(0.55, 1.85, -0.68), settle)
			lead = lead.lerp(Vector3(0.24, 0.42, 1.24), settle)
			lift = 0.25 * coil
		Beat.GUARD, Beat.HASTY:
			var guard := settle
			if move == Beat.HASTY and not is_telegraph:
				guard *= smoothstep(1, 13, tick) * 0.82
			rear = rear.lerp(Vector3(0.86, 2.42, 0.28), guard)
			lead = lead.lerp(Vector3(0.90, 2.42, -0.28), guard)
			hip.y -= 0.11 * guard
			tilt.x -= 0.18 * guard
			tilt.y *= 1.0 - guard
			head_rot.x += 0.24 * guard
		Beat.STEP:
			lift = 0.35 * tele if is_telegraph else (1.0 - smoothstep(4, 13, tick))
			stride = 0.28 * (tele if is_telegraph else smoothstep(2, 11, tick) * settle)
			tilt.x -= 0.36 * settle
			hip.y -= 0.08 * settle
			rear = rear.lerp(Vector3(1.38, 1.45, -0.15), settle)
			lead = lead.lerp(Vector3(0.25, 1.85, 0.25), settle)
		"Left", "Right":
			var dir := -1.0 if move == "Left" else 1.0
			side = dir * (tele * 0.55 if is_telegraph else (1.0 - smoothstep(10, 25, tick)))
			tilt.z -= 0.44 * side
			hip.x += side * 0.15
			hip.y -= 0.12 * absf(side)
			if side < 0.0:
				rear = rear.lerp(Vector3(0.74, 0.65, -1.18), -side)
			else:
				lead = lead.lerp(Vector3(0.74, 0.65, 1.18), side)

	if tick <= 1.0:
		var breath := sin(PI * tick)
		hip.y -= 0.025 * breath
		lead.x -= 0.09 * breath
		rear.y += 0.08 * breath

	if reaction != last_reaction:
		last_reaction = reaction
		impact_tick = tick
	var recoil := (1.0 - smoothstep(1, 15, tick - impact_tick)) * (1.0 - smoothstep(38, 45, tick))
	if reaction == "Parried Off-Balance":
		tilt += Vector3(-0.42, 0.52, -0.48) * recoil
		head_rot += Vector3(-0.22, -0.35, -0.3) * recoil
		lead.z += 1.15 * recoil
	elif reaction != "":
		var force := recoil * float({"Guard Break": 1.15, "Clean Hit": 0.78}.get(reaction, 0.32))
		tilt += Vector3(0.86, -0.38, 0.24) * force
		head_rot += Vector3(-0.55, 0.22, 0.18) * force
		hip.z += 0.18 * force
		rear.z -= 1.05 * force
		lead.z += 1.05 * force

	body.position = hip + visual_offset
	chest.rotation = tilt
	head_pivot.rotation = head_rot

	for i in 2:
		var key := rear if i == 0 else lead
		arms[i][0].rotation = Vector3(key.x, -0.14 if i == 1 else 0.14, key.z)
		arms[i][1].rotation.x = key.y
		var sign_x := float(2 * i - 1)
		var ankle := Vector3(0.18 * sign_x, 0.05, -0.26 * sign_x)
		ankle.x += side * 0.22
		ankle.z -= stride
		if unstable > 0.5:
			ankle += Vector3(0.08 * sign_x, 0.0, 0.12 * sign_x)
		if i == 1:
			ankle += Vector3(0, 0.28, -0.18) * lift
			ankle = ankle.lerp(Vector3(0.08 + arc, 0.14, -1.16), kick)
		_place_leg(i, ankle, kick if i == 1 else 0.0)


# Solve the knee in a forward-facing plane to keep planted feet on the floor.
func _place_leg(i: int, ankle: Vector3, kick: float) -> void:
	var thigh: Node3D = legs[i][0]
	var shin: Node3D = legs[i][1]
	var foot: Node3D = legs[i][2]
	var delta := ankle - body.position - thigh.position
	var length := clampf(delta.length(), 0.08, 0.82)
	var axis := delta.normalized()
	var along := (0.43 * 0.43 - 0.40 * 0.40 + length * length) / (2.0 * length)
	var bend := Vector3.FORWARD.slide(axis).normalized()
	if bend == Vector3.ZERO:
		bend = Vector3.FORWARD
	var knee := axis * along + bend * sqrt(maxf(0.0, 0.43 * 0.43 - along * along))
	thigh.quaternion = Quaternion(Vector3.DOWN, knee.normalized())
	shin.basis = thigh.basis.inverse() * Basis(Quaternion(Vector3.DOWN, (axis * length - knee).normalized()))
	foot.basis = (thigh.basis * shin.basis).inverse() * Basis(Vector3.RIGHT, -0.25 * kick)
	foot.position = Vector3.DOWN * 0.40
