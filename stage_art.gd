extends Node3D
## Procedural 5-stage ink-lantern martial-arts dojo geometry and theme controller.

const THEMES: Array[Dictionary] = [
	{
		"name": "TRAINING HALL",
		"floor_a": Color("8a6a4a"),
		"floor_b": Color("7a5c3f"),
		"mat": Color("c9b88f"),
		"paper": Color("e8dcc0"),
		"frame": Color("4a3426"),
		"banner": Color("c0392b"),
		"lantern": Color("ffb060"),
		"bg": Color("1b1410"),
		"fog": Color("1b1410"),
		"ambient": Color("ffe2c0"),
		"ambient_energy": 0.38,
		"key": Color("ffd9a8"),
		"key_energy": 1.05,
		"key_rot": Vector3(-50.0, -32.0, 0.0),
		"rim": Color("9fc8ff"),
		"rim_energy": 0.45,
		"dust": Color("ffd6a6"),
		"grade_shadow": Color("3a3f6a"),
		"grade_light": Color("ffe6c0"),
		"outline": Color("1a1010"),
		"groups": [],
	},
	{
		"name": "STONE COURTYARD · DUSK",
		"floor_a": Color("6d6a66"),
		"floor_b": Color("5f5c59"),
		"mat": Color("8c7a64"),
		"paper": Color("b9ab95"),
		"frame": Color("3b3632"),
		"banner": Color("d35400"),
		"lantern": Color("ff8a3d"),
		"bg": Color("2a1e2e"),
		"fog": Color("2a1e2e"),
		"ambient": Color("e9b9a0"),
		"ambient_energy": 0.35,
		"key": Color("ff9e6b"),
		"key_energy": 0.95,
		"key_rot": Vector3(-24.0, -44.0, 0.0),
		"rim": Color("7f9cff"),
		"rim_energy": 0.55,
		"dust": Color("ffbe8c"),
		"grade_shadow": Color("3b2d55"),
		"grade_light": Color("ffc79a"),
		"outline": Color("1a1018"),
		"groups": [],
	},
	{
		"name": "EMBER FORGE",
		"floor_a": Color("3d2f2a"),
		"floor_b": Color("332723"),
		"mat": Color("5a2e26"),
		"paper": Color("6b3a2c"),
		"frame": Color("1e1412"),
		"banner": Color("e33b44"),
		"lantern": Color("ff5a1f"),
		"bg": Color("120807"),
		"fog": Color("120807"),
		"ambient": Color("ff7b54"),
		"ambient_energy": 0.30,
		"key": Color("ffb07a"),
		"key_energy": 0.95,
		"key_rot": Vector3(-46.0, -28.0, 0.0),
		"rim": Color("ff4433"),
		"rim_energy": 0.65,
		"dust": Color("ff9f72"),
		"grade_shadow": Color("2a0f1e"),
		"grade_light": Color("ffb38a"),
		"outline": Color("140808"),
		"groups": ["braziers"],
	},
	{
		"name": "MOONLIT BAMBOO",
		"floor_a": Color("2f3a40"),
		"floor_b": Color("28333a"),
		"mat": Color("3f5a5a"),
		"paper": Color("1d2a33"),
		"frame": Color("111a20"),
		"banner": Color("48a8f0"),
		"lantern": Color("9fd6ff"),
		"bg": Color("0b1220"),
		"fog": Color("0b1220"),
		"ambient": Color("8fb4ff"),
		"ambient_energy": 0.36,
		"key": Color("cfe0ff"),
		"key_energy": 0.85,
		"key_rot": Vector3(-42.0, 32.0, 0.0),
		"rim": Color("48a8f0"),
		"rim_energy": 0.65,
		"dust": Color("d4eeff"),
		"grade_shadow": Color("101a3a"),
		"grade_light": Color("d6e8ff"),
		"outline": Color("080c18"),
		"groups": ["bamboo"],
	},
	{
		"name": "SUMMIT TEMPLE · NIGHT",
		"floor_a": Color("1f1d24"),
		"floor_b": Color("191820"),
		"mat": Color("5c1a1a"),
		"paper": Color("2a2430"),
		"frame": Color("0d0b10"),
		"banner": Color("f5b942"),
		"lantern": Color("ffcf6b"),
		"bg": Color("07060a"),
		"fog": Color("07060a"),
		"ambient": Color("c9a0ff"),
		"ambient_energy": 0.26,
		"key": Color("ffe2a0"),
		"key_energy": 1.05,
		"key_rot": Vector3(-52.0, -24.0, 0.0),
		"rim": Color("f5b942"),
		"rim_energy": 0.60,
		"dust": Color("ffe6ad"),
		"grade_shadow": Color("1a0f2a"),
		"grade_light": Color("ffe9b0"),
		"outline": Color("0a0610"),
		"groups": ["gold_trim"],
	},
]

var _floor_a_mat: StandardMaterial3D
var _floor_b_mat: StandardMaterial3D
var _mat_surface_mat: StandardMaterial3D
var _paper_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D
var _banner_mat: StandardMaterial3D
var _lantern_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D
var _bamboo_mat: StandardMaterial3D
var _bamboo_node_mat: StandardMaterial3D
var _ember_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D

var _lantern_lights: Array[OmniLight3D] = []
var _shoji_paper_group: Node3D
var _theme_groups: Dictionary = {}
var _dust_particles: CPUParticles3D
var current_index: int = 0


func _ready() -> void:
	_init_materials()
	_build_floor()
	_build_back_wall()
	_build_pillars()
	_build_banners_and_lanterns()
	_build_dust_particles()
	_build_bamboo_group()
	_build_braziers_group()
	_build_gold_trim_group()
	apply_theme(0)


func _make_toon_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.albedo_color = color
	return m


func _init_materials() -> void:
	_floor_a_mat = _make_toon_mat(Color("8a6a4a"))
	_floor_b_mat = _make_toon_mat(Color("7a5c3f"))
	_mat_surface_mat = _make_toon_mat(Color("c9b88f"))
	_frame_mat = _make_toon_mat(Color("4a3426"))
	_banner_mat = _make_toon_mat(Color("c0392b"))
	_bamboo_mat = _make_toon_mat(Color("356b54"))
	_bamboo_node_mat = _make_toon_mat(Color("1e4233"))
	_gold_mat = _make_toon_mat(Color("f5b942"))

	_paper_mat = _make_toon_mat(Color("e8dcc0"))
	_paper_mat.emission_enabled = true
	_paper_mat.emission = Color("e8dcc0")
	_paper_mat.emission_energy_multiplier = 0.14

	_lantern_mat = StandardMaterial3D.new()
	_lantern_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lantern_mat.albedo_color = Color("ffb060")

	_ember_mat = StandardMaterial3D.new()
	_ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ember_mat.albedo_color = Color("ff6a28")

	_dust_mat = StandardMaterial3D.new()
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_dust_mat.albedo_color = Color("ffd6a6")


func _add_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, cast_shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = at
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, at: Vector3, top_r: float, bot_r: float, height: float, mat: Material, cast_shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = 12
	mesh.material = mat
	mi.mesh = mesh
	mi.position = at
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_floor() -> void:
	var floor_group := Node3D.new()
	floor_group.name = "Floor"
	add_child(floor_group)

	# 10.6 x 5.4 wooden plank deck with top surface at y = 0.0
	var plank_count := 22
	var total_w := 10.6
	var plank_w := total_w / float(plank_count)
	for i in plank_count:
		var x := -total_w * 0.5 + plank_w * (float(i) + 0.5)
		var mat := _floor_a_mat if i % 2 == 0 else _floor_b_mat
		_add_box(floor_group, Vector3(x, -0.18, 0.0), Vector3(plank_w - 0.008, 0.36, 5.4), mat)

	# Dark timber apron curb along back and left/right edges (front stays low <= 0.08)
	_add_box(floor_group, Vector3(0.0, 0.04, -2.76), Vector3(11.0, 0.12, 0.22), _frame_mat)
	_add_box(floor_group, Vector3(-5.38, 0.06, 0.0), Vector3(0.20, 0.14, 5.5), _frame_mat)
	_add_box(floor_group, Vector3(5.38, 0.06, 0.0), Vector3(0.20, 0.14, 5.5), _frame_mat)
	_add_box(floor_group, Vector3(0.0, -0.02, 2.74), Vector3(11.0, 0.08, 0.14), _frame_mat)

	# Central dojo fighting mat (8.6 x 4.2, thickness 0.01, top around y = 0.009)
	_add_box(floor_group, Vector3(0.0, 0.004, 0.0), Vector3(8.6, 0.01, 4.2), _mat_surface_mat, false)

	# Dark recessed border strips around the combat mat (0.06 wide)
	_add_box(floor_group, Vector3(0.0, 0.006, -2.13), Vector3(8.72, 0.014, 0.06), _frame_mat, false)
	_add_box(floor_group, Vector3(0.0, 0.006, 2.13), Vector3(8.72, 0.014, 0.06), _frame_mat, false)
	_add_box(floor_group, Vector3(-4.33, 0.006, 0.0), Vector3(0.06, 0.014, 4.32), _frame_mat, false)
	_add_box(floor_group, Vector3(4.33, 0.006, 0.0), Vector3(0.06, 0.014, 4.32), _frame_mat, false)

	# Subtle tatami panel dividers & center starting marks for spatial readability
	for sx: float in [-2.15, 0.0, 2.15]:
		_add_box(floor_group, Vector3(sx, 0.006, 0.0), Vector3(0.025, 0.011, 4.18), _frame_mat, false)
	_add_box(floor_group, Vector3(0.0, 0.006, 0.0), Vector3(8.56, 0.011, 0.025), _frame_mat, false)
	for side: float in [-1.0, 1.0]:
		_add_box(floor_group, Vector3(0.85 * side, 0.007, 0.0), Vector3(0.05, 0.012, 0.90), _banner_mat, false)


func _build_back_wall() -> void:
	var wall_group := Node3D.new()
	wall_group.name = "BackWall"
	add_child(wall_group)

	# Lower wooden wainscot & top eaves beam (always visible)
	_add_box(wall_group, Vector3(0.0, 0.40, -3.40), Vector3(13.2, 0.80, 0.16), _frame_mat)
	_add_box(wall_group, Vector3(0.0, 4.08, -3.35), Vector3(13.6, 0.28, 0.34), _frame_mat)
	_add_box(wall_group, Vector3(0.0, 0.82, -3.36), Vector3(13.2, 0.08, 0.22), _frame_mat)

	# Shoji paper panels + lattice mullions (hidden in Moonlit Bamboo theme so bamboo replaces paper)
	_shoji_paper_group = Node3D.new()
	_shoji_paper_group.name = "ShojiPanels"
	wall_group.add_child(_shoji_paper_group)

	_add_box(_shoji_paper_group, Vector3(0.0, 2.42, -3.44), Vector3(12.8, 3.16, 0.05), _paper_mat, false)

	# Vertical & horizontal wooden lattice bars over the shoji screens
	for i in range(-6, 7):
		var thickness := 0.11 if i % 2 == 0 else 0.05
		_add_box(_shoji_paper_group, Vector3(float(i) * 1.05, 2.42, -3.38), Vector3(thickness, 3.18, 0.08), _frame_mat, false)
	for y: float in [1.45, 2.10, 2.75, 3.40]:
		_add_box(_shoji_paper_group, Vector3(0.0, y, -3.38), Vector3(12.9, 0.055, 0.08), _frame_mat, false)


func _build_pillars() -> void:
	var pillar_group := Node3D.new()
	pillar_group.name = "Pillars"
	add_child(pillar_group)

	var positions := [
		Vector3(-5.6, 2.1, -3.1),
		Vector3(5.6, 2.1, -3.1),
		Vector3(-6.4, 2.1, 0.0),
		Vector3(6.4, 2.1, 0.0),
	]
	for p: Vector3 in positions:
		_add_box(pillar_group, p, Vector3(0.34, 4.2, 0.34), _frame_mat)
		_add_box(pillar_group, Vector3(p.x, 0.12, p.z), Vector3(0.46, 0.24, 0.46), _frame_mat)

	# Overhead side tie beams connecting rear and mid pillars
	for side: float in [-1.0, 1.0]:
		_add_box(pillar_group, Vector3(6.0 * side, 4.02, -1.55), Vector3(0.24, 0.24, 3.5), _frame_mat)


func _build_banners_and_lanterns() -> void:
	var decor := Node3D.new()
	decor.name = "Decor"
	add_child(decor)

	# Two hanging dojo scrolls/banners on the back wall (framed inside camera view)
	for side: float in [-1.0, 1.0]:
		var bx: float = 2.75 * side
		_add_box(decor, Vector3(bx, 1.72, -3.22), Vector3(0.76, 1.38, 0.03), _banner_mat, false)
		_add_box(decor, Vector3(bx, 2.43, -3.20), Vector3(0.90, 0.06, 0.06), _frame_mat, false)
		_add_box(decor, Vector3(bx, 1.01, -3.20), Vector3(0.88, 0.06, 0.06), _frame_mat, false)
		# Center brush emblem bar on scroll
		_add_box(decor, Vector3(bx, 1.72, -3.19), Vector3(0.12, 0.86, 0.02), _paper_mat, false)

	# Three hanging lanterns (unshaded emissive globe + OmniLight3D, framed inside dojo view)
	var lantern_positions := [
		Vector3(-3.35, 1.84, -2.55),
		Vector3(0.0, 2.02, -2.85),
		Vector3(3.35, 1.84, -2.55),
	]
	_lantern_lights.clear()
	for lp in lantern_positions:
		var holder := Node3D.new()
		holder.position = lp
		decor.add_child(holder)

		# Cord up to eaves
		_add_cyl(holder, Vector3(0.0, 1.10, 0.0), 0.015, 0.015, 1.85, _frame_mat, false)
		# Top & bottom lantern caps
		_add_cyl(holder, Vector3(0.0, 0.21, 0.0), 0.12, 0.16, 0.05, _frame_mat, false)
		_add_cyl(holder, Vector3(0.0, -0.21, 0.0), 0.14, 0.10, 0.05, _frame_mat, false)

		var globe := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.18
		sphere.height = 0.38
		sphere.radial_segments = 14
		sphere.rings = 8
		sphere.material = _lantern_mat
		globe.mesh = sphere
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(globe)

		var omni := OmniLight3D.new()
		omni.shadow_enabled = false
		omni.omni_range = 4.6
		omni.light_energy = 0.78
		omni.light_color = Color("ffb060")
		holder.add_child(omni)
		_lantern_lights.append(omni)


func _build_dust_particles() -> void:
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "DustMotes"
	_dust_particles.position = Vector3(0.0, 1.85, -0.4)
	_dust_particles.amount = 36
	_dust_particles.lifetime = 6.0
	_dust_particles.preprocess = 3.0
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(5.0, 1.5, 2.5)
	_dust_particles.direction = Vector3(0.25, -0.25, 0.0)
	_dust_particles.spread = 180.0
	_dust_particles.gravity = Vector3(0.0, -0.05, 0.0)
	_dust_particles.initial_velocity_min = 0.03
	_dust_particles.initial_velocity_max = 0.12

	var qm := QuadMesh.new()
	qm.size = Vector2(0.025, 0.025)
	qm.material = _dust_mat
	_dust_particles.mesh = qm
	add_child(_dust_particles)


func _build_bamboo_group() -> void:
	var group := Node3D.new()
	group.name = "BambooGroup"
	group.visible = false
	add_child(group)
	_theme_groups["bamboo"] = group

	var stalks := [
		Vector3(-5.2, 2.3, -3.55), Vector3(-4.3, 2.4, -3.85), Vector3(-3.4, 2.3, -3.48),
		Vector3(-2.3, 2.5, -3.72), Vector3(-1.4, 2.3, -3.50), Vector3(-0.5, 2.4, -3.82),
		Vector3(0.5, 2.3, -3.52), Vector3(1.5, 2.5, -3.78), Vector3(2.4, 2.3, -3.46),
		Vector3(3.3, 2.4, -3.80), Vector3(4.3, 2.3, -3.54), Vector3(5.1, 2.4, -3.75),
	]
	for idx in stalks.size():
		var p: Vector3 = stalks[idx]
		var r := 0.065 if idx % 2 == 0 else 0.082
		var stalk := _add_cyl(group, p, r * 0.88, r, 4.6, _bamboo_mat, false)
		stalk.rotation_degrees.z = -2.2 if idx % 3 == 0 else (1.8 if idx % 3 == 1 else 0.0)
		for ny: float in [1.1, 2.0, 2.9, 3.7]:
			_add_cyl(group, Vector3(p.x, ny, p.z), r * 1.15, r * 1.15, 0.045, _bamboo_node_mat, false)


func _build_braziers_group() -> void:
	var group := Node3D.new()
	group.name = "BraziersGroup"
	group.visible = false
	add_child(group)
	_theme_groups["braziers"] = group

	for side: float in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.position = Vector3(2.95 * side, 0.0, -2.55)
		group.add_child(holder)

		_add_cyl(holder, Vector3(0.0, 0.22, 0.0), 0.22, 0.30, 0.44, _frame_mat)
		_add_cyl(holder, Vector3(0.0, 0.56, 0.0), 0.40, 0.24, 0.26, _frame_mat)
		_add_cyl(holder, Vector3(0.0, 0.70, 0.0), 0.34, 0.32, 0.05, _ember_mat, false)

		var fire_light := OmniLight3D.new()
		fire_light.position = Vector3(0.0, 0.92, 0.0)
		fire_light.shadow_enabled = false
		fire_light.omni_range = 4.2
		fire_light.light_energy = 0.85
		fire_light.light_color = Color("ff6024")
		holder.add_child(fire_light)


func _build_gold_trim_group() -> void:
	var group := Node3D.new()
	group.name = "GoldTrimGroup"
	group.visible = false
	add_child(group)
	_theme_groups["gold_trim"] = group

	# Golden cornice strip along back wall eaves & wainscot trim
	_add_box(group, Vector3(0.0, 3.92, -3.17), Vector3(13.4, 0.09, 0.06), _gold_mat, false)
	_add_box(group, Vector3(0.0, 0.86, -3.24), Vector3(13.0, 0.06, 0.05), _gold_mat, false)

	# Golden pillar capitals & floor base collars
	for p: Vector3 in [Vector3(-5.6, 3.84, -3.1), Vector3(5.6, 3.84, -3.1), Vector3(-6.4, 3.84, 0.0), Vector3(6.4, 3.84, 0.0)]:
		_add_box(group, p, Vector3(0.44, 0.14, 0.44), _gold_mat, false)
		_add_box(group, Vector3(p.x, 0.26, p.z), Vector3(0.42, 0.08, 0.42), _gold_mat, false)

	# Golden mat corner accents
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_box(group, Vector3(4.33 * sx, 0.011, 2.13 * sz), Vector3(0.32, 0.016, 0.12), _gold_mat, false)
			_add_box(group, Vector3(4.33 * sx, 0.011, 2.13 * sz), Vector3(0.12, 0.016, 0.32), _gold_mat, false)


func apply_theme(index: int) -> Dictionary:
	current_index = clampi(index, 0, THEMES.size() - 1)
	var t: Dictionary = THEMES[current_index]

	_floor_a_mat.albedo_color = t.floor_a
	_floor_b_mat.albedo_color = t.floor_b
	_mat_surface_mat.albedo_color = t.mat
	_paper_mat.albedo_color = t.paper
	_paper_mat.emission = t.paper
	_frame_mat.albedo_color = t.frame
	_banner_mat.albedo_color = t.banner
	_lantern_mat.albedo_color = t.lantern
	_dust_mat.albedo_color = t.dust

	for light in _lantern_lights:
		light.light_color = t.lantern

	var active_groups: Array = t.get("groups", [])
	for g_name in _theme_groups:
		var node: Node3D = _theme_groups[g_name]
		node.visible = g_name in active_groups

	if _shoji_paper_group:
		_shoji_paper_group.visible = not ("bamboo" in active_groups)

	return t
