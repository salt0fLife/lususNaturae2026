extends Control
var is_open:bool = false
var pretend_empty_index:int = -1
var hotbar_downtimer = 0.0

var selected_item = false
var sel_item_index = 0

func _ready():
	PlayerInformation.connect("update_inventory", update_inventory_graphics)
	PlayerInformation.connect("updated_attributes",update_player_stat_display)
	update_inventory_graphics()
	update_player_stat_display()

func _input(event):
	if Input.is_action_just_pressed("inventory"):
		set_inventory_open(!is_open)
	
	if !is_open:
		if Input.is_action_just_pressed("inventory_slot_1"):change_held_item_index(0)
		if Input.is_action_just_pressed("inventory_slot_2"):change_held_item_index(1)
		if Input.is_action_just_pressed("inventory_slot_3"):change_held_item_index(2)
		if Input.is_action_just_pressed("inventory_slot_4"):change_held_item_index(3)
		if Input.is_action_just_pressed("inventory_slot_5"):change_held_item_index(4)
		if Input.is_action_just_pressed("inventory_slot_next"):
			var i = PlayerInformation.held_item_index - 1
			if i < 0:
				i = 5
			change_held_item_index(i)
		if Input.is_action_just_pressed("inventory_slot_last"):
			var i = PlayerInformation.held_item_index + 1
			if i > 4:
				i = 0
			change_held_item_index(i)
	else:
		#open
		if Input.is_action_just_pressed("use_item"):
			print("selected " + str(get_selection(-1)))
			if !selected_item:
				var s = get_selection(-1)
				if s != -1:
					var sel_info = PlayerInformation.inventory[s]
					if !sel_info.is_empty():
						selected_item = true
						sel_item_index = s
						update_selected_item()
			else:
				#swap the items in inventory but keep same index as selected
				var e_id = Items.list[PlayerInformation.inventory[sel_item_index][0]][Items.INDEX_EQUIPMENT_ID]
				var s = get_selection(e_id)
				if s == sel_item_index:
					selected_item = false
					pass
				elif s != -1:
					var temp = PlayerInformation.swap_inventory_slot(sel_item_index,PlayerInformation.inventory[s])
					PlayerInformation.set_inventory_slot(s,temp)
					PlayerInformation.recalculate_attributes()
					
				if PlayerInformation.inventory[sel_item_index].is_empty():
					selected_item = false
				else:
					update_selected_item()

func update_selected_item() -> void:
	if sel_item_index == -1:
		return
	$inventory/selected_item/Label.text = PlayerInformation.inventory[sel_item_index][Items.INDEX_NAME]

func change_held_item_index(indx : int) -> void:
	PlayerInformation.change_held_item(indx)
	show_hotbar()

func show_hotbar() -> void:
	hotbar_downtimer = 4.5
	var t = get_tree().create_tween()
	t.tween_property(hotbar_panel,"position",Vector2(0.0,0.0),0.1)

func update_inventory_graphics() -> void:
	var empty = load("res://assets/textures/gui/items/64xblank.png")
	for i in range(0,buttons.size()):
		if i >= PlayerInformation.inventory.size():
			printerr("invalid inventory size of " + str(PlayerInformation.inventory.size()))
			return
		var but = buttons[i]
		var item_media = PlayerInformation.inventory[i]
		
		if item_media.is_empty():
			but.texture_normal = empty
		else:
			var item_info = Items.list[item_media[0]]
			but.texture_normal = load(item_info[Items.INDEX_TEXTURE])

@onready var stat_label_handler = $inventory/stats/ScrollContainer/VBoxContainer/label_container
func update_player_stat_display() -> void:
	for old in stat_label_handler.get_children(false):
		old.queue_free()
	
	for key in PlayerInformation.attributes.keys():
		var val = PlayerInformation.attributes[key]
		var def_val = PlayerInformation.default_attributes[key]
		var max_val = PlayerInformation.max_attributes[key]
		if val != def_val or PlayerInformation.always_show_attributes.has(key):
			var l = Label.new()
			l.text = key + " " + str(val)
			
			if typeof(val) == TYPE_FLOAT:
				var percentage = remap(val,def_val,max_val,0.0,1.0)
				if val == max_val:
					l.text += " MAX"
				elif percentage > 0.9:
					l.text += " exalted"
				elif percentage > 0.75:
					l.text += " advanced"
				elif percentage > 0.5:
					l.text += " balanced"
				elif percentage > 0.25:
					l.text += " rookie"
				elif percentage > 0.1:
					l.text += " beginner"
				elif percentage == 0.0:
					l.text += " default"
				elif percentage > -0.2:
					l.text += " low"
				elif percentage > -0.5:
					l.text += " terrible"
				else:
					l.text += " unspeakable"
			stat_label_handler.add_child(l)
	
	character.update_equipment_graphics(PlayerInformation.get_equipment())

@onready var inventory_panel = $inventory
@onready var hotbar_panel = $hotbar
@onready var hb_sel_indicator = $hotbar/Control/hotbar_selection_indicator
@onready var sel_item_info = $inventory/selected_item
func set_inventory_open(val : bool) -> void:
	is_open = val
	inventory_panel.visible = val
	if val:
		Global.in_game_mouse = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		show_hotbar()
	else:
		pretend_empty_index = -1
		Global.in_game_mouse = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

@onready var character = $inventory/preview/SubViewportContainer/SubViewport/character_bt_01
func _process(delta):
	sel_item_info.visible = selected_item
	if selected_item:
		sel_item_info.position = get_viewport().get_mouse_position()
	
	if !is_open and hotbar_downtimer != 0.0:
		hotbar_downtimer -= delta
		if hotbar_downtimer < 0.0:
			var t = get_tree().create_tween()
			t.tween_property(hotbar_panel,"position",Vector2(0.0,80.0),0.5)
			hotbar_downtimer = 0.0
			pass
	
	if is_open:
		var mouse_pos = get_viewport().get_mouse_position()
		var res = get_viewport().size
		var p = mouse_pos/Vector2(float(res.x),float(res.y)) + Vector2(-0.15,0.31)
		#print(str(mouse_pos) + " : " + str(res) + " : " + str(p))
		character.look_dir = (p*2.0 - Vector2.ONE)*0.3
		#character.look_dir
	
	var hbsip = remap(float(PlayerInformation.held_item_index),0.0,4.0,-68.0,68.0)
	hb_sel_indicator.position = lerp(hb_sel_indicator.position,Vector2(hbsip,0.0),delta*16.0)
	

@onready var buttons = [
	$hotbar/Control/HBoxContainer/TextureButton,
	$hotbar/Control/HBoxContainer/TextureButton2,
	$hotbar/Control/HBoxContainer/TextureButton3,
	$hotbar/Control/HBoxContainer/TextureButton4,
	$hotbar/Control/HBoxContainer/TextureButton5,
	$inventory/equipment/hat,  
	$inventory/equipment/shirt, 
	$inventory/equipment/trousers, 
	$inventory/equipment/boots,
	$inventory/equipment/cape,
	$inventory/equipment/crown,
	$inventory/equipment/necklass_1,
	$inventory/equipment/necklass_2,
	$inventory/equipment/necklass_3,
	$inventory/equipment/necklass_4,
	$inventory/equipment/ring_1,
	$inventory/equipment/ring_2,
	$inventory/equipment/ring_3,
	$inventory/equipment/ring_4,
	$inventory/equipment/ring_5,
	$inventory/equipment/ring_6,
	$inventory/equipment/ring_7,
	$inventory/equipment/ring_8,
	$inventory/equipment/hairpin,
	$inventory/equipment/bracelet_1,
	$inventory/equipment/bracelet_2,
	$inventory/equipment/earing_1,
	$inventory/equipment/earing_2,
]

var equip_required_type = [
	Items.equipment_id.NORMAL,
	Items.equipment_id.NORMAL,
	Items.equipment_id.NORMAL,
	Items.equipment_id.NORMAL,
	Items.equipment_id.NORMAL,
	Items.equipment_id.HAT,
	Items.equipment_id.SHIRT,
	Items.equipment_id.TROUSERS,
	Items.equipment_id.BOOTS,
	Items.equipment_id.CAPE,
	Items.equipment_id.CROWN,
	Items.equipment_id.NECKLASS,
	Items.equipment_id.NECKLASS,
	Items.equipment_id.NECKLASS,
	Items.equipment_id.NECKLASS,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.RING,
	Items.equipment_id.HAIRPIN,
	Items.equipment_id.BRACELET,
	Items.equipment_id.BRACELET,
	Items.equipment_id.EARING,
	Items.equipment_id.EARING,
]

func get_selection(sel_filter:int = -1) -> int: #important that gives -1 if no selection
	#var sel_index = -1
	for i in range(0,buttons.size()):
		if buttons[i].is_hovered():
			if equip_required_type[i] == sel_filter or sel_filter == -1:
				return i
			else:
				if equip_required_type[i] == Items.equipment_id.NORMAL:
					return i
				else:
					return -1
	return -1
