extends Node3D
@onready var cameraHandler = $camera_handler
@onready var camera = $camera_handler/senses_camera
@onready var thirdPerson = $third_person
@onready var hands = $camera_handler/hands
var camera_handler_vel = Vector3.ZERO
var camera_handler_desired_offset = Vector3(0.0,1.33,0.0)
@export var camera_return_strength = 1.0
@export var camera_return_damp = 2.0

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

@onready var floor_check = $"../floor_check"
@onready var audio_player = $"../step_sounds"
func step_sound(groups = [], level:int = 0) -> void:
	for g in groups:
		if Global.surface_lookup.has(g):
			var info = Global.surface_lookup[g]
			var sound = Global.surface_step_sounds[info[Global.STEP_SOUNDS]][0].pick_random()
			audio_player.stream = load(sound)
			audio_player.play()
			return
	#did not find so use default
	var sound = Global.surface_step_sounds[Global.surface_lookup["default"][Global.STEP_SOUNDS]][0].pick_random()
	audio_player.stream = load(sound)
	audio_player.play()
	pass

var val = 0.0
var step = 0.0
@export var walking_speed_mult = 1.0
func walking(delta, velocity) -> void:
	var walking_speed = Vector2(velocity.x,velocity.z).length()/4.0
	
	val += delta * 1.0 * walking_speed_mult *walking_speed
	var strength = 0.25
	if val > 1.0:
		val -= 1.0
		step = 0.5
	if val*2.0 > step:
		step += 1.0
		if floor_check.is_colliding():
			var hit = floor_check.get_collider()
			var groups = hit.get_groups()
			step_sound(groups)
	#camera.position.x = lerp(camera.position.x, sin(val*PI), delta*8.0)
	hands.position.x += delta * sin(val*PI*2.0) * strength
	hands.position.y += delta * sin((val*PI*4.0)+PI*0.5) * strength
	camera.rotation.y -= delta * sin(val*PI*2.0) * strength * PI*0.01
	pass
