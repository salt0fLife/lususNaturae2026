extends Node

##my normal global script, any data about the world or any variables that need global reference
#ie, day_timer, all monster statistics, questlines, etc...

var save_filepath = "" #specifically the path to the save you are playing on
var version = "early-dev-modern_inventory"

const portable_versions = [ #all other versions that can be upgraded
	"early-dev-modern_inventory",
	#"early-dev-post_health_change",
]

var settup_clouds = false #to minimize errors because its annoying

var desired_monochrome_value : float = 0.0

const NORTH_DIR : Vector3 = Vector3(0.872,0.0,-0.562)

signal change_level
func change_level_from_key(key : String) -> void:
	emit_signal("change_level", key)

signal reached_major_point
func major_point_reached(key : int) -> void:
	emit_signal("reached_major_point", key)
	if major_points_reached.has(key):
		major_points_reached.append(key)

enum major_points {
	SKY_FALL, #discontinued :/
	WAKEUP, #most of these are discontinued lol
	EXITED_LABORATORY, #i will proably just delete the ones im not using before final export
	GATE_WARDEN_DEFEATED,
	GAMEPLAY_TEST_COMPLETED,
}

var major_points_reached:Array = []

var limbo_entrances_unlocked:Array = []

const levels: Dictionary = {
	"debug" : ["res://campaign/levels/debug_level.tscn","res://assets/textures/gui/suits/murrey_small.png",false],
	"debug_v2" : ["res://campaign/levels/debug_level_v2.tscn","res://assets/textures/gui/loading_screens/debug_level_2_l_bgr.png",false],
	"level_01" : ["res://campaign/levels/level_1.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"level_001" : ["res://campaign/levels/level_001.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"lighting_test" : ["res://campaign/levels/baked_lighting_test_level.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"dark_rooms" : ["res://campaign/levels/dark_rooms.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"stone_forest" : ["res://campaign/levels/stone_forest.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"warzone_laboratory" : ["res://campaign/levels/warzone_laboratory.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"canyon_cave_entrance" : ["res://campaign/levels/canyon_cave_entrance.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"abandoned_laboratory" : ["res://campaign/levels/abandoned_laboratory.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"laboratory_courtyard" : ["res://campaign/levels/laboratory_courtyard.tscn","res://assets/textures/gui/suits/gilt_obscure_small.png",false],
	"spiders_domain" : ["res://campaign/levels/spiders_domain/spiders_domain.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"gameplay_test" : ["res://campaign/levels/gameplay_test_level.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"limbo" : ["res://campaign/levels/limbo.tscn","res://assets/textures/sky/moon_phases/new.png",false],
	"town_cave" : ["res://campaign/levels/town_cave.tscn","res://assets/textures/material/debug_grid_texture.png",false],
	"starting_tunnels" : ["res://campaign/levels/starting_tunnels.tscn","res://assets/textures/material/DebuggTexture.png",false],
	"chunk_world" : ["res://campaign/levels/chunk_world/chunk_world.tscn","res://assets/environment/foliage/old_pine/import/old_pine_lods_old_pine_color_flat.png",false],
	"voxel_world" : ["res://assets/environment_effects/dynamic_environment.tscn","res://assets/textures/material/debug_grid_texture.png",true]
}

var levels_persistent_data: Dictionary = {
	"debug" : [[],[]], #[lose_items, decals, entities]
}

const cutscenes: Dictionary = {
	"new_game_start" : ["res://campaign/cutscenes/game_start_cutscene.tscn", 30.0], #path seconds long
	"dream_1" : ["res://campaign/cutscenes/dream_cutscene.tscn",3.5],
	"fall_into_world" : ["res://campaign/cutscenes/falling_into_world_cutscene.tscn", 4.0],
	"gate_warden_introduction" : ["res://campaign/cutscenes/falling_into_world_cutscene.tscn", 1.0],
	"respawn" : ["res://campaign/cutscenes/death_cutscene.tscn",3.8],
	"gameplay_test_ending" : ["res://campaign/cutscenes/gameplay_test_ending_cutscene.tscn", 11.5],
}

signal play_cutscene_signal
func play_cutscene(key : StringName) -> void:
	emit_signal("play_cutscene_signal", key)
	if !cutscenes_watched.has(key):
		cutscenes_watched.append(key)

var progression:int = 0 #keeps track of various important events

var cutscenes_watched: Array = []

const entities: Dictionary = {
	"royal_guard" : ["res://campaign/enemies/royal_guard.tscn"],
	"basic_arrow" : ["res://assets/projectiles/basic_arrow.tscn"],
	"young_skyfish" : ["res://campaign/entities/young_skyfish.tscn"],
	"forest_spider" : ["res://campaign/enemies/forest_spider.tscn"],
	"enemy_01" : ["res://campaign/enemies/enemy_01.tscn"],
	"castle_guard" : ["res://campaign/enemies/castle_guard.tscn"],
	"castle_archer" : ["res://campaign/enemies/castle_archer.tscn"],
	"dusk_dog" : ["res://campaign/enemies/dusk_dog.tscn"],
}


signal spawn_entity_signal
func spawn_entity(key:StringName, position : Vector3 = Vector3.ZERO,velocity:Vector3=Vector3.ZERO,custom_data:Array=[]) -> void:
	emit_signal("spawn_entity_signal", key, position, velocity,custom_data)

signal create_decal_signal
func create_decal(node) -> void:
	emit_signal("create_decal_signal", node)

signal drop_item_signal
func drop_item(data : Array, pos : Vector3, rotation : Vector3 = Vector3.ZERO, stuck: bool = false, velL :=Vector3.ZERO, velR := Vector3.ZERO) -> void:
	emit_signal("drop_item_signal",data,pos,rotation,stuck,velL,velR)
	pass

signal new_impact_signal
func new_impact(type : int, dir : Vector3, pos : Vector3):
	emit_signal("new_impact_signal", type,dir,pos)

func get_abreviated_time(seconds : int) -> String:
	var abrev_time = ""
	if seconds < 60:
		abrev_time = "' " + str(seconds) + " seconds '"
	else:
		var minutes = round(float(seconds) / 60.0)
		if minutes < 60:
			abrev_time = "' " + str(minutes) + " minutes '"
		else:
			var hours = round(minutes / 60.0)
			abrev_time = "' " + str(hours) + " hours"
	return abrev_time

signal indicate_damage_signal
func indicate_damage(amount:int, type:int, pos:Vector3) -> void:
	emit_signal("indicate_damage_signal",amount,type,pos)

var in_game_mouse = false #mouse visible while playing, ie in inventory

enum interact_returns {
	PICKUP_ITEM, #includes path_to loose_item node
	ENTER_DOOR, #[level_key, position, rotation(vec2)]
	SLEEP_IN_BED, #[bed_global_transform, bed_type]
	DO_NOTHING, #no action needed (should be pretty rare)
}

signal dialogue
func new_dialogue_box(text : String, custom_time : float = 0.0) -> void:
	if text == "":
		return
	emit_signal("dialogue", text, custom_time)
	pass

signal new_tooltip
func tooltip(text : String) -> void:
	if text == "":
		return
	emit_signal("new_tooltip", text)

##world stuff

#world information
var world_time: float = 0.0 #i know its funny to store here but it fits
var world_overcast : float = 1.0 #1.0 means no sunlight even during day
var world_wind : Vector3 = Vector3.ZERO
#


func get_surface_info(groups : Array) -> Dictionary:
	for g in groups:
		if surface_lookup.has(g):
			return surface_lookup[g]
	return surface_lookup["default"]

enum {
	DIRT_KEY,
	GRASS_KEY,
	METAL_KEY,
	STONE_KEY,
	WOOD_KEY,
	WATER_KEY
}

enum {
	STEP_SOUNDS,
	BULLET_HIT_EFFECT,
	WEAPON_HIT_EFFECT,
	SURFACE_HARDNESS, #0 being fluid and 100 being tough metal
	SCREEN_FILTER, #if you are inside this surface looking out, the screen effect to apply
	SWIMABLE,
}

const surface_lookup = { #this way i can bundle more info in if i need
	"dirt" : {
		STEP_SOUNDS : DIRT_KEY,
		BULLET_HIT_EFFECT : DIRT_KEY,
		SURFACE_HARDNESS : 5,
		WEAPON_HIT_EFFECT : surface_impact.DIRT,
	},
	"stone" : {
		STEP_SOUNDS : STONE_KEY,
		BULLET_HIT_EFFECT : STONE_KEY,
		SURFACE_HARDNESS : 60,
		WEAPON_HIT_EFFECT : surface_impact.STONE,
	},
	"grass" : {
		STEP_SOUNDS : GRASS_KEY,
		BULLET_HIT_EFFECT : DIRT_KEY,
		SURFACE_HARDNESS : 4,
		WEAPON_HIT_EFFECT : surface_impact.DIRT,
	},
	"metal" : {
		STEP_SOUNDS : METAL_KEY,
		BULLET_HIT_EFFECT : STONE_KEY,
		SURFACE_HARDNESS : 100,
		WEAPON_HIT_EFFECT : surface_impact.STONE,
	},
	"wood" : {
		STEP_SOUNDS : WOOD_KEY,
		BULLET_HIT_EFFECT : STONE_KEY,
		SURFACE_HARDNESS : 30,
		WEAPON_HIT_EFFECT : surface_impact.WOOD,
	},
	"default" : {
		STEP_SOUNDS : STONE_KEY,
		BULLET_HIT_EFFECT : DIRT_KEY,
		SURFACE_HARDNESS : 20, #i have no real reasoning behind this
		WEAPON_HIT_EFFECT : surface_impact.STONE
	},
	"water" : {
		STEP_SOUNDS : STONE_KEY,
		BULLET_HIT_EFFECT : DIRT_KEY,
		SURFACE_HARDNESS : 20, #i have no real reasoning behind this
		WEAPON_HIT_EFFECT : surface_impact.NONE,
		SCREEN_FILTER : WATER_KEY,
		SWIMABLE : 1.0, #the number is how swimmable :3
	}
}


const bullet_hit_effects = {
	STONE_KEY : ["res://assets/effects/decals/bullet_hole_default.tscn", ""],
	DIRT_KEY : ["",""],
}

const surface_step_sounds = {
	DIRT_KEY:[
		[
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_01.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_02.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_03.ogg"
		],
		["res://assets/sounds/footsteps/dirt/footstepDirt1.wav","res://assets/sounds/footsteps/dirt/footstepStone2.wav",
		"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_01.ogg",
		"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_02.ogg",
		"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_03.ogg"
		],
		["res://assets/sounds/footsteps/dead_grass/dead_grass_heavy_01.ogg"]
	],
	WOOD_KEY:[
		["res://assets/sounds/footsteps/wood/footstepWood1.wav"],
		["res://assets/sounds/footsteps/wood/footstepWood2.wav"],
		["res://assets/sounds/footsteps/wood/footstepWood3.wav"]
	],
	METAL_KEY:[
		["res://assets/sounds/footsteps/metal/footstepMetal.wav"],
		["res://assets/sounds/footsteps/metal/footstepMetal.wav"],
		["res://assets/sounds/footsteps/metal/footstepMetal3.wav"]
	],
	GRASS_KEY:[
		[#light
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_01.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_02.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_03.ogg"
		],
		[#medium
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_01.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_02.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_03.ogg"
		],
		[#heavy
			"res://assets/sounds/footsteps/dead_grass/dead_grass_heavy_01.ogg"
		]
	],
	STONE_KEY:[
		[#light
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_01.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_02.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_light_03.ogg"
		],
		[#medium
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_01.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_02.ogg",
			"res://assets/sounds/footsteps/dead_grass/dead_grass_medium_03.ogg"
		],
		[#heavy
			"res://assets/sounds/footsteps/dead_grass/dead_grass_heavy_01.ogg"
		]
	]
	
}

#const surface_step_sounds = { #outdated
	#DIRT_KEY : ["res://assets/sounds/footsteps/dirt/footstepDirt1.wav",
	#"res://assets/sounds/footsteps/dirt/footstepStone2.wav"
	#],
	#GRASS_KEY : [
		#"res://assets/sounds/footsteps/grassFootsteps/grassFootstep1.ogg",
		#"res://assets/sounds/footsteps/grassFootsteps/grassFootstep2.ogg",
		#"res://assets/sounds/footsteps/grassFootsteps/grassFootstep3.ogg",
		#"res://assets/sounds/footsteps/grassFootsteps/grassFootstep4.ogg",
		#"res://assets/sounds/footsteps/grassFootsteps/grassFootstep5.ogg"
	#],
	#METAL_KEY : [
		#"res://assets/sounds/footsteps/metal/footstepMatal3.wav"
	#],
	#STONE_KEY : [
		#"res://assets/sounds/footsteps/stone/footstepStone1.wav",
		#"res://assets/sounds/footsteps/stone/footstepStone2.wav",
		#"res://assets/sounds/footsteps/stone/footstepStone4.wav"
	#],
	#WOOD_KEY : [
		#"res://assets/sounds/footsteps/wood/footstepWood1.wav",
		#"res://assets/sounds/footsteps/wood/footstepWood2.wav",
		#"res://assets/sounds/footsteps/wood/footstepWood3.wav",
		#"res://assets/sounds/footsteps/wood/footstepWood4.wav",
		#"res://assets/sounds/footsteps/wood/footstepWood5.wav",
		#"res://assets/sounds/footsteps/wood/footstepWood6.wav"
	#],
#}

##

enum damage_types{ #any kind of damage you can think of, this is the location for all tags
	SLICE,
	PUNCTURE,
	BLUDGEON,
	HOLY,
	ROT,
	POISON,
	MAGIC,
	BLEED,
	FIRE,
	FROST,
	LIGHTNING,
	TRUE_DAMAGE, #unavoidable
}

enum status_effects{
	BLEEDING, #blood damage over time
	BURNING, #fire damage over time
	POISONED, #poison damage over time
	WEAKENED, #takes increased damage deals decreased damage
	FREEZE, #slowed movement speed, if built up past 10.0 applies frost resets freeze and applies high instance of frost damage
	FROZEN, #slows movment speed, keeps freeze from building up while active
}

#categories for resistances, weaknesses and such
const physical_damage_types = [
	damage_types.SLICE, 
	damage_types.PUNCTURE,
	damage_types.BLUDGEON
]

const purifying_damage_types = [
	damage_types.HOLY,
	damage_types.FIRE
]

func dir_to_rot(dir :Vector3) -> Vector2:
	var rot = Vector2.ZERO
	rot.y = atan2(dir.x, dir.z)
	rot.x = atan2(sqrt(dir.z*dir.z+dir.x*dir.x),dir.y)
	return rot

signal set_post_param_signal
func set_post_param(key:StringName,val):
	emit_signal("set_post_param_signal",key,val)
	pass

signal set_post_pact_signal
func set_post_pact(key:StringName,val:float) -> void:
	emit_signal("set_post_pact_signal",key,val)
	pass


var debug_render = false
signal update_debug_render
func set_debug_render(val : bool) -> void:
	if debug_render == val:
		return
	debug_render = val
	emit_signal("update_debug_render",debug_render)

signal _on_set_checkpoint
func set_checkpoint():
	emit_signal("_on_set_checkpoint")
