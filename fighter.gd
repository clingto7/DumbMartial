extends Node3D

var body := Node3D.new()
var chest := Node3D.new()
var fingers: Array[Node3D] = []
var last_reaction := ""
var impact_tick := 0.0
const Beat = preload("res://beat.gd")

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
	body.add_child(chest)
	body.position.y = 0.82
	part(body,Vector3.ZERO,Vector3(.42,.23,.32),ink)
	part(chest,Vector3(0,.27,0),Vector3(.39,.44,.29),tint.darkened(.28))
	part(chest,Vector3(0,.47,0),Vector3(.5,.26,.34),tint)
	part(chest,Vector3(0,.1,0),Vector3(.45,.08,.34),Color.WHITE)
	part(chest,Vector3(0,.78,-.05),Vector3(.33,.36,.32),ink)
	part(chest,Vector3(0,.8,-.19),Vector3(.34,.086,.08),Color.WHITE)
	part(chest,Vector3(0,.9,-.05),Vector3(.355,.074,.35),tint)
	for side in [-1,1]:
		var arm := pivot(chest,Vector3(side*.31,.5,0))
		var elbow := pivot(arm,Vector3(0,-.36,0))
		part(arm,Vector3(0,-.14,0),Vector3(.17,.38,.18),ink)
		part(arm,Vector3.ZERO,Vector3(.2,.18,.21),tint)
		part(elbow,Vector3(0,-.16,0),Vector3(.15,.33,.16),tint)
		part(elbow,Vector3(0,-.32,0),Vector3(.17,.07,.18),Color.WHITE)
		var hand := pivot(elbow,Vector3(0,-.43,0))
		part(hand,Vector3.ZERO,Vector3(.18,.19,.18),ink)
		for digit in 4:
			var finger := pivot(hand, Vector3((digit - 1.5) * .046, -.07, 0))
			part(finger, Vector3(0, -.07, 0), Vector3(.038, .14, .065), tint)
			fingers.append(finger)
		arms.append([arm,elbow,hand])
		var leg := pivot(body,Vector3(side*.125,0,0))
		var knee := pivot(leg,Vector3(0,-.45,0))
		part(leg,Vector3(0,-.205,0),Vector3(.22,.46,.25),ink)
		part(knee,Vector3(0,-.18,0),Vector3(.18,.39,.2),tint.darkened(.22))
		var foot := part(knee,Vector3(0,-.39,-.06),Vector3(.21,.15,.34),ink)
		legs.append([leg,knee,foot])
	pose("", "Stable", 0.0, "")


# Arm keys are shoulder pitch, elbow flexion and outward flare in radians.
func pose(move: String, posture: String, tick: float, reaction: String) -> void:
	var forward := 1.0 if posture == "Forward" else 0.0
	var unstable := 1.0 if posture == "Off-Balance" else 0.0
	var hip := Vector3(.08 * unstable, .79 - .09 * unstable, -.09 * forward)
	var tilt := Vector3(-.12 - .18 * forward + .25 * unstable, .14, .29 * unstable)
	var rear := Vector3(.44, 2.15, -.17)
	var lead := Vector3(.93, 1.69, .14)
	var load := 1.0 - smoothstep(7, 16, tick)
	var settle := 1.0 - smoothstep(30, 45, tick)
	var open := 1.0 - smoothstep(2, 10, tick) if move != "" else 0.0
	var kick := 0.0
	var arc := 0.0
	var stride := 0.0
	var lift := 0.0
	var side := 0.0
	match move:
		Beat.JAB:
			var jab := smoothstep(9, 18, tick) * (1.0 - smoothstep(20, 33, tick))
			tilt.y -= .5 * load
			rear = rear.lerp(Vector3(1.09, 1.28, -.2), load)
			lead = lead.lerp(Vector3(-.21, 1.98, .36), load)
			hip = hip.lerp(Vector3(0, .68, -.44), jab)
			tilt = tilt.lerp(Vector3(-.37, .44, 0), jab)
			lead = lead.lerp(Vector3(1.88, .08, .03), jab)
			stride = .35 * jab
		Beat.SWEEP:
			var coil := 1.0 - smoothstep(12, 24, tick)
			kick = smoothstep(13, 26, tick) * (1.0 - smoothstep(28, 40, tick))
			arc = .63 * cos(PI * smoothstep(15, 37, tick)) * kick
			hip = hip.lerp(Vector3(-.09, .61, .04), coil)
			hip = hip.lerp(Vector3(-.04, .54, -.39), kick)
			tilt = tilt.lerp(Vector3(-.41, -.47, -.2), coil)
			tilt = tilt.lerp(Vector3(.29, .59, .42), kick)
			rear = rear.lerp(Vector3(.64, 1.85, -.54), settle)
			lead = lead.lerp(Vector3(.29, .38, 1.14), settle)
		Beat.GUARD, Beat.HASTY:
			var guard := settle
			if move == Beat.HASTY:
				guard *= smoothstep(1, 13, tick) * .8
			rear = rear.lerp(Vector3(.72, 2.35, .29), guard)
			lead = lead.lerp(Vector3(.76, 2.36, -.29), guard)
			hip.y -= .09 * guard
			tilt.y *= 1.0 - guard
			open = guard
		Beat.STEP:
			lift = 1.0 - smoothstep(4, 13, tick)
			stride = .21 * smoothstep(2, 11, tick) * settle
			tilt.x -= .32 * settle
			rear = rear.lerp(Vector3(1.5, 1.02, -.12), settle)
			lead = lead.lerp(Vector3(-.54, 1.3, .31), settle)
		"Left", "Right":
			side = (-1.0 if move == "Left" else 1.0) * (1.0 - smoothstep(10, 24, tick))
			tilt.z -= .39 * side
			hip.x += side * .12
			hip.y -= .11 * absf(side)
			if side < 0:
				rear = rear.lerp(Vector3(.74, .44, -1.25), -side)
			else:
				lead = lead.lerp(Vector3(.74, .44, 1.25), side)

	if tick < 1.0:
		var breath := sin(PI * tick)
		hip.y -= .035 * breath
		lead.x -= .13 * breath
		rear.y += .1 * breath

	if reaction != last_reaction:
		last_reaction = reaction
		impact_tick = tick
	var recoil := (1.0 - smoothstep(1, 14, tick - impact_tick)) * (1.0 - smoothstep(39, 45, tick))
	if reaction == "Parried Off-Balance":
		tilt += Vector3(-.36, .44, -.41) * recoil
		lead.z += recoil
	elif reaction != "":
		var force := recoil * float({"Guard Break": 1.0, "Clean Hit": .68}.get(reaction, .28))
		tilt += Vector3(.79, -.35, .18) * force
		hip.z += .14 * force
		rear.z -= force
		lead.z += force

	body.position = hip
	chest.rotation = tilt
	for i in 2:
		var key := rear if i == 0 else lead
		arms[i][0].rotation = Vector3(key.x, -.14 if i == 1 else .14, key.z)
		arms[i][1].rotation.x = key.y
		var sign_x := float(2 * i - 1)
		var ankle := Vector3(.17 * sign_x, .08, -.23 * sign_x)
		ankle.x += side * .2
		ankle.z -= stride
		if i == 1:
			ankle += Vector3(0, .31, -.18) * lift
			ankle = ankle.lerp(Vector3(.05 + arc, .16, -1.14), kick)
		_place_leg(i, ankle, kick if i == 1 else 0.0)
	for i in fingers.size():
		fingers[i].rotation = Vector3(1.9 * (1.0 - open), 0, (i % 4 - 1.5) * .18 * open)


# Solve the knee in a forward-facing plane to keep planted feet on the floor.
func _place_leg(i: int, ankle: Vector3, kick: float) -> void:
	var thigh: Node3D = legs[i][0]
	var shin: Node3D = legs[i][1]
	var foot: Node3D = legs[i][2]
	var delta := ankle - body.position - thigh.position
	var length := clampf(delta.length(), .07, .84)
	var axis := delta.normalized()
	var along := (.45 * .45 - .39 * .39 + length * length) / (2 * length)
	var bend := Vector3.FORWARD.slide(axis).normalized()
	var knee := axis * along + bend * sqrt(maxf(0, .45 * .45 - along * along))
	thigh.quaternion = Quaternion(Vector3.DOWN, knee.normalized())
	shin.basis = thigh.basis.inverse() * Basis(Quaternion(Vector3.DOWN, (axis * length - knee).normalized()))
	foot.basis = (thigh.basis * shin.basis).inverse() * Basis(Vector3.RIGHT, -.23 * kick)
	foot.position = Vector3.DOWN * .39 + foot.basis * Vector3.FORWARD * (.06 + .08 * kick)
