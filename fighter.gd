extends Node3D

var body := Node3D.new()
var arms := []
var legs := []
var ink := Color("182034")
var tint: Color

func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = at
	return joint

func part(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	node.mesh = box
	parent.add_child(node)
	node.position = at
	return node

func setup(player: bool) -> void:
	tint = Color("22eddb") if player else Color("ff6248")
	add_child(body)
	body.position.y = 0.82
	part(body,Vector3.ZERO,Vector3(.42,.23,.32),ink)
	part(body,Vector3(0,.27,0),Vector3(.39,.44,.29),tint.darkened(.28))
	part(body,Vector3(0,.47,0),Vector3(.5,.26,.34),tint)
	part(body,Vector3(0,.1,0),Vector3(.45,.08,.34),Color.WHITE)
	part(body,Vector3(0,.78,-.05),Vector3(.33,.36,.32),ink)
	part(body,Vector3(0,.8,-.19),Vector3(.34,.086,.08),Color.WHITE)
	part(body,Vector3(0,.9,-.05),Vector3(.355,.074,.35),tint)
	for side in [-1,1]:
		var arm := pivot(body,Vector3(side*.31,.5,0))
		var elbow := pivot(arm,Vector3(0,-.36,0))
		part(arm,Vector3(0,-.14,0),Vector3(.17,.38,.18),ink)
		part(arm,Vector3.ZERO,Vector3(.2,.18,.21),tint)
		part(elbow,Vector3(0,-.16,0),Vector3(.15,.33,.16),tint)
		part(elbow,Vector3(0,-.32,0),Vector3(.17,.07,.18),Color.WHITE)
		var hand := pivot(elbow,Vector3(0,-.43,0))
		part(hand,Vector3.ZERO,Vector3(.18,.19,.18),ink)
		arms.append([arm,elbow,hand])
		var leg := pivot(body,Vector3(side*.125,0,0))
		var knee := pivot(leg,Vector3(0,-.45,0))
		part(leg,Vector3(0,-.205,0),Vector3(.22,.46,.25),ink)
		part(knee,Vector3(0,-.18,0),Vector3(.18,.39,.2),tint.darkened(.22))
		var foot := part(knee,Vector3(0,-.39,-.06),Vector3(.21,.15,.34),ink)
		foot.rotation.x = .34 - side*.46
		legs.append([leg,knee])
		arm.rotation.x = .6 + side*.25
		elbow.rotation.x = 2.0
		leg.rotation.x = .34 + side*.46
		knee.rotation.x = -.68
