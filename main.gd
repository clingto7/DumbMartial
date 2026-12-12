extends Node3D

var fighters := []

func _ready() -> void:
	add_child(preload("res://arena.gd").new())
	for i in 2:
		var fighter := preload("res://fighter.gd").new()
		add_child(fighter)
		fighter.setup(i == 0)
		fighters.append(fighter)
	restart()

func restart() -> void:
	for i in 2:
		fighters[i].position = Vector3(-0.86 if i == 0 else 0.86, 0, 0)
		fighters[i].look_at(Vector3.ZERO)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		restart()
