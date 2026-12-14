extends Node

##all the information portaning to the player directly
#ie transformation stage, location, player_statistics, map data, inventory, health, hunger, etc...

var position := Vector3.ZERO
var rotation := Vector2.ZERO
var velocity := Vector3.ZERO

var sprinting: bool = false
var crouching: bool = false

signal change_player
func change_player_scene(key : int) -> void:
	if !player_scenes.has(key):
		printerr("called change_player_scene with non valid key")
		return
	emit_signal("change_player", key)

const player_scenes = {
	#01 : ["res://campaign/player/player_01.tscn"],
	01 : ["res://campaign/player/player_default_campaign.tscn"],
	02 : ["res://campaign/player/player_default.tscn"],
	99 : ["res://campaign/player/player_99.tscn"],
	00 : ["res://campaign/player/player_character_test_model.tscn"],
	-1 : ["res://campaign/player/player_combat_test.tscn"],
	-2 : ["res://campaign/player/emerge_from_ground_player.tscn"],
	404 : ["res://campaign/player/freecam.tscn"],
	03 : ["res://campaign/player/player_default_fp.tscn"]
}

signal updated_attributes
var attributes:Dictionary = {
	"max_health" : 20, #max_food is the same as max_health, max health should not ever go down
	"max_buffer_health" : 0, #the kind of max health armor can change, is different color and cannot be used to store food
	"max_blood" : 40,
	
	#movement
	"ground_acceleration" : 10.0,
	"air_acceleration" : 2.0,
	"ground_friction" : 4.0,
	"crouching_speed" : 0.8,
	"walking_speed" : 0.926,
	"jogging_speed" : 3.0,
	"sprinting_speed" : 7.75,
	"dashing_speed" : 9.5,
	"jump_strength" : 7.5,
	"max_friction_decceleration" : 20.0,
	"max_dash" : 3.0,
	
	#combat
	"blood_return_multiplier" : 0.1,
	"strength" : 1.0,
	"finesse" : 1.0,
	"arcane_affinity" : 1.0,
	"divine_affinity" : 0.0,
	"chaos_affinity" : 1.0,
	
	#resistences
	"slice_resistance" : 0.0,
	"puncture_resistance" : 0.0,
	"bludgeon_resistance" : 0.0,
	"holy_resistance" : -0.1,
	"rot_resistance" : 0.0,
	"poison_resistance" : 0.2,
	"magic_resistance" : 0.0,
	"bleed_resistance" : 0.0,
	"fire_resistance" : -0.1,
	"frost_resistance" : 0.2,
	"lightning_resistance" : 0.0,
	#TRUE_DAMAGE, #unavoidable
}
var default_attributes:Dictionary = {
	"max_health" : 20, #max_food is the same as max_health, max health should not ever go down
	"max_buffer_health" : 0, #the kind of max health armor can change, is different color and cannot be used to store food
	"max_blood" : 40,
	
	#movement
	"ground_acceleration" : 10.0,
	"air_acceleration" : 2.0,
	"ground_friction" : 4.0,
	"crouching_speed" : 0.8,
	"walking_speed" : 0.926,
	"jogging_speed" : 3.0,
	"sprinting_speed" : 7.75,
	"dashing_speed" : 9.5,
	"jump_strength" : 7.5,
	"max_friction_decceleration" : 20.0,
	"max_dash" : 3.0,
	
	#combat
	"blood_return_multiplier" : 0.1,
	"strength" : 1.0,
	"finesse" : 1.0,
	"arcane_affinity" : 1.0,
	"divine_affinity" : 0.0,
	"chaos_affinity" : 1.0,
	
	#resistences
	"slice_resistance" : 0.0,
	"puncture_resistance" : 0.0,
	"bludgeon_resistance" : 0.0,
	"holy_resistance" : -0.1,
	"rot_resistance" : 0.0,
	"poison_resistance" : 0.2,
	"magic_resistance" : 0.0,
	"bleed_resistance" : 0.0,
	"fire_resistance" : -0.1,
	"frost_resistance" : 0.2,
	"lightning_resistance" : 0.0,
	#TRUE_DAMAGE, #unavoidable
}
var max_attributes:Dictionary = {
	"max_health" : 200, #max_food is the same as max_health, max health should not ever go down
	"max_buffer_health" : 200, #the kind of max health armor can change, is different color and cannot be used to store food
	"max_blood" : 400,
	
	#movement
	"ground_acceleration" : 100.0,
	"air_acceleration" : 20.0,
	"ground_friction" : 40.0,
	"crouching_speed" : 10.0,
	"walking_speed" : 10.0,
	"jogging_speed" : 15.0,
	"sprinting_speed" : 30.0,
	"dashing_speed" : 25.0,
	"jump_strength" : 15.0,
	"max_friction_decceleration" : 20.0,
	"max_dash" : 10.0,
	
	#combat
	"blood_return_multiplier" : 1.0,
	"strength" : 100.0,
	"finesse" : 100.0,
	"arcane_affinity" : 100.0,
	"divine_affinity" : 100.0,
	"chaos_affinity" : 100.0,
	
	#resistences
	"slice_resistance" : 1.0,
	"puncture_resistance" : 1.0,
	"bludgeon_resistance" : 1.0,
	"holy_resistance" : 1.0,
	"rot_resistance" : 1.0,
	"poison_resistance" : 1.0,
	"magic_resistance" : 1.0,
	"bleed_resistance" : 1.0,
	"fire_resistance" : 1.1,
	"frost_resistance" : 1.0,
	"lightning_resistance" : 1.0,
	#TRUE_DAMAGE, #unavoidable
}
var always_show_attributes = [
	"walking_speed",
	"jogging_speed",
	"sprinting_speed",
	"jump_strength",
	"max_dash",
	"max_health", 
	"max_blood",
	"strength",
	"finesse",
]

func recalculate_attributes() -> void:
	attributes = default_attributes.duplicate()
	var equipment = get_equipment()
	for i in range(0,equipment.size()):
		var item_media = equipment[i]
		if !item_media.is_empty():
			var item_info = Items.list[item_media[0]]
			if item_info[Items.INDEX_TYPE] == Items.type.EQUIPMENT:
				var item_data = item_media[1]
				var attribute_modifiers = item_info[Items.INDEX_DATA][0]
				
				for key in attribute_modifiers.keys():
					var val = attribute_modifiers[key]
					if attributes.has(key):
						match typeof(val):
							TYPE_BOOL:attributes[key] = val
							_: attributes[key] += val
					else:
						attributes[key] = val
	emit_signal("updated_attributes")

var resistace_keys:Array = [ #NOTE be sure to update this with damage_types
	"slice_resistance",
	"puncture_resistance",
	"bludgeon_resistance",
	"holy_resistance",
	"rot_resistance",
	"poison_resistance",
	"magic_resistance",
	"bleed_resistance",
	"fire_resistance",
	"frost_resistance",
	"lightning_resistance",
	"TRUE_DAMAGE_RESISTANCE",
]

#gameplay
var health: int = 25
var max_health: int = 40
var blood:int = 40
var max_blood:int = 40
var food: int = 1
var max_food: int = 5
var min_sleep_food: int = 4
var sun_sickness: float = 0.0 #builds up when in sunlight goes down in shade


var wall_sliding_timer:float = 0.0
var max_dash:float = 3.0
var current_dash:float = 3.0

var using_senses : bool = false

signal used_held_item
func use_held_item(special:bool) -> void:
	emit_signal("used_held_item",special)

signal released_held_item
func release_held_item(special:bool) -> void:
	emit_signal("released_held_item",special)


signal changed_using_senses
func set_using_senses(val :bool) -> void:
	var change = (using_senses != val)
	using_senses = val
	if change:
		emit_signal("changed_using_senses")
	

signal ate_food
func eat_food(data : Array) -> void:
	food = clamp(food + data[0],0.0,max_food)

enum { #damage tags
	DAMAGE_DEV
	
}

signal took_damage
func take_damage(amount : int, tag : int) -> void:
	health -= amount
	emit_signal("took_damage")
	if health < 0.0:
		die()

signal health_changed
func set_health(val : int) -> void:
	if health == val:
		return
	health = val
	emit_signal("health_changed")

signal blood_changed
func set_blood(val : int) -> void:
	if blood == val:
		return
	blood = val
	emit_signal("blood_changed")

signal perished
func die():
	print("perished")
	set_health(max_health)
	set_blood(max_blood)
	sun_sickness = 0.0
	emit_signal("perished")

signal teleport
func tp(pos : Vector3, rot : Vector2 = rotation) -> void:  #works with or without player scene
	emit_signal("teleport", pos, rot)
	position = pos
	rotation = rot
	pass

#inventory stuff
var held_item_index: int = 0 #-1 is an empty hand (problem is picking up items, 
#i made it so you have to have empty hand, so now -1 is not allowed as it is not valid pickup spot)
signal update_inventory
signal update_held_item
const equipment_slot_count = 2 #number of slots at end that are for equipment instead of real item slot
var inventory: Array = [
	[], #hotbar_1
	[], #hotbar_2
	[], #hotbar_3
	[], #hotbar_4
	[], #hotbar_5
	[], #backpack
	[], #quiver
	[], #hat
	[], #shirt
	[], #trousers
	[], #boots
	[], #cape
	[], #crown
	[], #necklass_1
	[], #necklass_2
	[], #necklass_3
	[], #necklass_4
	[], #ring_1
	[], #ring_2
	[], #ring_3
	[], #ring_4
	[], #ring_5
	[], #ring_6
	[], #ring_7
	[], #ring_8
	[], #hairpin
	[], #bracelet_1
	[], #bracelet_2
	[], #earing_1
	[], #earing_2
]

var defaulted_inventory: Array = [ #the items empty slots default too
	["blood_sword",{}],
	[],
	[],
	[],
	[],
	[],
	[], #backpack
	[], #quiver
	[], #hat
	[], #shirt
	[], #trousers
	[], #boots
]

func get_equipment() -> Array:
	return inventory.slice(5)

func load_inventory(new_inventory : Array) -> void: #so i can do stuffs :D
	print("#LOADED INVENTORY#")
	var to_small = clampi((8- new_inventory.size()),0,1)
	inventory = new_inventory
	for i in to_small:
		inventory.append([])
	emit_signal("update_inventory")
	pass

func get_backpack_index() -> int:
	return inventory.size() - equipment_slot_count

func get_inventory_vacancy(_item) -> int: #data because it should eventually check for stacking
	for i in range(0,inventory.size() - equipment_slot_count):
		if inventory[i].is_empty():
			return i
	return -1

func change_held_item(index : int) -> void:
	if index >= inventory.size() or index < 0:
		index = -1
	if held_item_index != index:
		held_item_index = index
		emit_signal("update_held_item")

func set_inventory_slot(index : int, data : Array) -> void: #sets data value of slot
	print(inventory)
	inventory[index] = data
	emit_signal("update_inventory")
	if index == held_item_index:
		emit_signal("update_held_item")

func steal_inventory_slot(index : int) -> Array: #gives you the data and erases entry
	if index >= inventory.size() or index < 0:
		index = 0
	var data = inventory[index]
	inventory[index] = []
	emit_signal("update_inventory")
	return data

func swap_inventory_slot(index : int, new_data : Array) -> Array: #sets item and returns item it replaced
	if index >= inventory.size() or index < 0:
		index = 0
	var old_data = inventory[index]
	inventory[index] = new_data
	emit_signal("update_inventory")
	if index == held_item_index:
		emit_signal("update_held_item")
	return old_data

func get_held_item_data() -> Array:
	var key = ""
	if held_item_index == -1:
		return []
	var data = inventory[held_item_index]
	if data.is_empty():
		data = defaulted_inventory[held_item_index]
		if data.is_empty():
			return []
	key = data[0]
	return Items.list[key]

func get_held_item_attributes() -> Dictionary:
	var key = ""
	if held_item_index == -1:
		return {}
	var data = inventory[held_item_index]
	if data.is_empty():
		data = defaulted_inventory[held_item_index]
		if data.is_empty():
			return {}
	return data[1]

func get_item_data(index : int) -> Array:
	var key = ""
	if index < 0: # == -1: #still works and covers for mishaps
		return []
	if index > inventory.size():
		printerr(str(index) + " is not a valid inventory index")
		return []
	var data = inventory[index]
	if data.is_empty():
		return []
	key = data[0]
	return Items.list[key]

signal dropped_item #item, position
signal attempt_to_drop_item #index

func drop_held_item() -> void:
	if held_item_index == -1:
		return
	#var data = steal_inventory_slot(held_item_index)
	var data = inventory[held_item_index]
	if data.is_empty():
		return
	#emit_signal("dropped_item", data, position)
	emit_signal("attempt_to_drop_item",held_item_index)
	#emit_signal("update_held_item")

func pickup_item(data : Array) -> bool:
	if inventory[held_item_index].is_empty():
		set_inventory_slot(held_item_index,data)
		print("picked up item " + str(data[0]))
		return true
	else:
		print("cannot pickup hands are full")
		return false

func is_hand_empty() -> bool: #can optimize later if feel like it
	return get_held_item_data().is_empty()

signal used_item
signal slept

func get_held_item_sound(sound_key : String) -> String:
	var data = get_held_item_data()
	if data == []:
		return ""
	 #["display_name", item_style, sounds, item_type, data, texture_path, model_path, animations]
	var sk = data[2]
	if !Items.sounds.has(sk):
		printerr("use of invalid sound key " + str(sk))
		return ""
	
	var sounds = Items.sounds[sk]
	if !sounds.has(sound_key):
		printerr("item does not include sound " + str(sound_key))
		return ""
	return sounds[sound_key]

func get_item_sound(index : int, sound_key : String) -> String:
	var data = []#get_item_data(index)
	#if equipped:
		#data = get_equipped_item_data(index)
	#else:
	data = get_item_data(index)
	if data == []:
		return ""
	 #["display_name", item_style, sounds, item_type, data, texture_path, model_path, animations]
	var sk = data[Items.INDEX_SOUNDS]
	if !Items.sounds.has(sk):
		printerr("use of invalid sound key " + str(sk))
		return ""
	
	var sounds = Items.sounds[sk]
	if !sounds.has(sound_key):
		printerr("item does not include sound " + str(sound_key))
		return ""
	return sounds[sound_key]

func player_sleep() -> bool: #weather or not you can sleep
	if !can_sleep():
		return false
	Global.play_cutscene("dream_1")
	#day_timer = day_length*0.501
	print("player_slept")
	#PlayerInformation.health = clamp(round(PlayerInformation.health-0.49) + 1.0, 0.0, PlayerInformation.max_health)
	#PlayerInformation.health
	#PlayerInformation.food -= 2
	##why was i writing PlayerInformation here lmao
	set_health(clamp(health+int(max_health*0.5),0,max_health))
	food -= 2
	#in_game_days += 1
	emit_signal("slept")
	#_on_checkpoint_reached()
	return true

func can_sleep() -> bool:
	if min_sleep_food > food:
		print("you are too hungry to sleep")
		return false
	return true

func get_item_count() -> int:
	var x:int = 0
	var s:int = inventory.size()
	for i in range(0,s):
		if i >= s - equipment_slot_count:
			if !inventory[i].is_empty():
				x+=1
				if inventory[i][1].has("inventory"):
					for ii in inventory[i][1]["inventory"]:
						if !ii.is_empty():
							x+=1
		elif !inventory[i].is_empty():
			x+=1
	return x
