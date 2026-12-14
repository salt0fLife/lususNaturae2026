@tool
extends Node3D

@export var current_animation = "idle"

@onready var anim = $kavaj_bt_01/AnimationPlayer

@onready var skeleton_adjustment = $skeleton_adjustment

var last_anim = ""
func _process(delta):
	if current_animation != last_anim:
		if anim.current_animation != current_animation:
			if anim.has_animation(current_animation):
				anim.play(current_animation,0.1)
			else:
				printerr("invalid character animation state")
		skeleton_adjustment.current_animation = current_animation
		last_anim = current_animation
	
	skeleton_adjustment.look_dir = look_dir

@export var look_dir:Vector2 = Vector2.ZERO

func update_equipment_graphics(equipment : Array) -> void:
	for e in equipment:
		if !e.is_empty():
			print("added graphics for " + str(e[0]))
