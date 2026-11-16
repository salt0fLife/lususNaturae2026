extends Node3D
@onready var camera_handler = $camera_handler
var camera_handler_vel = Vector3.ZERO
var camera_handler_desired_offset = Vector3(0.0,1.33,0.0)
@export var camera_return_strength = 1.0
@export var camera_return_damp = 2.0

func step_sound(groups:Array,indx:int) -> void:
	return

func get_floor_groups() -> Array:
	return []

func _process(delta):
	camera_handler.position += camera_handler_vel*delta
	camera_handler_vel += (camera_handler_desired_offset-camera_handler.position)*delta*camera_return_strength
	camera_handler_vel -= camera_handler_vel * delta*camera_return_damp
