extends CharacterBody3D
@onready var graphics = $graphics
@onready var cameraHandler = $graphics/camera_handler
@onready var camera = $graphics/camera_handler/senses_camera
@onready var interaction_sightline = $graphics/camera_handler/interaction_sightline
@onready var weapon_handler = $graphics/camera_handler/weapon_handler
@onready var held_item_handler = $graphics/camera_handler/hands/fp_hands_wip/metarig_001/Skeleton3D/BoneAttachment3D/Node3D#$graphics/camera_handler/inEngineHands/right/item_handler
@onready var anim = $graphics/camera_handler/hands/fp_hands_wip/AnimationPlayer#$graphics/AnimationPlayer
@onready var action_anim = $graphics/action_player
@onready var thirdPerson = $graphics/third_person

@export var mouse_sensitivity:float = 2.5

@export var gravity:Vector3 = Vector3(0.0,-14.7,0.0)

var la = { #local copy of attributes
}



var sprinting:bool = false
var crouching:bool = false
var walking:bool = false

var tilt_jumped:bool = false
var air_jumped:bool = false

#stepping
var _snapped_to_stairs_last_frame: bool = false
var MAX_STEP_HEIGHT: float = 0.55
var jumped_last_frame : bool = false
#

var team:StringName = "limbo"

func _ready():
	PlayerInformation.connect("updated_attributes",update_attributes)
	update_attributes()
	
	PlayerInformation.connect("teleport", tp)
	PlayerInformation.connect("attempt_to_drop_item", _on_item_drop_attempt)
	#PlayerInformation.connect("dropped_item", _on_dropped_item)
	PlayerInformation.connect("update_held_item", update_held_item_graphics)
	update_held_item_graphics()
	weapon_handler.connect("dealt_damage",_on_deal_damage)
	PlayerInformation.connect("used_held_item",use_held_item)
	PlayerInformation.connect("released_held_item",release_held_item)
	interaction_sightline.connect("interacted",_on_successful_interaction)
	
	#to update it
	PlayerInformation.set_blood(PlayerInformation.blood)
	PlayerInformation.set_health(PlayerInformation.health)


func update_held_item_graphics() -> void:
	for old in held_item_handler.get_children(false):
		old.queue_free()
	var id = PlayerInformation.get_held_item_data()
	if id.is_empty():
		return
	var m = load(id[Items.INDEX_MODEL]).instantiate()
	held_item_handler.add_child(m)
	var key = ""
	match id[Items.INDEX_ANIMATIONS]:
		Items.animation.SWORD_ANIM:key = "draw_sword"
		Items.animation.BREAD_ANIM:key = "draw_bread"
		_:key = "draw_bread"
	play_anim(key,true,0.0)

var combo_counter: int = 0
var aiming:bool = false #player aligns with camera for shooting or blocking
func use_held_item(special:bool = false) -> void:
	if special:
		aiming = true
		return
	#print("used item")
	var item_data = PlayerInformation.get_held_item_data()
	if item_data.is_empty():
		return
	var type = item_data[Items.INDEX_TYPE]
	match type:
		Items.type.SWORD:
			var input_dir = Input.get_vector("left", "right", "up", "down")
			var key = "atk_swr_g_01"
			if !airborn:
				match combo_counter:
					1:
						key = "atk_swr_g_02"
					_:
						key = "atk_swr_g_01"
						combo_counter = 0
			else:
				match combo_counter:
					1:
						key = "atk_swr_a_02"
					_:
						key = "atk_swr_a_01"
						combo_counter = 0
			if play_anim(key):
				combo_counter += 1
		Items.type.FOOD:
			PlayerInformation.eat_food(item_data[Items.INDEX_DATA])
			PlayerInformation.set_inventory_slot(PlayerInformation.held_item_index,[])

func release_held_item(special:bool = false) -> void:
	if special:
		aiming = false
		return
	pass

var sprint_held_timer = 0.0
func _input(event):
	if event is InputEventMouseMotion and !Global.in_game_mouse:
		var TempRotation = rotation.x - event.relative.y /1000 * mouse_sensitivity
		cameraHandler.rotation.x += TempRotation
		cameraHandler.rotation.x = clamp(cameraHandler.rotation.x, -1.5, 1.5) #formerly -1.25,1.5
		graphics.rotation.y -= event.relative.x /1000 * mouse_sensitivity
		if graphics.rotation.y > PI*64.0:
			graphics.rotation.y -= PI*64.0
		elif graphics.rotation.y < -PI*64.0:
			graphics.rotation.y += PI*64.0
		thirdPerson.rotation.y += event.relative.x /1000 * mouse_sensitivity
		thirdPerson.rotation.y = clamp(thirdPerson.rotation.y,-PI*0.5,PI*0.5)
	if Input.is_action_just_pressed("sprint"):
		sprint_held_timer = 0.0
		sprinting = true
	if Input.is_action_just_released("sprint"):
		if sprint_held_timer < 0.1:
			initiate_dash()
		sprinting = false
	if Input.is_action_just_pressed("dash"):
		initiate_dash()
	if Input.is_action_just_pressed("crouch"):
		crouching = true
	if Input.is_action_just_released("crouch"):
		crouching = false
	if Input.is_action_just_pressed("walk"):
		walking = !walking #toggle
	if Input.is_action_just_pressed("change_perspective"):
		var val = current_perspective + 1
		if val > 2:
			val = 0
		set_perspective(val)
	

func initiate_dash():
	dashing_timer = 0.25
	set_state("dash_state")

var blood_loss_timer = 0.0
func _process(delta):
	effects_process(delta)
	if sprinting:
		sprint_held_timer += delta
	update_tooltip()
	if PlayerInformation.blood > PlayerInformation.max_blood:
		blood_loss_timer += delta * 2.5
		if blood_loss_timer > 1.0:
			blood_loss_timer -= 1.0
			PlayerInformation.set_blood(PlayerInformation.blood-1)
#
#func get_movement_anim(key:StringName) -> StringName:
	#var d = PlayerInformation.get_held_item_data()
	#var t = -1
	#if !d.is_empty():
		#t = d[Items.INDEX_ANIMATIONS]
	#match key:
		#"walk":
			#match t:
				#Items.animation.SWORD_ANIM:return "walk_sword"
				#_:return "walk_empty"
		#"jog":
			#match t:
				#Items.animation.SWORD_ANIM:return "jog_sword"
				#_:return "jog_empty"
		#"idle":
			#match t:
				#Items.animation.SWORD_ANIM:return"idle_sword"
				#_:return "idle_empty"
		#"sprint":
			#match t:
				#Items.animation.SWORD_ANIM:return"sprint_sword"
				#_:return "sprint_empty"
		#_:
			#return "RESET"


func get_movement_anim(movement : String) -> String:
	var held_item_data = PlayerInformation.get_held_item_data()
	
	match movement:
		"idle":
			if held_item_data == []:
				return "idle_empty_shown"
				#if combat_stance > 0.0:
					#return "idle_empty_shown"
				#else:
					#return "idle_empty_shown"#"idle_empty"#"idle_empty_shown" ##lol cant decide
			else:
				match held_item_data[Items.INDEX_ANIMATIONS]:
					Items.animation.BREAD_ANIM:
						return "idle_holding_bread-metarig_001"
					Items.animation.SWORD_ANIM:
						if !velocity.length() > 1.0:
							return "idle_holding_sword"
						else:
							return "walk_holding_sword"
					Items.animation.GUN_ANIM:
						return "idle_holding_gun"
					Items.animation.HAMMER_ANIM:
						return "idle_holding_hammer"
					#Items.animation.BOW_ANIM:
						#if drawing_bow:
							#return "idle_holding_bow_drawn"
						#elif bow_loaded:
							#return "idle_holding_bow_loaded"
						#else: return "idle_holding_bow_empty"
					_:
						return "idle_holding_bread-metarig_001"
		"sprinting":
			if held_item_data == []:
				#return "idle_empty_shown"
				return "run_empty-metarig_001"
			else:
				match held_item_data[Items.INDEX_ANIMATIONS]:
					Items.animation.BREAD_ANIM:
						return "run_holding_bread"
					Items.animation.SWORD_ANIM:
						return "run_holding_sword_fancifully"
						#return "idle_holding_sword"
					Items.animation.GUN_ANIM:
						return "run_holding_gun"
					Items.animation.HAMMER_ANIM:
						return "run_holding_hammer"
					#Items.animation.BOW_ANIM:
						#if drawing_bow:
							#return "idle_holding_bow_drawn"
						#elif bow_loaded:
							#return "idle_holding_bow_loaded"
						#else: return "idle_holding_bow_empty"
					_:
						return "run_holding_sword"
		"jump":
			return "jump_empty"
		#"wall_run":
			#var a_w_n = last_wall_run_normal * graphics.transform.basis
			#if a_w_n.x > 0.0:
				#return "wall_run_left_empty"
			#else:
				#return "wall_run_right_empty"
		"falling":
			if held_item_data == []:
				return "falling_empty"
			else:
				match held_item_data[Items.INDEX_ANIMATIONS]:
					Items.animation.SWORD_ANIM:
						return "idle_holding_sword"
					Items.animation.GUN_ANIM:
						return "idle_holding_gun"
					Items.animation.HAMMER_ANIM:
						return "idle_holding_hammer"
					#Items.animation.BOW_ANIM:
						#if drawing_bow:
							#return "idle_holding_bow_drawn"
						#elif bow_loaded:
							#return "idle_holding_bow_loaded"
						#else: return "idle_holding_bow_empty"
					_:
						return "falling_holding_bread"
		"vault":
			if held_item_data == []:
				return "vault_empty"
			else:
				match held_item_data[Items.INDEX_ANIMATIONS]:
					Items.animation.BREAD_ANIM:
						return "vault_holding_bread"
					_:
						return "vault_empty"
		"walk":
			if held_item_data == []:
				return "walk_empty"
			else:
				match held_item_data[Items.INDEX_ANIMATIONS]:
					Items.animation.BREAD_ANIM:
						return "idle_holding_bread-metarig_001"
					Items.animation.SWORD_ANIM:
						return "walk_holding_sword"
					_:
						return "idle_holding_bread-metarig_001"
		_:
			return "idle_empty"


var action_anims = [
	"draw_sword",
	"atk_swr_g_01",
	"atk_swr_g_02",
]

var airborn = false
var dashing_timer:float = 0.0
var dashing = false
var state = "default_state"
func _physics_process(delta):
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (graphics.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if crouching:
		graphics.camera_handler_desired_offset = Vector3(0.0,1.0,0.0)
	else:
		graphics.camera_handler_desired_offset = Vector3(0.0,1.33,0.0)
	
	if !is_on_floor():
		velocity += gravity*delta
		airborn = true
	else:
		tilt_jumped = false
		air_jumped = false
		if airborn:
			graphics.step_sound(graphics.get_floor_groups(),2)
			airborn = false
		if Input.is_action_just_pressed("jump"):
			velocity.y = la["jump_strength"]
			graphics.step_sound(graphics.get_floor_groups(),2)
			#graphics.camera_handler_vel.y -= jump_strength
			set_state("falling_state")
			if randf_range(0.0,1.0) > 0.2:
				play_anim("jog_jump_empty_02")
			else:
				play_anim("jog_jump_empty_01")
			if sprinting:
				#tilt_jumped = true
				velocity = direction*la["sprinting_speed"]
				velocity.y = la["jump_strength"] * 1.1
				play_anim("sprint_jump_empty")
			airborn = true
	
	if has_method(state):
		call(state,delta)
	else:
		set_state("idle_state")

func set_state(val : StringName) -> void:
	state = val

##start states

@export var desire_speed = 1.0
func jogging_state(delta):
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (graphics.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	
	if direction:
		#graphics.rotation.y = lerp_angle(graphics.rotation.y,camera_base.rotation.y,delta*16.0)
		
		var desired_speed:float = desire_speed#la["jogging_speed"]
		if sprinting:
			desired_speed = la["sprinting_speed"]
		elif crouching:
			desired_speed = la["crouching_speed"]
		elif walking:
			desired_speed = la["walking_speed"]
		
		if !airborn:
			velocity = update_velocity_floor(delta, desired_speed, la["ground_acceleration"],direction)
			
			var dir_rot = atan2(input_dir.x,input_dir.y)
			var look_dir = -Vector2(thirdPerson.rotation.y,cameraHandler.rotation.x) * 0.6306202 #roughly equals 1/(PI*2.0)
			if abs(dir_rot) < PI*0.5:
				if dir_rot < 0.0:
					dir_rot += PI*0.5
				elif dir_rot > 0.0:
					dir_rot -= PI*0.5
				dir_rot = -dir_rot
				thirdPerson.rotation.y = lerp_angle(thirdPerson.rotation.y,dir_rot,delta*8.0)
				set_third_person_anim("walk_back_empty",look_dir)
				pass
			else:
				if dir_rot > 0.0:
					dir_rot -= PI
				else:
					dir_rot += PI
				thirdPerson.rotation.y = lerp_angle(thirdPerson.rotation.y,dir_rot,delta*8.0)
				pass
			
			if sprinting:
				play_anim(get_movement_anim("sprinting"))
				set_third_person_anim("jog_empty",look_dir)
			elif crouching:
				play_anim(get_movement_anim("idle"))
			elif walking:
				play_anim(get_movement_anim("idle"))
			else:
				graphics.walking(delta,velocity)
				set_third_person_anim("walk_empty",look_dir)
				play_anim(get_movement_anim("idle"))
		else:
			velocity = update_velocity_air(delta, desired_speed, la["air_acceleration"],direction)
	else:
		set_state("idle")
	#move_and_slide()
	end_physics_process(delta)

func idle_state(delta):
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (graphics.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		set_state("jogging_state")
	play_anim(get_movement_anim("idle"))
	var look_dir = -Vector2(thirdPerson.rotation.y,cameraHandler.rotation.x) * 0.6306202
	set_third_person_anim("idle_empty",look_dir)
	if is_on_floor():
		var s_v = velocity*la["ground_acceleration"]*la["ground_friction"]
		s_v = s_v.normalized() * clamp(s_v.length(),0.0,la["max_friction_decceleration"])
		velocity -= s_v * delta
	end_physics_process(delta)

func dash_state(delta):
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (graphics.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if dashing_timer > 0.0:
		##do the dashing stuff
		velocity = direction * la["dashing_speed"]
		##
		if !dashing:
			dashing = true
			set_dashing(true)
			#start dash
		dashing_timer -= delta
		if dashing_timer < 0.0:
			dashing = false
			set_dashing(false)
			#end dash
			dashing_timer = 0.0
		end_physics_process(delta)
	else:
		set_state("exit_dash_state")

func falling_state(delta):
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (graphics.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	play_anim(get_movement_anim("falling"))
	set_third_person_anim("falling_empty")
	if direction:
		velocity = update_velocity_air(delta, la["jogging_speed"], la["air_acceleration"],direction)
	end_physics_process(delta)
	if !airborn:
		if direction:
			set_state("jogging_state")
		else:
			set_state("idle_state")


##end states

func end_physics_process(delta):
	if not snap_up_to_stairs_check(delta):
		move_and_slide()
		snap_down_to_stairs_check()
	update_player_information()

func set_dashing(val:bool) -> void:
	if val:
		#started dash
		pass
	else:
		#dash ended
		pass

func run_body_test_motion(from: Transform3D, motion: Vector3, result = null) -> bool:
	if !result:
		result = PhysicsTestMotionResult3D.new()
	var params = PhysicsTestMotionParameters3D.new()
	params.from = from
	params.motion = motion
	return PhysicsServer3D.body_test_motion(self.get_rid(), params, result)

func is_surface_to_steep(normal : Vector3) -> bool:
	return normal.angle_to(Vector3.UP) > self.floor_max_angle

func snap_down_to_stairs_check() -> void:
	if !is_on_floor() and !velocity.y > 0.0:
		if run_body_test_motion(transform,Vector3(0.0,-MAX_STEP_HEIGHT,0.0)):
			#print("snapped down to stairs")
			var ocp = cameraHandler.global_position
			move_and_collide(Vector3(0.0,-MAX_STEP_HEIGHT,0.0))
			cameraHandler.global_position.y = ocp.y
	#var did_snap := false
	#var floor_below : bool = $stepDownCheckRaycast.is_colliding() and not is_surface_to_steep($stepDownCheckRaycast.get_collision_normal())
	#var was_on_floor_last_frame = Engine.get_physics_frames() - last_frame_was_on_floor == 1
	#if not is_on_floor() and velocity.y <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame) and floor_below:# and !jumped_last_frame:
		#var body_test_result = PhysicsTestMotionResult3D.new()
		#if run_body_test_motion(self.global_transform, Vector3(0, -MAX_STEP_HEIGHT, 0), body_test_result):
			#var translate_y = body_test_result.get_travel().y
			#self.position.y += translate_y
			#apply_floor_snap()
			#did_snap = true
	#_snapped_to_stairs_last_frame = did_snap

func snap_up_to_stairs_check(delta) -> bool:
	#if jumped_last_frame: return false
	if airborn: return false #just for jumping while climbing
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	var expected_move_motion = self.velocity * Vector3(1, 0, 1) * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	###
	var down_check_result = PhysicsTestMotionResult3D.new()
	if (run_body_test_motion(step_pos_with_clearance, Vector3(0, -MAX_STEP_HEIGHT * 2, 0), down_check_result)
	and (down_check_result.get_collider().is_class("StaticBody3D") or down_check_result.get_collider().is_class("CSGShape3D"))):
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		###
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_collision_point() - self.global_position).y > MAX_STEP_HEIGHT: return false
		$stairsAheadRaycast.global_position = down_check_result.get_collision_point() + Vector3(0, MAX_STEP_HEIGHT, 0) + expected_move_motion.normalized() * 0.1
		$stairsAheadRaycast.force_raycast_update()
		if $stairsAheadRaycast.is_colliding() and not is_surface_to_steep($stairsAheadRaycast.get_collision_normal()):
			var travel = down_check_result.get_travel()
			var ocp = cameraHandler.global_position
			self.global_position = step_pos_with_clearance.origin + travel#down_check_result.get_travel()
			#print("snapped up to stairs")
			#camera.position -= travel
			cameraHandler.global_position.y = ocp.y
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false

func update_player_information() -> void:
	PlayerInformation.position = position
	PlayerInformation.rotation = Vector2(cameraHandler.rotation.x, graphics.rotation.y)
	PlayerInformation.velocity = velocity
	#PlayerInformation.crouching = crouching
	PlayerInformation.sprinting = sprinting
	#PlayerInformation.max_dash = max_dash
	#PlayerInformation.current_dash = current_dash

func update_velocity_floor(delta, speed, acceleration,dir) -> Vector3:
	var nv = lerp(velocity,dir*speed,delta*acceleration)
	return Vector3(nv.x,velocity.y,nv.z) #temp

func update_velocity_air(delta, speed, acceleration,dir) -> Vector3:
	var nv = lerp(velocity,dir*speed,delta*acceleration)
	return Vector3(nv.x,velocity.y,nv.z) #temp

func update_velocity_tilt_jump(delta, speed, acceleration,dir) -> Vector3:
	var look_dir = get_look_dir()
	dir = (dir*0.25 + Vector3(look_dir.x,0.0,look_dir.z).normalized()*0.75) #yea this just sounded about right lmao
	var vel = lerp(velocity,dir*speed,delta*acceleration)
	vel.y = velocity.y
	vel -= gravity*delta*0.25
	return vel

func _on_successful_interaction(info : Array) -> void:
	var tag = info[0]
	var data = info[1]
	match tag:
		Global.interact_returns.PICKUP_ITEM:
			attempt_loose_item_pickup(data)
			#print("pickup item")
		Global.interact_returns.ENTER_DOOR:
			enter_door(data)
		Global.interact_returns.SLEEP_IN_BED:
			sleep_in_bed(data)

func tp(pos : Vector3, rot : Vector2, vel := velocity) -> void:
	position = pos
	cameraHandler.rotation.x = rot.x
	graphics.rotation.y = rot.y
	velocity = vel

func sleep_in_bed(data):
	if PlayerInformation.can_sleep():
		PlayerInformation.player_sleep()
	else:
		Global.new_dialogue_box("to hungry to sleep", 2.0)
		#cant sleep :(
		pass

func enter_door(data):
	tp(data[1], data[2])
	Global.change_level_from_key(data[0])

func attempt_loose_item_pickup(path_to : String) -> void:
	var node = get_node_or_null(path_to)
	if node == null:
		return #cannot pickup is null
	if !PlayerInformation.is_hand_empty():
		var data = node.data #should be item but syntax highlighting :/
		var vacancy = PlayerInformation.get_inventory_vacancy(data)
		if vacancy == -1:
			print("cannot pickup, inventory is full")
			return #hand is full cannot pickup
		else:
			PlayerInformation.set_inventory_slot(vacancy,data)
			node.call_deferred("queue_free")
			print("stored " + str(data[0]) + " in nearest free slot")
			return #finished
	var data = node.data
	PlayerInformation.set_inventory_slot(PlayerInformation.held_item_index,data)
	node.call_deferred("queue_free")
	print("picked up " + str(data[0]))

func _on_item_drop_attempt(index : int) -> void:
	var data = PlayerInformation.steal_inventory_slot(index)
	#PlayerInformation.emit_signal("dropped_item", data, look_dir_reference.global_position)
	#(data, pos, rotation, stuck, velL , velR) -> void:
	Global.drop_item(data,held_item_handler.global_position,held_item_handler.global_rotation,false,velocity)
	PlayerInformation.emit_signal("update_held_item")

func update_tooltip() -> void:
	var text = interaction_sightline.get_tooltip()
	Global.tooltip(text)
	pass

@onready var look_dir_reference = $graphics/cameraHandler/look_dir_reference
func get_look_dir() -> Vector3:
	return (look_dir_reference.global_position - cameraHandler.global_position)

#health and such

func take_damage(amount : int,type : int)  -> int:
	if dashing: #invulnerable during dash
		return 0
	#Global.indicate_damage(amount,type,global_position)
	var dealt = get_real_damage(amount,type) #calc resists and such here
	var blood = PlayerInformation.blood
	if blood - dealt > 0:
		PlayerInformation.set_blood(PlayerInformation.blood - amount)
		return 0
	elif blood > 0:
		if PlayerInformation.health + blood - amount > 0:
			amount -= blood
			PlayerInformation.set_blood(0)
			PlayerInformation.set_health(PlayerInformation.health - dealt)
		else:
			PlayerInformation.set_blood(0)
			PlayerInformation.set_health(0)
			PlayerInformation.die()
		#PlayerInformation.set_blood(0)
	elif PlayerInformation.health - dealt > 0:
		PlayerInformation.set_health(PlayerInformation.health - dealt)
	else:
		PlayerInformation.set_health(0)
		PlayerInformation.die()
	return 0

var resistances = {
	
}

func get_real_damage(amount:int,type:int) -> int:
	var val = float(amount)
	if effects.keys().has(Global.status_effects.WEAKENED):
		val *= 1.5
	if resistances.has(type):
		val -= val*resistances[type]
		print("resistances found, " + str(amount) + " dealt, " +str(int(val)) + " recieved")
	return int(val)

var blood_heal_multiplier:float = 0.25
func _on_deal_damage(amount: int, type:int) -> void:
	var mult = blood_heal_multiplier
	if type == Global.damage_types.BLEED:
		mult = 1.0 # tehehee
	var b = PlayerInformation.blood
	b += int(float(amount)*mult)
	b = clamp(b,0,PlayerInformation.max_blood*2)
	PlayerInformation.set_blood(b)

var effects = {
	
}

func apply_effect(amount:float,type:int) -> void:
	if effects.keys().has(type):
		effects[type] += amount
	else:
		effects[type] = amount
		emit_signal("changed_effects")
	
	match type:
		Global.status_effects.FREEZE:
			if effects[type] >= 10.0:
				take_damage(50,Global.damage_types.FROST)
				remove_effect(type)
				apply_effect(10.0,Global.status_effects.FROZEN)

func remove_effect(type:int) -> void:
	if effects.keys().has(type):
		effects.erase(type)
		emit_signal("changed_effects")

var effects_tic_timer = 0.0
func effects_process(delta):
	for key in effects.keys():
		effects[key] -= delta
		if effects[key] < 0.0:
			remove_effect(key)
	
	effects_tic_timer += delta
	if effects_tic_timer > 1.0:
		effects_tic_timer -= 1.0
		for type in effects.keys():
			match type:
				Global.status_effects.BLEEDING:take_damage(get_percent_of_max_health(2.3),Global.damage_types.BLEED)
				Global.status_effects.BURNING:take_damage(get_percent_of_max_health(5.0),Global.damage_types.FIRE)
				Global.status_effects.POISONED:take_damage(5,Global.damage_types.BLEED)


func get_percent_of_max_health(val:float) -> int:
	var p = val*0.01
	return int(clamp(la["max_health"]*p,1.0,9999.9))



##graphics and animations
func play_anim(key:StringName, interrupting:bool = false, blend_time:float = 0.1) -> bool:
	if anim.current_animation == key:
		return false #already playing
	if action_anims.has(anim.current_animation) and !interrupting:
		return false #cant interrupt action
	if action_anim.has_animation(key):
		action_anim.play(key)
	else:
		action_anim.play("RESET")
	if anim.has_animation(key):
		anim.play(key,blend_time)
	return true #can play the anim

var char
func set_third_person_anim(key:StringName, look_dir:Vector2 = Vector2.ZERO) -> void:
	if char == null:
		if thirdPerson.get_child_count(false) > 0:
			char = thirdPerson.get_child(0)
		else:return
	char.look_dir = look_dir
	char.current_animation = key

var current_perspective = 0
func set_perspective(val : int) -> void:
	if val == current_perspective:return
	current_perspective = val
	match current_perspective:
		0:
			thirdPerson.visible = false
			cameraHandler.visible = true
			graphics.desired_camera_rot = Vector3.ZERO
			graphics.desired_camera_pos = Vector3.ZERO
		1:
			thirdPerson.visible = true
			cameraHandler.visible = false
			graphics.desired_camera_rot = Vector3.ZERO
			graphics.desired_camera_pos = Vector3(0.0,0.0,2.0)
		2:
			thirdPerson.visible = true
			cameraHandler.visible = false
			graphics.desired_camera_rot = Vector3(0.0,PI,0.0)
			graphics.desired_camera_pos = Vector3(0.0,0.0,-2.0)
	pass

func update_attributes() -> void:
	la = PlayerInformation.attributes #calculate attributes in playerinfo now
	if char == null:
		if thirdPerson.get_child_count(false) > 0:
			char = thirdPerson.get_child(0)
			char.update_equipment_graphics(PlayerInformation.get_equipment())
	else:
		char.update_equipment_graphics(PlayerInformation.get_equipment())


##end graphics and anim


