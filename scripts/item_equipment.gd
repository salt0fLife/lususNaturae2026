extends item
class_name item_equipment

var item_type = Items.type.EQUIPMENT
@export var attribute_changes: Dictionary = {}

#["display_name", item_style, sounds, item_type, data, texture_path, model_path, animations]

func get_data() -> Array:
	return [attribute_changes]

func get_item() -> Array:
	return [display_name,item_style,sounds,item_type, get_data(), texture_path,model_path,animations, has_deformations,equipment_id,collision_shape]
