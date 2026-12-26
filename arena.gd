extends Node3D

const Beat = preload("res://beat.gd")

var camera: Camera3D
var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var stage: Node3D
var telegraph_node := Node3D.new()
var telegraph_mesh := MeshInstance3D.new()
var telegraph_mat := StandardMaterial3D.new()
var preview_node := Node3D.new()
var preview_mesh := MeshInstance3D.new()
var preview_mat := StandardMaterial3D.new()
var ghost_root := Node3D.new()
var ghost_mat := StandardMaterial3D.new()
var posture_rings: Array[MeshInstance3D] = []
var posture_mats: Array[StandardMaterial3D] = []
var impact_root := Node3D.new()
var impact_core := MeshInstance3D.new()
var impact_rays: Array[MeshInstance3D] = []
var impact_mat := StandardMaterial3D.new()
var impact_timer := 0.0
var impact_duration := 0.20
var _threat_meshes: Array[ImmediateMesh] = []
var _threat_nodes: Array[MeshInstance3D] = []
var _target_ring: MeshInstance3D
var _target_ring_mat := StandardMaterial3D.new()
var _cam_punch := Vector3.ZERO
var _cam_punch_vel := Vector3.ZERO
var _cam_roll := 0.0
var _fov_kick := 0.0
var _shake_axis := Vector3.RIGHT
var _shake_phase := 0.0
var _orbit_yaw := 0.0
var _orbit_pitch := 0.0
var _orbit_zoom := 0.0
var _target_yaw := 0.0
var _target_pitch := 0.0
var _target_zoom := 0.0
var _parallax_yaw := 0.0
var _parallax_pitch := 0.0
var _title_drift_t := 0.0
var _cut_active := false
var _cut_yaw := 0.0
var _cut_pitch := 0.0
var _cut_dist := 5.2
var _cut_fov := 27.0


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

	world_env = WorldEnvironment.new()
	world_env.environment = Environment.new()
	world_env.environment.background_mode = Environment.BG_COLOR
	world_env.environment.background_color = Color("1b1410")
	world_env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.environment.ambient_light_color = Color("ffe2c0")
	world_env.environment.ambient_light_energy = 0.50
	world_env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment.fog_enabled = true
	world_env.environment.fog_density = 0.018
	world_env.environment.fog_light_color = Color("1b1410")
	world_env.environment.glow_enabled = false
	add_child(world_env)

	key_light = DirectionalLight3D.new()
	add_child(key_light)
	key_light.rotation_degrees = Vector3(-50, -32, 0)
	key_light.shadow_enabled = true
	key_light.light_energy = 1.3

	rim_light = DirectionalLight3D.new()
	add_child(rim_light)
	rim_light.rotation_degrees = Vector3(-28, 155, 0)
	rim_light.shadow_enabled = false
	rim_light.light_color = Color("9fc8ff")
	rim_light.light_energy = 0.5

	stage = preload("res://stage_art.gd").new()
	add_child(stage)
	apply_stage(0)

	_setup_telegraph_corridor()
	_setup_player_preview()
	_setup_ghost_preview()
	_setup_posture_rings()
	_setup_impact_burst()
	_setup_threat_preview()


func _setup_ghost_preview() -> void:
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.albedo_color = Color(0.28, 0.94, 0.90, 0.34)
	add_child(ghost_root)

	var body := MeshInstance3D.new()
	var caps := CapsuleMesh.new()
	caps.radius = 0.24
	caps.height = 1.48
	caps.material = ghost_mat
	body.mesh = caps
	body.position = Vector3(0.0, 0.86, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_root.add_child(body)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.30
	torus.outer_radius = 0.38
	torus.material = ghost_mat
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.025, 0.0)
	ring.scale = Vector3(1.0, 0.12, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_root.add_child(ring)
	ghost_root.visible = false


func set_ghost(pos: Vector2, active: bool, tint: Color = Color(0.28, 0.94, 0.90, 0.34)) -> void:
	ghost_root.visible = active
	if active:
		ghost_root.position = Vector3(pos.x, 0.0, pos.y)
		ghost_mat.albedo_color = tint


func apply_stage(index: int) -> Dictionary:
	var i := clampi(index, 0, 4)
	var theme: Dictionary = stage.apply_theme(i)
	if world_env and world_env.environment:
		var env := world_env.environment
		env.background_color = theme.bg
		env.ambient_light_color = theme.ambient
		env.ambient_light_energy = float(theme.ambient_energy)
		env.fog_light_color = theme.fog
	if key_light:
		key_light.light_color = theme.key
		key_light.light_energy = float(theme.key_energy)
		key_light.rotation_degrees = theme.key_rot
	if rim_light:
		rim_light.light_color = theme.rim
		rim_light.light_energy = float(theme.get("rim_energy", 0.55))
	return theme


func _setup_zone(node: Node3D, mesh: MeshInstance3D, mat: StandardMaterial3D, color: Color) -> void:
	add_child(node)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.012, 1.0)
	box.material = mat
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mesh)
	node.visible = false


func _setup_telegraph_corridor() -> void:
	_setup_zone(telegraph_node, telegraph_mesh, telegraph_mat, Color(1.0, 0.28, 0.24, 0.36))


func _setup_player_preview() -> void:
	_setup_zone(preview_node, preview_mesh, preview_mat, Color(0.22, 0.92, 0.88, 0.36))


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


func _setup_threat_preview() -> void:
	_threat_meshes.clear()
	_threat_nodes.clear()
	var colors := [Color(0.24, 0.94, 0.90, 0.68), Color(1.0, 0.26, 0.22, 0.72)]
	for i in 2:
		var im := ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = colors[i]
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_threat_meshes.append(im)
		_threat_nodes.append(mi)

	_target_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_target_ring_mat.albedo_color = Color(1.0, 0.85, 0.28, 0.92)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.20
	torus.rings = 20
	torus.ring_segments = 6
	torus.material = _target_ring_mat
	_target_ring = MeshInstance3D.new()
	_target_ring.mesh = torus
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_ring.visible = false
	add_child(_target_ring)


func _build_ribbon(im: ImmediateMesh, node: MeshInstance3D, segs: Array) -> void:
	im.clear_surfaces()
	if segs.size() < 2:
		node.visible = false
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for seg in segs:
		if seg is Array and seg.size() >= 2:
			im.surface_add_vertex(seg[1])
			im.surface_add_vertex(seg[0])
	im.surface_end()
	node.visible = true


func set_threat_preview(p_arc: Array, e_arc: Array, target_pt: Vector3, kind: String, active: bool) -> void:
	if not active or _threat_meshes.size() < 2:
		clear_threat_preview()
		return
	_build_ribbon(_threat_meshes[0], _threat_nodes[0], p_arc)
	_build_ribbon(_threat_meshes[1], _threat_nodes[1], e_arc)
	if _target_ring:
		if target_pt.length_squared() > 0.001:
			_target_ring.visible = true
			_target_ring.position = target_pt
			_target_ring.rotation.x = PI * 0.5
			if kind == "win":
				_target_ring_mat.albedo_color = Color(0.28, 0.96, 0.90, 0.92)
			elif kind == "danger":
				_target_ring_mat.albedo_color = Color(1.0, 0.26, 0.24, 0.92)
			else:
				_target_ring_mat.albedo_color = Color(1.0, 0.84, 0.28, 0.92)
		else:
			_target_ring.visible = false


func clear_threat_preview() -> void:
	for i in _threat_meshes.size():
		_threat_meshes[i].clear_surfaces()
		_threat_nodes[i].visible = false
	if _target_ring:
		_target_ring.visible = false


func _apply_zone_shape(node: Node3D, mesh: MeshInstance3D, origin: Vector2, facing: Vector2, move_name: String, y_height: float) -> void:
	node.position = Vector3(origin.x, y_height, origin.y)
	node.rotation.y = atan2(-facing.x, -facing.y)
	if move_name in Beat.STRIKES:
		var s: Dictionary = Beat.STRIKES[move_name]
		var reach: float = s.reach
		var w: float = s.width * 2.0
		mesh.scale = Vector3(w, 1.0, reach)
		mesh.position = Vector3(0.0, 0.0, -reach * 0.5)
	elif move_name == Beat.STEP:
		mesh.scale = Vector3(0.75, 1.0, 1.15)
		mesh.position = Vector3(0.0, 0.0, -0.58)
	elif move_name in ["Left", "Right", Beat.ROLL]:
		var dir := (-1.0 if origin.y >= 0.0 else 1.0) if move_name == Beat.ROLL else (-1.0 if move_name == "Left" else 1.0)
		mesh.scale = Vector3(0.65 if move_name == Beat.ROLL else 0.55, 1.0, 1.15 if move_name == Beat.ROLL else 0.95)
		mesh.position = Vector3(0.0, 0.0, dir * 0.55)
		node.rotation.y = 0.0
	else:
		mesh.scale = Vector3(0.95, 1.0, 0.95)
		mesh.position = Vector3.ZERO


func set_telegraph(origin: Vector2, facing: Vector2, intent: String, active: bool) -> void:
	if not active or intent == "":
		telegraph_node.visible = false
		return
	telegraph_node.visible = true
	_apply_zone_shape(telegraph_node, telegraph_mesh, origin, facing, intent, 0.016)
	if intent in Beat.STRIKES:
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
		telegraph_mat.albedo_color = Color(0.95, 0.85, 0.25, 0.30)
	elif intent in ["Left", "Right", Beat.ROLL]:
		telegraph_mat.albedo_color = Color(0.26, 0.92, 0.88, 0.36)
	else:
		telegraph_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.30)


func set_player_preview(origin: Vector2, facing: Vector2, move_name: String, active: bool) -> void:
	if not active or move_name == "":
		preview_node.visible = false
		return
	preview_node.visible = true
	_apply_zone_shape(preview_node, preview_mesh, origin, facing, move_name, 0.014)
	if move_name in Beat.STRIKES or move_name in ["Left", "Right", Beat.ROLL]:
		preview_mat.albedo_color = Color(0.22, 0.92, 0.88, 0.36)
	elif move_name == Beat.STEP:
		preview_mat.albedo_color = Color(0.22, 0.92, 0.88, 0.30)
	else:
		preview_mat.albedo_color = Color(0.22, 0.92, 0.88, 0.28)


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


func punch_camera(dir: Vector3, strength: float, fov_kick: float = 0.0, roll_deg: float = 0.0) -> void:
	if dir.length_squared() > 0.0001 and not is_zero_approx(strength):
		var ndir := dir.normalized()
		_shake_axis = ndir
		_cam_punch_vel += ndir * (strength * 14.0)
		_cam_punch = (_cam_punch + ndir * (strength * 0.42)).limit_length(1.1)
	_fov_kick = clampf(_fov_kick + fov_kick, -10.0, 10.0)
	_cam_roll = clampf(_cam_roll + roll_deg, -12.0, 12.0)


func reset_camera() -> void:
	_cam_punch = Vector3.ZERO
	_cam_punch_vel = Vector3.ZERO
	_cam_roll = 0.0
	_fov_kick = 0.0
	_orbit_yaw = wrapf(_orbit_yaw, -PI, PI)
	_target_yaw = 0.0
	_target_pitch = 0.0
	_target_zoom = 0.0
	_parallax_yaw = 0.0
	_parallax_pitch = 0.0


func orbit_by(rel: Vector2) -> void:
	# Unrestricted 360-degree horizontal orbit + wide low-to-overhead vertical pitch
	_target_yaw -= rel.x * 0.0085
	_target_pitch = clampf(_target_pitch + rel.y * 0.0062, -0.36, 1.18)


func zoom_by(delta_dist: float) -> void:
	_target_zoom = clampf(_target_zoom + delta_dist, -2.2, 5.2)


func set_cut(yaw_offset: float, pitch_offset: float, dist: float, fov: float) -> void:
	_cut_active = true
	_cut_yaw = yaw_offset
	_cut_pitch = pitch_offset
	_cut_dist = dist
	_cut_fov = fov


func clear_cut() -> void:
	_cut_active = false


func set_mouse_parallax(norm_pos: Vector2) -> void:
	# norm_pos in [-1, 1] relative to viewport center
	_parallax_yaw = clampf(-norm_pos.x * 0.16, -0.18, 0.18)
	_parallax_pitch = clampf(norm_pos.y * 0.08, -0.09, 0.10)


func frame_fighters(p0: Vector3, p1: Vector3, deciding: bool, shake: float, delta: float, title_mode: bool = false) -> void:
	var mid := (p0 + p1) * 0.5
	var sep := p0.distance_to(p1)
	_orbit_zoom = lerpf(_orbit_zoom, _target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	var base_dist := _cut_dist if _cut_active else clampf(sep * 1.28 + 2.85, 3.85, 6.2)
	var dist := 5.8 if title_mode else clampf(base_dist + _orbit_zoom, 1.95, 10.5)
	var target_fov := (_cut_fov if _cut_active else (31.0 if title_mode else (28.0 if deciding else 29.8))) + _fov_kick
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 10.0, 0.0, 1.0))

	var aim_yaw := _target_yaw + _parallax_yaw + (_cut_yaw if _cut_active else 0.0)
	var aim_pitch := _target_pitch + _parallax_pitch + (_cut_pitch if _cut_active else 0.0)
	if title_mode:
		_title_drift_t += delta
		aim_yaw += sin(_title_drift_t * 0.35) * 0.24
		aim_pitch += cos(_title_drift_t * 0.24) * 0.04 + 0.04
	_orbit_yaw = lerpf(_orbit_yaw, aim_yaw, clampf(delta * 10.0, 0.0, 1.0))
	_orbit_pitch = lerpf(_orbit_pitch, aim_pitch, clampf(delta * 10.0, 0.0, 1.0))

	var base_y := lerpf(1.62, 2.38, clampf((dist - 2.4) / 5.5, 0.0, 1.0))
	var look_target := Vector3(clampf(mid.x, -2.8, 2.8) + (-0.68 if title_mode else 0.0), 0.98, clampf(mid.z, -1.2, 1.2))
	var rel := Vector3(0.0, base_y - look_target.y, dist)
	rel = rel.rotated(Vector3.RIGHT, -_orbit_pitch)
	rel = rel.rotated(Vector3.UP, _orbit_yaw)
	var target_pos := look_target + rel
	target_pos.y = maxf(target_pos.y, 0.35)

	var smooth := clampf(delta * 11.0, 0.0, 1.0)
	var base_pos := camera.position.lerp(target_pos, smooth)
	# Damped harmonic spring for directional whip-pan punch + crisp return
	var spring_acc := -190.0 * _cam_punch - 19.0 * _cam_punch_vel
	_cam_punch_vel += spring_acc * delta
	_cam_punch = (_cam_punch + _cam_punch_vel * delta).limit_length(1.1)

	if shake > 0.001:
		_shake_phase += delta * 68.0
		var dir_osc := sin(_shake_phase) * shake
		var vert_osc := cos(_shake_phase * 1.43) * shake * 0.55
		base_pos += _shake_axis * dir_osc + Vector3(0.0, vert_osc, 0.0)
	camera.position = base_pos + _cam_punch
	camera.look_at(look_target)
	camera.rotation.z += deg_to_rad(_cam_roll)

	_fov_kick = lerpf(_fov_kick, 0.0, clampf(delta * 7.5, 0.0, 1.0))
	_cam_roll = lerpf(_cam_roll, 0.0, clampf(delta * 11.0, 0.0, 1.0))
