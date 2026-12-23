extends Node3D
## Pooled zero-allocation hit sparks, ground shockwaves, and footwork dust puffs.

const SPARK_COUNT := 28
const WAVE_COUNT := 2
const DUST_COUNT := 14
const GRAVITY := -9.0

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
var _active_count := 0


func _ready() -> void:
	_rng.seed = 7071
	_init_spark_pool()
	_init_wave_pool()
	_init_dust_pool()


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
	box.size = Vector3(0.03, 0.03, 0.16)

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
	var count := 6
	var mat_key := "white"
	match tier:
		"Guard Break":
			count = 14
			mat_key = "gold"
		"Parried Off-Balance":
			count = 10
			mat_key = "cyan"
		"KO":
			count = 18
			mat_key = "red"
		"Clean Hit":
			count = 10
			mat_key = "white"
		_:
			count = 6
			mat_key = "white"

	var base_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.RIGHT
	var mat: StandardMaterial3D = _spark_mats[mat_key]

	for _k in count:
		var idx := _alloc_slot(_spark_life)
		var rand_vec := Vector3(
			_rng.randf_range(-1.0, 1.0),
			_rng.randf_range(0.05, 1.0),
			_rng.randf_range(-1.0, 1.0)
		)
		if rand_vec.length_squared() > 0.0001:
			rand_vec = rand_vec.normalized()
		var vel := base_dir * 2.4 + rand_vec * _rng.randf_range(1.6, 3.2)
		var life := _rng.randf_range(0.28, 0.42)
		_spark_pos[idx] = at
		_spark_vel[idx] = vel
		_spark_life[idx] = life
		_spark_max[idx] = life

		var mi := _sparks[idx]
		mi.material_override = mat
		mi.position = at
		mi.scale = Vector3.ONE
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
	_active_count = 0
