extends Area3D
@export var time_between_checks : float = 0.5
@export var effect_type : Global.status_effects
@export var apply_amount : float = 1.0
var check_timer = 0.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	check_timer += delta
	if check_timer > time_between_checks:
		check_timer -= time_between_checks
		apply_effect()

func apply_effect() -> void:
	print("checking")
	var d = []
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			b.apply_effect(apply_amount,effect_type)
		else:
			var hh = b.health_handler
			if !d.has(hh):
				d.append(hh)
				b.apply_effect(apply_amount,effect_type)

func _ready():
	if Engine.is_editor_hint():
		update_debug_render(true)
	else:
		Global.connect("update_debug_render",update_debug_render)
		update_debug_render(Global.debug_render)

func update_debug_render(val : bool) -> void:
	var mat = load("res://assets/materials/world_trigger_material.tres")
	for node in get_children():
		if node is CollisionShape3D:
			for old in node.get_children(false):
				if old is MeshInstance3D:
					old.queue_free()
			if node.shape != null and val:
				var shape = node.shape
				var mi = MeshInstance3D.new()
				match shape.get_class():
					"BoxShape3D":
						mi.mesh = BoxMesh.new()
						mi.mesh.size = shape.size
					"SphereShape3D":
						mi.mesh = SphereMesh.new()
						mi.mesh.radius = shape.radius
						mi.mesh.height = shape.radius*2.0
					"CapsuleShape3D":
						mi.mesh = CapsuleMesh.new()
						mi.mesh.radius = shape.radius
						mi.mesh.height = shape.height
					_:
						mi.mesh = load("res://assets/meshes/debug_object.obj")
						print("unemplemented shape")
				mi.material_override = mat
				node.add_child(mi)
