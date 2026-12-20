extends item
class_name item_voxel

var item_type = Items.type.VOXEL
#["display_name", item_style, sounds, item_type, data, texture_path, model_path, animations]
@export var block_type : VoxelHandler.voxel

func get_data() -> Array:
	return [block_type]

func get_item() -> Array:
	return [display_name,item_style,sounds,item_type, get_data(),get_tex_path(),get_model_path(),animations, has_deformations,equipment_id,collision_shape]
