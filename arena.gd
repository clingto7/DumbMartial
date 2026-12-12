extends Node3D

func block(at: Vector3, size: Vector3, color: Color) -> void:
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

func _ready() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.25
	camera.position = Vector3(0, 8, 15)
	camera.look_at(Vector3(0, 0.32, 0))
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("101624")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("c2d7ff")
	world.environment.ambient_light_energy = 0.55
	add_child(world)
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-55,-35,0)
	light.shadow_enabled = true
	light.light_energy = 1.3
	block(Vector3(0,-0.18,0), Vector3(10.6,0.35,5.4),Color("31405a"))
	for i in range(-10,11):
		block(Vector3(i*0.5,0,0),Vector3(0.012,0.008,4.8), Color("52627b"))
	for i in range(-4,5):
		block(Vector3(0,0,i*0.5),Vector3(10,0.008,0.012),Color("52627b"))
	for side in [-1,1]:
		var accent := Color("45dace") if side < 0 else Color("ff785a")
		block(Vector3(5.15*side,0.12,0),Vector3(0.27,0.25,5.4),accent)
		block(Vector3(0,0.05,2.55*side),Vector3(10,0.1,0.23),Color("78859a"))
		block(Vector3(0.85*side,0.006,0),Vector3(0.055,0.01,1.05),accent)
		for z in [-1,1]:
			block(Vector3(5.12*side,0.29,2.52*z),Vector3(0.36,0.59,0.36),accent)
			block(Vector3(0,0.006,2.37*z),Vector3(10,0.01,0.04),Color("e1e1cf"))
	for i in 64:
		var angle := TAU*i/64
		block(Vector3(sin(angle),0.006,cos(angle))*1.6,Vector3(0.16,0.01,0.033),Color("bcc9d7"))
		get_child(-1).rotation.y = angle
