extends Node
## Toggleable 3D-to-pixel post-processing stage attached to the active Camera3D.

const PIXEL_SHADER := preload("res://shaders/pixel_dojo.gdshader")

var enabled: bool = false
var _quad: MeshInstance3D
var _mat: ShaderMaterial
var _camera: Camera3D


func _ensure_material() -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = PIXEL_SHADER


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
