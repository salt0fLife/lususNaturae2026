extends item
class_name item_equipment

var item_type = Items.type.EQUIPMENT
@export var attribute_changes: Dictionary = {}
@export var graphics_additions:Array[Mesh] = [] #file paths to all meshes you want to add to player
@export var graphics_additions_skins:Array[Skin] = []
@export var pieces_to_hide:Array[pieces] = [] #indexes of all body pieces you want to have hidden

enum pieces{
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

#["display_name", item_style, sounds, item_type, data, texture_path, model_path, animations]

func get_data() -> Array:
	if graphics_additions.size() != graphics_additions_skins.size():
		printerr("non matching skin array for " + internal_reference_name)
	return [attribute_changes,graphics_additions,graphics_additions_skins,pieces_to_hide]

func get_item() -> Array:
	return [display_name,item_style,sounds,item_type, get_data(),get_tex_path(),get_model_path(),animations, has_deformations,equipment_id,collision_shape]
