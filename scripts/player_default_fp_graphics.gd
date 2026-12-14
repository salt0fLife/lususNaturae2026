extends Node3D
@onready var cameraHandler = $camera_handler
@onready var camera = $camera_handler/senses_camera
@onready var thirdPerson = $third_person
@onready var hands = $camera_handler/hands
var camera_handler_vel = Vector3.ZERO
var camera_handler_desired_offset = Vector3(0.0,1.33,0.0)
@export var camera_return_strength = 1.0
@export var camera_return_damp = 2.0

func step_sound(groups:Array,indx:int) -> void:
	return

func get_floor_groups() -> Array:
	return []

##hands and camera movement
var camera_rot_vel : Vector3 = Vector3.ZERO
var hands_rot_vel : Vector3 = Vector3.ZERO
var hands_pos_vel : Vector3 = Vector3.ZERO
var desired_camera_pos : Vector3 = Vector3.ZERO
var desired_camera_rot : Vector3 = Vector3.ZERO
@export var hands_return_power = 275.0
@export var hands_return_damp = 18.0
@export var hands_rot_return_power = 150.0
@export var hands_rot_return_damp = 15.0
@export var hands_rot_lag_power = 1.0
@onready var last_frame_camera_rot = Vector2(rotation.y, cameraHandler.rotation.x)
var first_active_frame = true


var current_perspective = 0 #0 = fp, 1 = tp, 2 = tp backfacing

func _process(delta):
	
	
	
	cameraHandler.position += camera_handler_vel*delta
	camera_handler_vel += (camera_handler_desired_offset-cameraHandler.position)*delta*camera_return_strength
	camera_handler_vel -= camera_handler_vel * delta*camera_return_damp
	
	##
	camera.position = lerp(camera.position, desired_camera_pos, delta*4.0)
	
	
	
	camera_rot_vel += (desired_camera_rot - camera.rotation) *delta #-camera_bone.rotation)* delta
	camera_rot_vel -= camera_rot_vel * delta * 10.0
	camera.rotation += camera_rot_vel
	
	var camera_rot = Vector2(rotation.y, cameraHandler.rotation.x)
	
	var dif = (camera_rot - last_frame_camera_rot)*hands_rot_lag_power
	
	if first_active_frame:
		dif = Vector2.ZERO
		first_active_frame = false
	else:
		speed_appeal(delta)
	
	hands.rotation.y += dif.x*0.2*0.25 #looks better for some reason
	hands.rotation.x -= dif.y*0.2
	hands.position.x += dif.x*0.1
	hands.position.y += dif.y*0.1
	
	last_frame_camera_rot = camera_rot
	
	hands.position.x = clamp(hands.position.x, -0.1,0.1)
	hands.position.y = clamp(hands.position.y, -0.1,0.1)
	
	hands_pos_vel += (Vector3(0.0,-0.05,0.14)-hands.position)*delta*hands_return_power
	hands_pos_vel -= hands_pos_vel*delta*hands_return_damp
	hands.position += hands_pos_vel * delta
	
	hands_rot_vel -= hands.rotation*delta *hands_rot_return_power
	hands_rot_vel -= hands_rot_vel*delta*hands_rot_return_damp
	hands.rotation += hands_rot_vel * delta
	
	hands.rotation.x = clamp(hands.rotation.x,-PI*0.1,PI*0.1)
	hands.rotation.y = clamp(hands.rotation.y,-PI*0.1,PI*0.1)

func speed_appeal(delta:float) -> void:
	
	
	pass
