@tool
extends Node

@onready var skeleton = $"../kavaj_bt_01/metarig_001/Skeleton3D"
@export var current_animation = ""

func set_bone_rot(bone:StringName,axis:Vector3,rot:float) -> void:
	var ind = skeleton.find_bone(bone)
	skeleton.set_bone_pose_rotation(ind,skeleton.get_bone_pose_rotation(ind) * Quaternion(axis,rot))

func add_bone_rot(bone:StringName,axis:Vector3,rot:float) -> void:
	var ind = skeleton.find_bone(bone)
	var pose = skeleton.get_bone_global_pose_no_override(ind)
	#pose += Transform3D(Vector3(1.0,0.0,0.0),Vector3(0.0,1.0,0.0),Vector3(0.0,0.0,1.0),Vector3.ZERO).rotated(axis,rot)#Quaternion(axis,rot)
	pose = pose.rotated_local(axis,rot)
	
	#skeleton.set_bone_pose_rotation(ind,skeleton.get_bone_pose_rotation(ind) + Quaternion(axis,rot))
	skeleton.set_bone_global_pose_override(ind,pose,1.0,false)

func set_bone_pos(bone:StringName,val:Vector3) -> void:
	var pos = val
	var ind = skeleton.find_bone(bone)
	skeleton.set_bone_pose_position(ind,pos)


func _process(delta):
	match current_animation:
		"idle_empty" : idle(delta)
		"walk_empty" : idle(delta)
		_: idle(delta)

@export var look_dir:Vector2 = Vector2.ZERO

func idle(delta :float) -> void:
	var e_ld = look_dir #effective look_dir
	set_bone_pos("eye.L",Vector3(e_ld.x*0.01,-e_ld.y*0.005,-(e_ld.x)*0.002)+Vector3(0.04,0.075,0.1))
	set_bone_pos("eye.R",Vector3(e_ld.x*0.01,-e_ld.y*0.005,+(e_ld.x)*0.002)+Vector3(-0.04,0.075,0.1))
	e_ld *= 0.6
	
	e_ld.x *= 1.0-(abs(e_ld.y)*0.75)
	e_ld.y += 0.2*(abs(look_dir.x))
	set_bone_rot("head",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.15)
	set_bone_rot("spine.005",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.15)
	set_bone_rot("spine.004",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.1)
	set_bone_rot("spine.003",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.05)
	set_bone_rot("spine.002",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.05)
	set_bone_rot("spine.001",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.05)
	set_bone_rot("upper_arm.L",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.12)
	set_bone_rot("upper_arm.R",Vector3(1.0,0.0,0.0),e_ld.y*PI*0.12)
	
	
	set_bone_rot("head",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("head",Vector3(0.0,0.0,1.0),-e_ld.x*PI*0.05)
	set_bone_rot("spine.005",Vector3(0.0,0.0,1.0),-e_ld.x*PI*0.05)
	set_bone_rot("spine.005",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("spine.004",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("spine.003",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("spine.002",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.05)
	set_bone_rot("spine.001",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.05)
	
	set_bone_rot("upper_arm.L",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("upper_arm.R",Vector3(0.0,1.0,0.0),e_ld.x*PI*0.1)
	set_bone_rot("upper_arm.L",Vector3(0.0,0.0,1.0),e_ld.x*PI*0.01+abs(e_ld.y*PI*0.05))
	set_bone_rot("upper_arm.R",Vector3(0.0,0.0,1.0),-e_ld.x*PI*0.01-abs(e_ld.y*PI*0.05))
	
	
	set_bone_rot("spine",Vector3(1.0,0.0,0.0),-e_ld.y*PI*0.01)
	
