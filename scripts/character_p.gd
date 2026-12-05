@tool
extends Node3D

@export var animation_state = "idle"
@export var animated = true
@export var walk_speed = 1.0
@export var animation_speed = 1.0
@export var walk_angle = 0.0
@export var walk_tilt = 0.0
@export var crouching = 0.0
@export var head_angle = Vector2(0.0,0.0)
@export var idle_energy = 1.0
@export var falling = 0.0


@export var eye_lids = Vector2(0.5,0.5)
@export var eye_pos = Vector2(0.0,0.0)
@export var eye_taper = 0.0
@export var eye_scale = 1.0
@export var blink = 0.0
@export var time_between_blinks = 10.0
@export var blink_speed = 20.0
@export var smile_addition:float = 0.0
@export var stride_mult = 1.0


signal step

var right_stepped = false
#var leg_bones = [1,2,3,4]

@onready var bone_paths = [
	#"spine.002",
	#"thigh.L",
	#"shin.L",
	#"thigh.R",
	#"shin.R",
	#"neck",
	#"upper_arm.L",
	#"forarm.L",
	#"upper_arm.R",
	#"forarm.R"
	
	#$root/chestBase,
	#$root/chestBase/hip_L, #1
	#$root/chestBase/hip_L/knee_L, #2
	#$root/chestBase/hip_R, #3
	#$root/chestBase/hip_R/knee_R, #4
	#$root/chestBase/neck,
	#$root/chestBase/shoulder_L, #6
	#$root/chestBase/shoulder_L/elbowL, #7
	#$root/chestBase/shoulder_R, #8
	#$root/chestBase/shoulder_R/elbowR, #9
	$root/chestBase,
	$root/chestBase/hip_L,
	$root/chestBase/hip_L/knee_L,
	$root/chestBase/hip_R,
	$root/chestBase/hip_R/knee_R,
	$root/chestBase/neck,
	$root/chestBase/shoulder_L,
	$root/chestBase/shoulder_L/elbow_L,
	$root/chestBase/shoulder_R,
	$root/chestBase/shoulder_R/elbow_R,
	
]

const bone_names = [
	"torso",
	"hip_L",
	"knee_L",
	"hip_R",
	"knee_R",
	"neck",
	"shoulder_L",
	"elbowL",
	"shoulder_R",
	"elbowR",
]

const x_y_rot_only = [
	5,# 11, 12
]

const x_rot_only = [
	2, 4, 7, 9
]

const pos_and_rot_only = [
	0, 1, 3, 6, 8,# 10
]

@onready var skeleton = $kavaj_basic/metarig/Skeleton3D
var time = 0.0
var blink_time = 0.0
func _process(delta):
	if time > 64.0 * PI:
		time -= 64.0*PI
	if animated:
		match animation_state:
			"walk":
				walk(delta, walk_speed, animation_speed, walk_angle, walk_tilt, crouching, head_angle, falling, stride_mult)
			"idle":
				idle(delta, idle_energy, walk_tilt, crouching, head_angle, falling,resist_dir)
			#"fly":
				#fly(delta, animation_speed, crouching, head_angle, walk_angle, walk_speed)
			#"idle_weapon":
				#idle_weapon(delta, idle_energy, walk_tilt, crouching, head_angle, falling,resist_dir)
			#"walk_weapon":
				#walk_weapon(delta, walk_speed, animation_speed, walk_angle, walk_tilt, crouching, head_angle, falling, stride_mult)
			#"idle_staff":
				#idle_staff(delta, idle_energy, walk_tilt, crouching, head_angle, falling,resist_dir)
			#"walk_staff":
				#walk_staff(delta, walk_speed, animation_speed, walk_angle, walk_tilt, crouching, head_angle, falling, stride_mult)
		#handle_arm_anims(delta)
	#if save_pose:
		#save_pose_transforms()
		#save_pose = false
	#if apply_load_pose:
		#var pose = load_file("player_poses/" + folder_name + "/", pose_name + ".dat")
		#if pose != null:
			#apply_pose(pose)
		#apply_load_pose = false
	#pass

func set_bone_rot(bone:int,axis:Vector3,rot:float) -> void:
	var ind = skeleton.find_bone(bone_paths[bone])
	skeleton.set_bone_pose_rotation(ind,Quaternion(axis,rot))
	pass

func set_bone_pos(bone:int,dir:Vector3,val:float) -> void:
	var pos = val*dir
	var ind = skeleton.find_bone(bone_paths[bone])
	skeleton.set_bone_pose_position(ind,pos)


func walk(delta, mult = 1.0, speed = 1.0, angle = 0.0, tilt_in = 0.0, crouching = 0.0, head_angle = Vector2(0.0,0.0), fall = 0.0, stride = 1.0):
	time += delta * (mult + (1.0-mult)*0.9) * (speed + (abs(mult)-3.0)*0.125)
	if mult > 3.0:
		mult = 3.0
	stride = stride - abs(mult)*0.5 + 0.5
	if stride < 1.0:
		stride = 1.0
	head_angle.x = head_angle.x * 0.8
	var tilt = tilt_in * mult + sin(time*16+0.1)*0.05*(abs(mult)-0.8) + 0.05*(abs(mult)-0.8)
	bone_paths[0].position.z = sin(time*16-PI*0.5)*0.002*mult - crouching*0.5
	bone_paths[0].position.y = sin(time*16+PI*0.05)*0.008*pow(mult+crouching,2) - 0.2*abs(tilt) - crouching*1.1 - abs(head_angle.x * 0.025) + falling*0.1 + sin(time*16.0+PI*0.4)*(stride-1.0)*0.05-stride*0.01
	bone_paths[0].rotation.x = tilt + crouching * 3.0 + head_angle.x*(1.0/3.0)
	bone_paths[0].rotation.y = (angle-head_angle.y) * 0.5 + sin(time*8)*0.05
	angle = head_angle.y + angle
	bone_paths[0].rotation.z = -((angle) * tilt_in)*(walk_speed-0.5)
	bone_paths[1].rotation.x = sin(time*8)*0.5*mult*stride+(1.0-stride)*0.25 - tilt - (crouching * 8.0) - head_angle.x*(1.0/3.0)
	bone_paths[1].rotation.y = angle*0.5 - sin(time*8)*0.05 + crouching
	bone_paths[1].rotation.z = sin(time*8-PI*0.5)*0.025*mult+0.0125 - crouching*angle*3.0
	bone_paths[3].rotation.x = -sin(time*8)*0.5*mult*stride+(1.0-stride)*0.25 - tilt - (crouching * 8.0)  - head_angle.x*(1.0/3.0)
	bone_paths[3].rotation.y = angle*0.5 - sin(time*8*mult)*0.05 - crouching
	bone_paths[3].rotation.z = -sin(time*8-PI*0.5)*0.025*mult+0.0125 - crouching*angle*3.0
	bone_paths[5].rotation.y = -angle*0.5*0.5 - sin(time*8+0.1)*0.05 ##edited for eyes
	bone_paths[5].rotation.x = -(tilt*0.8)+(abs(angle) * tilt)*0.5 + sin(time*16-PI*0.5)*0.01*mult - crouching * 2.0 + head_angle.x*(2.0/3.0)
	bone_paths[2].rotation.x = -sin(time*8+PI*(0.5*clamp(mult, -1.0, 1.0)))*0.3*mult*stride-(1.0-stride)*0.25+PI*(0.09+crouching*0.5) + pow(mult,3)*0.025 + (crouching * 4.0)
	bone_paths[4].rotation.x = sin(time*8+PI*(0.5*clamp(mult, -1.0, 1.0)))*0.3*mult*stride-(1.0-stride)*0.25+PI*(0.09+crouching*0.5) + pow(mult,3)*0.025 + (crouching * 4.0)
	bone_paths[6].rotation.x = -sin(time*8)*0.25*mult+PI*0.03 - tilt*0.5 - crouching*2.0  + falling*0.5
	bone_paths[6].rotation.y = angle*0.25  + falling*0.5
	bone_paths[7].rotation.x = -sin(time*8+(0.3*mult))*0.2*mult-PI*0.07-abs(tilt) - falling
	bone_paths[8].rotation.x = sin(time*8)*0.25*mult+PI*0.03 - tilt*0.5 - crouching*2.0  + falling*0.5
	bone_paths[8].rotation.y = angle*0.25  - falling*0.5
	bone_paths[9].rotation.x = sin(time*8+(0.3*mult))*0.2*mult-PI*0.07-abs(tilt)  - falling
	
	bone_paths[6].rotation.z = abs(mult/1.0)*0.075  + falling*0.5
	bone_paths[8].rotation.z = -abs(mult/1.0)*0.075  - falling*0.5
	
	#bounce
	bone_paths[1].position.y = sin(time*8-PI*0.5)*0.025*abs(mult) - 0.282 + 0.025*abs(mult)
	bone_paths[3].position.y = sin(time*8+PI*0.5)*0.025*abs(mult) - 0.282 + 0.025*abs(mult)
	#Vector3(-0.075, -0.282,0.001)
	bone_paths[6].position.y = sin(time*8+PI*0.5)*0.01*mult + 0.241 - 0.01*mult*0.5 - 0.1
	bone_paths[8].position.y = sin(time*8-PI*0.5)*0.01*mult + 0.241 - 0.01*mult*0.5 - 0.1
	#Vector3(0.15,0.241,-0.001)
	
	##eyes
	eye_pos.y = head_angle.x * 0.25
	eye_pos.x = -head_angle.y * 0.25
	blink_time += delta * blink_speed * 0.8
	if blink_time > time_between_blinks*blink_speed:
		blink_time -= time_between_blinks * blink_speed
	if blink_time < PI:
		blink = sin(blink_time)
	else:
		blink = 0.0
	#eye_rot = eye_pos
	#eye_lids = lerp(Vector2(1.05,0.32), Vector2(2.0,0.0), blink)
	#set_eye_param("shader_parameter/eyePos", eye_pos)
	#set_eye_param("shader_parameter/eyeLids", eye_lids)
	#set_eye_param("shader_parameter/eyeTaper", eye_taper)
	#set_eye_param("shader_parameter/eyeScale", eye_scale)
	##
	
	
	##stepping
	if sin(time*8+PI*0.1)*pow(mult,2) > 0.0 and right_stepped:
		right_stepped = false
		emit_signal("step")
	elif sin(time*8+PI*0.1)*pow(mult,2) < 0.0 and !right_stepped:
		right_stepped = true
		emit_signal("step")
	
	pass

@export var resist_dir = Vector2.ZERO
func idle(delta, energy, tilt, crouch, head_angle, fall,res_dir):
	tilt += crouch*6.0 * 3.1 * (2.0/3.0)
	if head_angle.x > 0.0:
		tilt += head_angle.x
		eye_lids = Vector2(1.05, 0.32)
	else:
		eye_lids = Vector2(1.05+head_angle.x*0.35, 0.32)
		tilt += head_angle.x * 0.1
	time += delta * (energy + fall*4.0)
	bone_paths[0].position.y = sin(time*2.0)*0.01*energy-0.01*energy - abs(tilt*0.05) - crouch * 0.25 + fall*0.1
	#set_bone_pos(0,Vector3(0.0,1.0,0.0),sin(time*2.0)*0.01*energy-0.01*energy - abs(tilt*0.05) - crouch * 0.25 + fall*0.1)
	bone_paths[0].position.x = sin(time*1.0+PI*0.5)*0.005*energy
	#set_bone_pos(0,Vector3(1.0,0.0,0.0),sin(time*1.0+PI*0.5)*0.005*energy)
	bone_paths[0].rotation.x = tilt * 0.25
	#set_bone_rot(0,Vector3(1.0,0.0,0.0),tilt * 0.25)
	bone_paths[0].rotation.y = head_angle.y * (1.0/3.0)
	#set_bone_rot(0,Vector3(0.0,1.0,0.0),head_angle.y * (1.0/3.0))
	bone_paths[0].rotation.z = 0.0
	#set_bone_rot(0,Vector3(0.0,0.0,1.0),0.0)
	bone_paths[1].rotation.x = -tilt*0.5*energy + sin(time*2.0)*0.03*energy-0.03 - head_angle.y * 0.05 - falling*0.5
	#set_bone_rot(1,Vector3(1.0,0.0,0.0),-tilt*0.5*energy + sin(time*2.0)*0.03*energy-0.03 - head_angle.y * 0.05 - falling*0.5)
	bone_paths[1].rotation.y = energy*0.1 - head_angle.y * 0.1 + falling*0.5
	bone_paths[1].rotation.z = abs(tilt * head_angle.y)*0.03
	bone_paths[1].position = Vector3(0.075, -0.282, -0.001)
	bone_paths[2].rotation.x = tilt*0.25*energy - sin(time*2.0)*0.03*energy-0.03 + energy * 0.1 + abs(head_angle.y * 0.05) + falling*0.75
	bone_paths[3].rotation.x = -tilt*0.5*energy + sin(time*2.0)*0.03*energy-0.03 + head_angle.y * 0.05 - falling * 0.2
	bone_paths[3].rotation.y =  -energy*0.1 - head_angle.y * 0.1 - falling * 0.25
	bone_paths[3].rotation.z = -abs(tilt * head_angle.y)*0.03
	bone_paths[3].position = Vector3(-0.075, -0.282, -0.001)
	bone_paths[4].rotation.x = tilt*0.25*energy - sin(time*2.0)*0.03*energy-0.03 + energy * 0.1 + abs(head_angle.y * 0.05) + falling*0.3
	bone_paths[5].rotation.x = -tilt * 0.25 + head_angle.x * (2.0/3.0) + abs((head_angle.y * crouch))
	bone_paths[5].rotation.y = head_angle.y * (2.0/3.0) * 0.5 ## edited for eyes
	bone_paths[6].rotation.y = -sin(time*1.0)*0.005*energy + falling*0.5
	bone_paths[6].rotation.z = -sin(time*1.0)*0.025*energy + 0.03* (energy + falling*20.0)
	bone_paths[6].rotation.x = sin(time*2.0)*0.025*energy - 0.03*(energy + falling*10.0)
	bone_paths[7].rotation.x = -sin(time*2.0+PI*0.5)*0.04*energy - 0.06*(energy + falling*20.0)
	bone_paths[8].rotation.y = sin(time*1.0)*0.005*energy - falling*0.5
	bone_paths[8].rotation.z = sin(time*1.0)*0.025*energy - 0.03*(energy + falling*20.0)
	bone_paths[8].rotation.x = sin(time*2.0)*0.025*energy - 0.03*(energy + falling*10.0)
	bone_paths[9].rotation.x = -sin(time*2.0+PI*0.5)*0.04*energy - 0.06*(energy + falling*20.0)
	##resist dir
	bone_paths[0].rotation.x += resist_dir.y*0.5*cos(-head_angle.y)
	bone_paths[0].rotation.z += resist_dir.y*0.5*sin(-head_angle.y)
	
	bone_paths[0].rotation.z += resist_dir.x*0.5*cos(-head_angle.y)
	bone_paths[0].rotation.x += resist_dir.x*0.5*sin(-head_angle.y)
	
	bone_paths[8].position.y = 0.241
	bone_paths[6].position.y = 0.241
	
	
	## eyes
	eye_pos.y = head_angle.x * 0.5
	eye_pos.x = head_angle.y * 0.5
	blink_time += delta * blink_speed
	if blink_time > time_between_blinks*blink_speed:
		blink_time -= time_between_blinks * blink_speed
	if blink_time < PI:
		blink = sin(blink_time)
	else:
		blink = 0.0
	#eye_rot = eye_pos
	#eye_lids = lerp(eye_lids, Vector2(2.0,0.0), blink)
	#set_eye_param("shader_parameter/eyePos", eye_pos)
	#set_eye_param("shader_parameter/eyeLids", eye_lids)
	#set_eye_param("shader_parameter/eyeTaper", eye_taper)
	#set_eye_param("shader_parameter/eyeScale", eye_scale)
	##
	pass
