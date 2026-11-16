extends Node3D
class_name health_handler
@export var max_health : int = 100
@onready var health : int = max_health
signal death #(limb, type)
signal limb_death #(limb, type)
signal took_damage #(amount)
signal health_changed

func _ready():
	Global.connect("update_debug_render",_on_update_debug_render)
	_on_update_debug_render(Global.debug_render)

var debug_render = false
func _on_update_debug_render(val : bool):
	debug_render = val
	$Node2D.visible = val

signal changed_resistances
@export var resistances = { #0.0 == no resistance, 1.0 == 100% damage negation
}

var effects = {
	
}

signal changed_effects

func _on_took_damage(amount,type:int,limb:StringName) -> void:
	if amount == 0:
		return
	Global.indicate_damage(amount,type,global_position)
	if health - amount <= 0:
		health = max_health
		emit_signal("death",limb,type)
		limbs_health = limbs_max_health.duplicate()
	else:
		emit_signal("took_damage",amount)
		if limbs_health.has(limb):
			if limbs_health[limb] > 0.0: #is already dead
				limbs_health[limb] -= amount
				if limbs_health[limb] < 0.0:
					emit_signal("limb_death",limb,type)
		health -= amount
	emit_signal("health_changed")

func _on_applied_effect(amount:float,type:int) -> void:
	if effects.keys().has(type):
		effects[type] += amount
	else:
		effects[type] = amount
		emit_signal("changed_effects")
	
	match type:
		Global.status_effects.FREEZE:
			if effects[type] >= 10.0:
				_on_took_damage(50,Global.damage_types.FROST,"internal")
				remove_effect(type)
				_on_applied_effect(10.0,Global.status_effects.FROZEN)

func remove_effect(type:int) -> void:
	if effects.keys().has(type):
		effects.erase(type)
		emit_signal("changed_effects")

func _on_limb_death(limb : StringName, type : int):
	emit_signal("limb_death",limb,type)

func heal_limb(limb : StringName) -> void:
	if limbs_health.has(limb):
		limbs_health[limb] = limbs_max_health[limb]
	emit_signal("health_changed")

var limbs_health = {}
var limbs_max_health = {}

func register_hurtbox(hb):
	hb.connect("took_damage", _on_took_damage)
	hb.connect("applied_effect",_on_applied_effect)
	if !limbs_health.has(hb.limb_key): #so it does not overwrite
		limbs_health[hb.limb_key] = hb.limb_health
	limbs_max_health[hb.limb_key] = hb.limb_health #dont care max health shouldnt change per limb

var effects_tic_timer = 0.0
func _process(delta):
	for key in effects.keys():
		effects[key] -= delta
		if effects[key] < 0.0:
			remove_effect(key)
	
	effects_tic_timer += delta
	if effects_tic_timer > 1.0:
		effects_tic_timer -= 1.0
		for type in effects.keys():
			match type:
				Global.status_effects.BLEEDING:_on_took_damage(get_percent_of_max_health(2.3),Global.damage_types.BLEED,"internal")
				Global.status_effects.BURNING:_on_took_damage(get_percent_of_max_health(5.0),Global.damage_types.FIRE,"internal")
				Global.status_effects.POISONED:_on_took_damage(5,Global.damage_types.BLEED,"internal")
	
	
	#debug rendering stuff
	if !debug_render:
		return
	$Node2D/Control/VBoxContainer/VBoxContainer/RichTextLabel.text = str(effects)
	$Node2D/Control/VBoxContainer2/VBoxContainer2/RichTextLabel.text = str(resistances)
	var cam = get_viewport().get_camera_3d()
	if cam != null:
		$Node2D.position = cam.unproject_position(global_position)



func get_percent_of_max_health(val:float) -> int:
	var p = val*0.01
	return int(clamp(max_health*p,1.0,9999.9))









