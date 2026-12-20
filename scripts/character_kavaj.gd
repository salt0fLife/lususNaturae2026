@tool
extends Node3D

@export var current_animation := "idle_empty"
@export var speed = 1.0

@onready var anim = $kavaj_bt_01/AnimationPlayer

@onready var skeleton_adjustment = $skeleton_adjustment
@onready var skeleton = $kavaj_bt_01/metarig_001/Skeleton3D

@onready var pieces = [
	$kavaj_bt_01/metarig_001/Skeleton3D/head,
	$kavaj_bt_01/metarig_001/Skeleton3D/neck,
	$kavaj_bt_01/metarig_001/Skeleton3D/arm_L,
	$kavaj_bt_01/metarig_001/Skeleton3D/arm_R,
	$kavaj_bt_01/metarig_001/Skeleton3D/body,
	$kavaj_bt_01/metarig_001/Skeleton3D/chest,
	$kavaj_bt_01/metarig_001/Skeleton3D/ears,
	$kavaj_bt_01/metarig_001/Skeleton3D/eyes,
	$kavaj_bt_01/metarig_001/Skeleton3D/hand_L,
	$kavaj_bt_01/metarig_001/Skeleton3D/hand_R,
	$kavaj_bt_01/metarig_001/Skeleton3D/hips,
	$kavaj_bt_01/metarig_001/Skeleton3D/legs,
	$kavaj_bt_01/metarig_001/Skeleton3D/feet,
]

enum {
	PIECE_HEAD,
	PIECE_NECK,
	PIECE_ARM_L,
	PIECE_ARM_R,
	PIECE_BODY,
	PIECE_CHEST,
	PIECE_EARS,
	PIECE_EYES,
	PIECE_HAND_l,
	PIECE_HAND_R,
	PIECE_HIPS,
	PIECE_LEGS,
	PIECE_FEET
}

var last_anim = ""
var blink_timer = 0.0
@export var time_between_blinks = 10.0
var blend_reference = {
	"falling_empty" : 1.0,
	"jogging_empty" : 0.25,
}
func _process(delta):
	blink_timer += delta
	if blink_timer > time_between_blinks:
		blink_timer = 0.0
	if blink_timer < 1.0:
		if blink_timer < 0.1:
			var val = sin(blink_timer * 10.0 * PI)
			pieces[PIECE_HEAD].set("blend_shapes/eyes_bottom",val)
			pieces[PIECE_HEAD].set("blend_shapes/eyes_top",val)
		else:
			pieces[PIECE_HEAD].set("blend_shapes/eyes_bottom",0.0)
			pieces[PIECE_HEAD].set("blend_shapes/eyes_top",0.0)
		pass
	
	
	if current_animation != last_anim:
		if anim.current_animation != current_animation:
			if anim.has_animation(current_animation):
				var blend = 0.1
				if blend_reference.has(current_animation):
					blend = blend_reference[current_animation]
				anim.play(current_animation,blend)
			else:
				printerr("invalid character animation state")
		skeleton_adjustment.current_animation = current_animation
		last_anim = current_animation
	
	skeleton_adjustment.look_dir = look_dir

@export var look_dir:= Vector2.ZERO

var equipped = {}

func update_equipment_graphics(equipment : Array) -> void:
	for p in pieces:
		p.visible = true
	for k in equipped.keys():
		for old in equipped[k]:
			old.queue_free()
		equipped[k] = []
	
	var pieces_to_hide = []
	
	for e in equipment:
		if !e.is_empty():
			var data = Items.list[e[0]][Items.INDEX_DATA]
			for i in range(0,data[1].size()):
				var mesh = data[1][i]
				var skin = data[2][i]
				var n = MeshInstance3D.new()
				n.mesh = mesh
				n.skin = skin
				#n.skeleton = skeleton
				skeleton.add_child(n)
				if equipped.has(e):
					equipped[e].append(n)
				else:
					equipped[e] = [n]
			for ind in data[3]:
				if !pieces_to_hide.has(ind):
					pieces_to_hide.append(ind)
	for i in pieces_to_hide:
		pieces[i].visible = false
		
