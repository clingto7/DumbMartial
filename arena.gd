extends Node3D

const Beat = preload("res://beat.gd")

var camera: Camera3D
var telegraph_node := Node3D.new()
var telegraph_mesh := MeshInstance3D.new()
var telegraph_mat := StandardMaterial3D.new()
var posture_rings: Array[MeshInstance3D] = []
var posture_mats: Array[StandardMaterial3D] = []
var impact_root := Node3D.new()
var impact_core := MeshInstance3D.new()
var impact_rays: Array[MeshInstance3D] = []
var impact_mat := StandardMaterial3D.new()
var impact_timer := 0.0
var impact_duration := 0.20


func block(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	node.mesh = box
	add_child(node)
	node.position = at
	if size.y < 0.02:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 30.0
	camera.position = Vector3(0.0, 2.35, 6.4)
	camera.look_at(Vector3(0.0, 0.98, 0.0))

	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("0f1522")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("bfd5ff")
	world.environment.ambient_light_energy = 0.55
	add_child(world)

	var key_light := DirectionalLight3D.new()
	add_child(key_light)
	key_light.rotation_degrees = Vector3(-52, -32, 0)
	key_light.shadow_enabled = true
	key_light.light_energy = 1.4

	var rim_light := DirectionalLight3D.new()
	add_child(rim_light)
	rim_light.rotation_degrees = Vector3(-28, 155, 0)
	rim_light.shadow_enabled = false
	rim_light.light_color = Color("a6d8ff")
	rim_light.light_energy = 0.62

	# Enclosed 2.5D Arena floor, depth grid & corner boundaries
	block(Vector3(0, -0.18, 0), Vector3(10.6, 0.35, 5.4), Color("28354b"))
	for i in range(-10, 11):
		block(Vector3(i * 0.5, 0, 0), Vector3(0.014, 0.008, 4.8), Color("465773"))
	for i in range(-4, 5):
		block(Vector3(0, 0, i * 0.5), Vector3(10, 0.008, 0.014), Color("465773"))
	for side in [-1, 1]:
		var accent := Color("45dace") if side < 0 else Color("ff785a")
		block(Vector3(5.15 * side, 0.12, 0), Vector3(0.27, 0.25, 5.4), accent)
		block(Vector3(0, 0.05, 2.55 * side), Vector3(10, 0.1, 0.23), Color("78859a"))
		block(Vector3(0.85 * side, 0.006, 0), Vector3(0.055, 0.01, 1.05), accent)
		for z in [-1, 1]:
			block(Vector3(5.12 * side, 0.29, 2.52 * z), Vector3(0.36, 0.59, 0.36), accent)
			block(Vector3(0, 0.006, 2.37 * z), Vector3(10, 0.01, 0.04), Color("e1e1cf"))
	for i in 64:
		var angle := TAU * i / 64.0
		var ring_seg := block(Vector3(sin(angle), 0.006, cos(angle)) * 1.6, Vector3(0.16, 0.01, 0.033), Color("9fb0c4"))
		ring_seg.rotation.y = angle

	_setup_telegraph_corridor()
	_setup_posture_rings()
	_setup_impact_burst()


func _setup_telegraph_corridor() -> void:
	add_child(telegraph_node)
	telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_mat.albedo_color = Color(1.0, 0.28, 0.24, 0.36)
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.012, 1.0)
	box.material = telegraph_mat
	telegraph_mesh.mesh = box
	telegraph_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	telegraph_node.add_child(telegraph_mesh)
	telegraph_node.visible = false


func _setup_posture_rings() -> void:
	for i in 2:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.25, 0.9, 0.85, 0.55) if i == 0 else Color(0.98, 0.42, 0.32, 0.55)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.40
		ring.outer_radius = 0.49
		ring.rings = 24
		ring.ring_segments = 6
		ring.material = mat
		var node := MeshInstance3D.new()
		node.mesh = ring
		node.scale = Vector3(1.0, 0.15, 1.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		posture_rings.append(node)
		posture_mats.append(mat)


func _setup_impact_burst() -> void:
	add_child(impact_root)
	impact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	impact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	impact_mat.albedo_color = Color(1.0, 0.9, 0.35, 0.95)
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	sphere.material = impact_mat
	impact_core.mesh = sphere
	impact_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	impact_root.add_child(impact_core)

	for angle_deg in [0.0, 45.0, 90.0, 135.0]:
		var ray_mesh := BoxMesh.new()
		ray_mesh.size = Vector3(0.75, 0.045, 0.045)
		ray_mesh.material = impact_mat
		var ray := MeshInstance3D.new()
		ray.mesh = ray_mesh
		ray.rotation_degrees = Vector3(0, 0, angle_deg)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		impact_root.add_child(ray)
		impact_rays.append(ray)
	impact_root.visible = false


func set_telegraph(origin: Vector2, facing: Vector2, intent: String, active: bool) -> void:
	if not active or intent == "":
		telegraph_node.visible = false
		return
	telegraph_node.visible = true
	telegraph_node.position = Vector3(origin.x, 0.016, origin.y)
	telegraph_node.rotation.y = atan2(-facing.x, -facing.y)
	if intent in Beat.STRIKES:
		var s: Dictionary = Beat.STRIKES[intent]
		var reach: float = s.reach
		var w: float = s.width * 2.0
		telegraph_mesh.scale = Vector3(w, 1.0, reach)
		telegraph_mesh.position = Vector3(0.0, 0.0, -reach * 0.5)
		match intent:
			Beat.CROSS:
				telegraph_mat.albedo_color = Color(1.0, 0.14, 0.22, 0.48)
			Beat.HOOK:
				telegraph_mat.albedo_color = Color(1.0, 0.40, 0.12, 0.44)
			Beat.RUSH:
				telegraph_mat.albedo_color = Color(1.0, 0.68, 0.18, 0.42)
			Beat.SLIDE:
				telegraph_mat.albedo_color = Color(0.28, 0.85, 0.92, 0.40)
			Beat.SWEEP:
				telegraph_mat.albedo_color = Color(1.0, 0.52, 0.16, 0.40)
			_:
				telegraph_mat.albedo_color = Color(1.0, 0.25, 0.20, 0.42)
	elif intent == Beat.STEP:
		telegraph_mesh.scale = Vector3(0.75, 1.0, 1.15)
		telegraph_mesh.position = Vector3(0.0, 0.0, -0.58)
		telegraph_mat.albedo_color = Color(0.95, 0.85, 0.25, 0.30)
	elif intent in ["Left", "Right", Beat.ROLL]:
		var dir := (-1.0 if origin.y >= 0.0 else 1.0) if intent == Beat.ROLL else (-1.0 if intent == "Left" else 1.0)
		telegraph_mesh.scale = Vector3(0.65 if intent == Beat.ROLL else 0.55, 1.0, 1.15 if intent == Beat.ROLL else 0.95)
		telegraph_mesh.position = Vector3(0.0, 0.0, dir * 0.55)
		telegraph_node.rotation.y = 0.0
		telegraph_mat.albedo_color = Color(0.26, 0.92, 0.88, 0.36)
	else:
		telegraph_mesh.scale = Vector3(0.95, 1.0, 0.95)
		telegraph_mesh.position = Vector3.ZERO
		telegraph_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.30)


func set_postures(units: Array) -> void:
	for i in 2:
		var u: Dictionary = units[i]
		posture_rings[i].position = Vector3(u.pos.x, 0.015, u.pos.y)
		var base := Color(0.22, 0.86, 0.80, 0.52) if i == 0 else Color(0.94, 0.40, 0.30, 0.52)
		match u.posture:
			"Forward":
				posture_mats[i].albedo_color = Color(1.0, 0.68, 0.20, 0.78)
				posture_rings[i].scale = Vector3(1.12, 0.18, 1.12)
			"Off-Balance":
				posture_mats[i].albedo_color = Color(1.0, 0.20, 0.32, 0.92)
				posture_rings[i].scale = Vector3(1.26, 0.24, 1.26)
			_:
				posture_mats[i].albedo_color = base
				posture_rings[i].scale = Vector3(1.0, 0.15, 1.0)


func trigger_impact(at: Vector3, tier: String) -> void:
	impact_root.visible = true
	impact_root.position = at
	impact_root.rotation.z = randf_range(-0.4, 0.4)
	impact_duration = 0.22 if tier == "Guard Break" else 0.16
	impact_timer = impact_duration
	match tier:
		"Guard Break":
			impact_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.98)
		"Parried Off-Balance":
			impact_mat.albedo_color = Color(0.45, 0.90, 1.0, 0.95)
		"Clean Hit":
			impact_mat.albedo_color = Color(1.0, 0.94, 0.65, 0.95)
		_:
			impact_mat.albedo_color = Color(0.95, 0.95, 0.95, 0.82)


func step_vfx(delta: float) -> void:
	if impact_timer <= 0.0:
		impact_root.visible = false
		return
	impact_timer = maxf(0.0, impact_timer - delta)
	var t := 1.0 - impact_timer / maxf(impact_duration, 0.001)
	var s := lerpf(0.55, 1.85, t)
	impact_root.scale = Vector3.ONE * s
	impact_mat.albedo_color.a = clampf(1.0 - t, 0.0, 1.0)


func frame_fighters(p0: Vector3, p1: Vector3, deciding: bool, shake: float, delta: float) -> void:
	var mid := (p0 + p1) * 0.5
	var sep := p0.distance_to(p1)
	var dist := clampf(sep * 1.45 + 3.6, 5.2, 8.0)
	var target_fov := 27.5 if deciding else 30.5
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 8.0, 0.0, 1.0))

	var target_pos := Vector3(
		clampf(mid.x, -2.8, 2.8),
		lerpf(2.05, 2.55, clampf((dist - 5.2) / 2.8, 0.0, 1.0)),
		clampf(mid.z, -1.2, 1.2) + dist
	)
	var look_target := Vector3(clampf(mid.x, -2.8, 2.8), 0.96, clampf(mid.z, -1.2, 1.2))
	var smooth := clampf(delta * 10.0, 0.0, 1.0)
	var base_pos := camera.position.lerp(target_pos, smooth)
	if shake > 0.001:
		base_pos += Vector3(randf_range(-shake, shake), randf_range(-shake, shake) * 0.8, 0.0)
	camera.position = base_pos
	camera.look_at(look_target)
