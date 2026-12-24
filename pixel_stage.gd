extends Node
## Toggleable 3D-to-pixel post-processing stage attached to the active Camera3D.

const PIXEL_SHADER := preload("res://shaders/pixel_dojo.gdshader")

var enabled: bool = true
var _quad: MeshInstance3D
var _mat: ShaderMaterial
var _camera: Camera3D
var _impact_timer: float = 0.0
var _impact_max: float = 0.05
var _impact_invert: bool = false
var _chroma_timer: float = 0.0
var _chroma_max: float = 0.10


func _ensure_material() -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = PIXEL_SHADER
		_mat.render_priority = Material.RENDER_PRIORITY_MIN


func attach(camera: Camera3D) -> void:
	if camera == null:
		return
	_ensure_material()
	_camera = camera

	if not is_instance_valid(_quad):
		var quad_mesh := QuadMesh.new()
		quad_mesh.size = Vector2(2.0, 2.0)

		_quad = MeshInstance3D.new()
		_quad.name = "PixelDojoQuad"
		_quad.mesh = quad_mesh
		_quad.extra_cull_margin = 16384.0
		_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_quad.material_override = _mat
		_quad.visible = false
		camera.add_child(_quad)
	elif _quad.get_parent() != camera:
		_quad.reparent(camera, false)
	set_enabled(enabled)


func set_enabled(value: bool) -> void:
	enabled = value
	if is_instance_valid(_quad):
		_quad.visible = value
	if is_instance_valid(_camera) and DisplayServer.get_name() != "headless":
		var vp: Viewport = _camera.get_viewport()
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED if value else Viewport.MSAA_2X


func toggle() -> bool:
	set_enabled(not enabled)
	return enabled


func set_slowmo(weight: float) -> void:
	_ensure_material()
	_mat.set_shader_parameter("slowmo_weight", clampf(weight, 0.0, 1.0))


func set_grade(theme: Dictionary) -> void:
	_ensure_material()
	if theme.has("outline"):
		_mat.set_shader_parameter("outline_color", theme.outline)
	if theme.has("grade_shadow"):
		_mat.set_shader_parameter("grade_shadow", theme.grade_shadow)
	if theme.has("grade_light"):
		_mat.set_shader_parameter("grade_light", theme.grade_light)


func trigger_impact_flash(duration: float = 0.036, invert: bool = false, chroma_dur: float = 0.11) -> void:
	_ensure_material()
	_impact_timer = maxf(_impact_timer, duration)
	_impact_max = maxf(duration, 0.001)
	_impact_invert = invert
	_chroma_timer = maxf(_chroma_timer, chroma_dur)
	_chroma_max = maxf(chroma_dur, 0.001)
	_mat.set_shader_parameter("impact_flash", 0.92 if invert else 0.72)
	_mat.set_shader_parameter("impact_invert", 1.0 if invert else 0.0)
	_mat.set_shader_parameter("chroma_shift", 1.0 if invert else 0.65)


func clear_impact() -> void:
	_impact_timer = 0.0
	_chroma_timer = 0.0
	_impact_invert = false
	if _mat:
		_mat.set_shader_parameter("impact_flash", 0.0)
		_mat.set_shader_parameter("impact_invert", 0.0)
		_mat.set_shader_parameter("chroma_shift", 0.0)


func step(dt: float) -> void:
	if not _mat or dt <= 0.0:
		return
	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - dt)
		var f := clampf(_impact_timer / _impact_max, 0.0, 1.0)
		# Crisp 1-2 frame snap: hold bright then drop cleanly.
		var w := (0.92 if _impact_invert else 0.72) if f > 0.35 else (f / 0.35) * 0.45
		_mat.set_shader_parameter("impact_flash", w if _impact_timer > 0.0 else 0.0)
		if _impact_timer <= 0.0:
			_mat.set_shader_parameter("impact_invert", 0.0)
	if _chroma_timer > 0.0:
		_chroma_timer = maxf(0.0, _chroma_timer - dt)
		var c := clampf(_chroma_timer / _chroma_max, 0.0, 1.0)
		_mat.set_shader_parameter("chroma_shift", c * c)
