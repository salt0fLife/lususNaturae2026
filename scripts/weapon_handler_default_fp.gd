extends Node3D
@onready var attack_area = $attack_area
var team = "limbo"
signal dealt_damage
func damage_sword(): #[attack_speed, damage, damage_type, vfx_method_name]
	var i = PlayerInformation.get_held_item_data()
	var damage = i[Items.INDEX_DATA][1]
	var type = i[Items.INDEX_DATA][2]
	var total = 0
	for hit in attack_area.get_overlapping_bodies():
		if hit.has_method("take_damage"):
			if hit.team != team:
				var amount = hit.take_damage(damage,type)
				total += amount
	if total != 0:
		emit_signal("dealt_damage",total,type)
