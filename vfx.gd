extends Node3D
## Pooled zero-allocation hit sparks, ground shockwaves, and footwork dust puffs.

const SPARK_COUNT := 44
const WAVE_COUNT := 3
const DUST_COUNT := 20
const ARC_SLOTS := 2
const ARC_MAX_PTS := 10
const GRAVITY := -10.5

var _rng := RandomNumberGenerator.new()
var _spark_mats: Dictionary = {}

var _sparks: Array[MeshInstance3D] = []
var _spark_pos: PackedVector3Array = PackedVector3Array()
var _spark_vel: PackedVector3Array = PackedVector3Array()
var _spark_life: PackedFloat32Array = PackedFloat32Array()
var _spark_max: PackedFloat32Array = PackedFloat32Array()

var _waves: Array[MeshInstance3D] = []
var _wave_mats: Array[StandardMaterial3D] = []
var _wave_life: PackedFloat32Array = PackedFloat32Array()
var _wave_max: PackedFloat32Array = PackedFloat32Array()

var _dusts: Array[MeshInstance3D] = []
var _dust_mats: Array[StandardMaterial3D] = []
var _dust_pos: PackedVector3Array = PackedVector3Array()
var _dust_vel: PackedVector3Array = PackedVector3Array()
var _dust_life: PackedFloat32Array = PackedFloat32Array()
var _dust_max: PackedFloat32Array = PackedFloat32Array()
var _dust_color: Color = Color("ffd6a6")
var _arc_nodes: Array[MeshInstance3D] = []
var _arc_meshes: Array[ImmediateMesh] = []
var _arc_mats: Array[StandardMaterial3D] = []
var _arc_pts: Array = []
var _arc_life: PackedFloat32Array = PackedFloat32Array()
var _active_count := 0


func _ready() -> void:
	_rng.seed = 7071
	_init_spark_pool()
	_init_wave_pool()
	_init_dust_pool()
	_init_arc_pool()


func _make_unshaded_mat(color: Color, alpha: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.albedo_color = color
	return mat


func _init_spark_pool() -> void:
	_spark_mats = {
		"gold": _make_unshaded_mat(Color("ffd36b"), false),
		"white": _make_unshaded_mat(Color("fff6e0"), false),
		"cyan": _make_unshaded_mat(Color("6fe8ff"), false),
		"red": _make_unshaded_mat(Color("ff4a4a"), false),
	}
	var box := BoxMesh.new()
	box.size = Vector3(0.036, 0.036, 0.28)

	_spark_pos.resize(SPARK_COUNT)
	_spark_vel.resize(SPARK_COUNT)
	_spark_life.resize(SPARK_COUNT)
	_spark_max.resize(SPARK_COUNT)

	for i in SPARK_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = _spark_mats["white"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_sparks.append(mi)
		_spark_pos[i] = Vector3.ZERO
		_spark_vel[i] = Vector3.ZERO
		_spark_life[i] = 0.0
		_spark_max[i] = 0.35


func _init_wave_pool() -> void:
	_wave_life.resize(WAVE_COUNT)
	_wave_max.resize(WAVE_COUNT)
	for i in WAVE_COUNT:
		var mat := _make_unshaded_mat(Color(1.0, 0.85, 0.35, 0.9), true)
		var torus := TorusMesh.new()
		torus.inner_radius = 0.42
		torus.outer_radius = 0.50
		torus.rings = 24
		torus.ring_segments = 6
		torus.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = torus
		mi.scale = Vector3(0.3, 0.1, 0.3)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_waves.append(mi)
		_wave_mats.append(mat)
		_wave_life[i] = 0.0
		_wave_max[i] = 0.35


func _init_dust_pool() -> void:
	_dust_pos.resize(DUST_COUNT)
	_dust_vel.resize(DUST_COUNT)
	_dust_life.resize(DUST_COUNT)
	_dust_max.resize(DUST_COUNT)
	for i in DUST_COUNT:
		var mat := _make_unshaded_mat(Color(_dust_color.r, _dust_color.g, _dust_color.b, 0.65), true)
		var sphere := SphereMesh.new()
		sphere.radius = 0.12
		sphere.height = 0.24
		sphere.radial_segments = 8
		sphere.rings = 4
		sphere.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = sphere
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_dusts.append(mi)
		_dust_mats.append(mat)
		_dust_pos[i] = Vector3.ZERO
		_dust_vel[i] = Vector3.ZERO
		_dust_life[i] = 0.0
		_dust_max[i] = 0.50


func _init_arc_pool() -> void:
	_arc_life.resize(ARC_SLOTS)
	for i in ARC_SLOTS:
		var im := ImmediateMesh.new()
		var mat := _make_unshaded_mat(Color(0.35, 0.94, 1.0, 0.85), true)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_arc_nodes.append(mi)
		_arc_meshes.append(im)
		_arc_mats.append(mat)
		_arc_pts.append([])
		_arc_life[i] = 0.0


func record_arc(slot: int, tip_world: Vector3, root_world: Vector3, color: Color) -> void:
	if slot < 0 or slot >= ARC_SLOTS:
		return
	var pts: Array = _arc_pts[slot]
	var ext_tip: Vector3 = tip_world + (tip_world - root_world).normalized() * 0.22
	pts.append([ext_tip, root_world])
	if pts.size() > ARC_MAX_PTS:
		pts.pop_front()
	_arc_life[slot] = 0.16
	_arc_mats[slot].albedo_color = Color(color.r, color.g, color.b, 0.86)
	_rebuild_arc(slot)
	_active_count += 1


func clear_arcs() -> void:
	for i in ARC_SLOTS:
		_arc_pts[i].clear()
		_arc_life[i] = 0.0
		_arc_meshes[i].clear_surfaces()
		_arc_nodes[i].visible = false


func _rebuild_arc(slot: int) -> void:
	var pts: Array = _arc_pts[slot]
	var im: ImmediateMesh = _arc_meshes[slot]
	im.clear_surfaces()
	if pts.size() < 2:
		_arc_nodes[slot].visible = false
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var pair: Array = pts[i]
		var tip: Vector3 = pair[0]
		var root: Vector3 = pair[1]
		var age := float(i) / float(pts.size() - 1)
		var inner := tip.lerp(root, 0.35 + 0.55 * age)
		im.surface_add_vertex(tip)
		im.surface_add_vertex(inner)
	im.surface_end()
	_arc_nodes[slot].visible = true


func _alloc_slot(lifetimes: PackedFloat32Array) -> int:
	var best_idx := 0
	var lowest := lifetimes[0]
	for i in lifetimes.size():
		if lifetimes[i] <= 0.0:
			return i
		if lifetimes[i] < lowest:
			lowest = lifetimes[i]
			best_idx = i
	return best_idx


func set_dust_color(c: Color) -> void:
	_dust_color = c
	for mat in _dust_mats:
		mat.albedo_color = Color(c.r, c.g, c.b, mat.albedo_color.a)


func burst(at: Vector3, dir: Vector3, tier: String) -> void:
	var count := 8
	var mat_key := "white"
	var speed_mult := 1.0
	match tier:
		"Guard Break":
			count = 20
			mat_key = "gold"
			speed_mult = 1.45
		"Parried Off-Balance":
			count = 14
			mat_key = "cyan"
			speed_mult = 1.2
		"KO":
			count = 26
			mat_key = "red"
			speed_mult = 1.65
		"Clean Hit":
			count = 14
			mat_key = "white"
			speed_mult = 1.2
		_:
			count = 8
			mat_key = "white"

	var base_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.RIGHT
	var mat: StandardMaterial3D = _spark_mats[mat_key]

	for _k in count:
		var idx := _alloc_slot(_spark_life)
		var rand_vec := Vector3(
			_rng.randf_range(-0.9, 0.9),
			_rng.randf_range(-0.15, 0.95),
			_rng.randf_range(-0.9, 0.9)
		)
		if rand_vec.length_squared() > 0.0001:
			rand_vec = rand_vec.normalized()
		var vel := (base_dir * 3.8 + rand_vec * _rng.randf_range(2.2, 4.4)) * speed_mult
		var life := _rng.randf_range(0.22, 0.38)
		_spark_pos[idx] = at
		_spark_vel[idx] = vel
		_spark_life[idx] = life
		_spark_max[idx] = life

		var mi := _sparks[idx]
		mi.material_override = mat
		mi.position = at
		mi.scale = Vector3(1.0, 1.0, 1.35 if speed_mult > 1.3 else 1.0)
		mi.visible = true
		_orient_spark(mi, at, vel)
		_active_count += 1


func _orient_spark(mi: MeshInstance3D, pos: Vector3, vel: Vector3) -> void:
	if vel.length_squared() <= 0.0001:
		return
	var vn := vel.normalized()
	var up := Vector3.RIGHT if absf(vn.dot(Vector3.UP)) > 0.95 else Vector3.UP
	mi.look_at(pos + vn, up)


func shockwave(at: Vector3, color: Color) -> void:
	var idx := _alloc_slot(_wave_life)
	_wave_life[idx] = 0.35
	_wave_max[idx] = 0.35
	var mi := _waves[idx]
	mi.position = at
	mi.scale = Vector3(0.3, 0.1, 0.3)
	mi.visible = true
	_wave_mats[idx].albedo_color = Color(color.r, color.g, color.b, 0.92)
	_active_count += 1


func dust(at: Vector3, count: int = 3) -> void:
	for _k in count:
		var idx := _alloc_slot(_dust_life)
		var jitter := Vector3(_rng.randf_range(-0.22, 0.22), 0.06, _rng.randf_range(-0.22, 0.22))
		var vel := Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(0.35, 0.70), _rng.randf_range(-0.45, 0.45))
		_dust_pos[idx] = at + jitter
		_dust_vel[idx] = vel
		_dust_life[idx] = 0.50
		_dust_max[idx] = 0.50
		var mi := _dusts[idx]
		mi.position = _dust_pos[idx]
		mi.scale = Vector3.ONE * 0.55
		mi.visible = true
		_dust_mats[idx].albedo_color = Color(_dust_color.r, _dust_color.g, _dust_color.b, 0.62)
		_active_count += 1


func skid_dust(at: Vector3, slide_dir: Vector3) -> void:
	var idx := _alloc_slot(_dust_life)
	var back := -slide_dir.normalized() if slide_dir.length_squared() > 0.001 else Vector3.LEFT
	var jitter := Vector3(_rng.randf_range(-0.14, 0.14), 0.05, _rng.randf_range(-0.14, 0.14))
	var vel := back * _rng.randf_range(0.8, 1.6) + Vector3(0.0, _rng.randf_range(0.25, 0.55), _rng.randf_range(-0.3, 0.3))
	_dust_pos[idx] = at + jitter
	_dust_vel[idx] = vel
	_dust_life[idx] = 0.42
	_dust_max[idx] = 0.42
	var mi := _dusts[idx]
	mi.position = _dust_pos[idx]
	mi.scale = Vector3.ONE * 0.48
	mi.visible = true
	_dust_mats[idx].albedo_color = Color(_dust_color.r, _dust_color.g, _dust_color.b, 0.72)
	_active_count += 1


func step(dt: float) -> void:
	if _active_count <= 0 or dt <= 0.0:
		return
	var alive := 0

	for i in SPARK_COUNT:
		var l := _spark_life[i]
		if l <= 0.0:
			continue
		l -= dt
		_spark_life[i] = l
		var mi := _sparks[i]
		if l <= 0.0:
			mi.visible = false
			continue
		alive += 1
		var v := _spark_vel[i]
		v.y += GRAVITY * dt
		_spark_vel[i] = v
		var p := _spark_pos[i] + v * dt
		if p.y < 0.02:
			p.y = 0.02
			v.y = absf(v.y) * 0.35
			_spark_vel[i] = v
		_spark_pos[i] = p
		mi.position = p
		_orient_spark(mi, p, v)
		var frac := clampf(l / maxf(_spark_max[i], 0.001), 0.0, 1.0)
		var s := clampf(frac * 2.2, 0.15, 1.0)
		mi.scale = Vector3(s, s, s)

	for i in WAVE_COUNT:
		var l := _wave_life[i]
		if l <= 0.0:
			continue
		l -= dt
		_wave_life[i] = l
		var mi := _waves[i]
		if l <= 0.0:
			mi.visible = false
			continue
		alive += 1
		var t := 1.0 - clampf(l / maxf(_wave_max[i], 0.001), 0.0, 1.0)
		var r := lerpf(0.3, 2.4, t)
		mi.scale = Vector3(r, 0.1, r)
		var c := _wave_mats[i].albedo_color
		c.a = clampf((1.0 - t) * 0.92, 0.0, 1.0)
		_wave_mats[i].albedo_color = c

	for i in DUST_COUNT:
		var l := _dust_life[i]
		if l <= 0.0:
			continue
		l -= dt
		_dust_life[i] = l
		var mi := _dusts[i]
		if l <= 0.0:
			mi.visible = false
			continue
		alive += 1
		var t := 1.0 - clampf(l / maxf(_dust_max[i], 0.001), 0.0, 1.0)
		var p := _dust_pos[i] + _dust_vel[i] * dt
		_dust_pos[i] = p
		mi.position = p
		var sc := lerpf(0.55, 1.55, t)
		mi.scale = Vector3(sc, sc * 0.75, sc)
		var c := _dust_mats[i].albedo_color
		c.a = clampf((1.0 - t) * 0.62, 0.0, 1.0)
		_dust_mats[i].albedo_color = c

	for i in ARC_SLOTS:
		var al := _arc_life[i]
		if al <= 0.0:
			continue
		al -= dt
		_arc_life[i] = al
		if al <= 0.0:
			_arc_pts[i].clear()
			_arc_meshes[i].clear_surfaces()
			_arc_nodes[i].visible = false
			continue
		alive += 1
		var ac := _arc_mats[i].albedo_color
		ac.a = clampf((al / 0.16) * 0.86, 0.0, 1.0)
		_arc_mats[i].albedo_color = ac

	_active_count = alive


func reset() -> void:
	for i in SPARK_COUNT:
		_spark_life[i] = 0.0
		_sparks[i].visible = false
	for i in WAVE_COUNT:
		_wave_life[i] = 0.0
		_waves[i].visible = false
	for i in DUST_COUNT:
		_dust_life[i] = 0.0
		_dusts[i].visible = false
	clear_arcs()
	_active_count = 0
