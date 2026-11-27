extends Node3D

@onready var chunk_handler = $chunk_handler
var chunk_size = 64.0
var render_distance : int = 32
var current_chunk = Vector2i.ZERO
var t = WorkerThreadPool
func _ready():
	current_chunk = get_chunk(PlayerInformation.position)
	change_current_chunk()

func get_chunk(pos : Vector3) -> Vector2i:
	return Vector2i(int(pos.x / chunk_size),int(pos.z / chunk_size))


func _process(delta):
	var p_c = get_chunk(PlayerInformation.position)
	if p_c != current_chunk:
		current_chunk = p_c
		print("added chunk_update task")
		#t.add_task(change_current_chunk)
		#change_current_chunk()
		#queue_chunk_changes()
		t.add_task(queue_chunk_changes)
		update_chunk(p_c,0) #so the player always has something to stand on
	
	var counter = 0
	while chunk_changes_queue.size() > 0 and counter < 4:
		var data = chunk_changes_queue[0]
		chunk_changes_queue.remove_at(0)
		update_chunk_from_data(data)
		counter += 1
	
	for c in chunk_deletion_queue:
		if chunks.has(c):
			chunks[c][0].call_deferred("queue_free")
			chunks.erase(c)
	chunk_deletion_queue.clear()


var chunks = { #coords : [handler_node, lod]
	
}

@onready var old_pine = [
	preload("res://assets/environment/foliage/old_pine/old_pine_full.res"),
	#preload("res://assets/environment/foliage/old_pine/old_pine_mid.res"),
	preload("res://assets/environment/foliage/old_pine/old_pine_far.res"),
	preload("res://assets/environment/foliage/old_pine/old_pine_billboard.res"),
	preload("res://assets/environment/foliage/old_pine/old_pine_billboard.res")
]


##threaded friendly
func queue_chunk_changes() -> void:
	for x in range(-render_distance,render_distance):
		for y in range(-render_distance,render_distance):
			var coord = Vector2i(x,y) + current_chunk
			var lod = 0
			var dis = (current_chunk - coord).length()/32.0
			if dis > 0.5:
				lod = 3
			elif dis > 0.25:
				lod = 2
			elif dis > 0.1:
				lod = 1
			update_chunk_queued(coord,lod)
	var k = chunks.keys().duplicate()
	for coord in k: #not the most elegant but it does work
		if (coord.x > current_chunk.x + render_distance) or (coord.x < current_chunk.x - render_distance):
			chunk_deletion_queue.append(coord)
		elif (coord.y > current_chunk.y + render_distance) or (coord.y < current_chunk.y - render_distance):
			chunk_deletion_queue.append(coord)

var chunk_changes_queue = [
	#[coord,ground_mesh,heightmap_shape, scale, lod]
]
var chunk_deletion_queue:Array[Vector2i] = [
	#coord
]

func update_chunk_queued(coord : Vector2i, LOD : int) -> void:
	if chunks.has(coord):
		var info = chunks[coord]
		if info[1] == LOD:
			return #correct chunk already exists no point in updating it
	chunk_changes_queue.append(get_chunk_ground_data(coord,LOD))

func get_chunk_ground_data(coords : Vector2i, lod : int) -> Array: #[coord,ground_mesh,heightmap, scale, lod]
	var chunk_subdivisions:int = 8
	match lod:
		0:
			chunk_subdivisions = 32
		1:
			chunk_subdivisions = 16
		2:
			chunk_subdivisions = 8
		3:
			chunk_subdivisions = 2
	var chunk_pos = Vector2(float(coords.x),float(coords.y))*chunk_size
	var s = chunk_size/float(chunk_subdivisions-1)
	
	var ground_mesh = MeshInstance3D.new()
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	var hm = HeightMapShape3D.new()
	hm.map_width = chunk_subdivisions
	hm.map_depth = chunk_subdivisions
	for x in range(0,chunk_subdivisions):
		for y in range(0,chunk_subdivisions):
			var local_pos = Vector2(float(x)*s,float(y)*s)
			var pos = (chunk_pos + local_pos)
			var h = get_height(pos.x,pos.y)
			var hmi = x + y*chunk_subdivisions
			hm.map_data[hmi] = h
			var biome = get_biome(pos.x,pos.y)
			var pos_3d = Vector3(local_pos.x,h,local_pos.y) - Vector3(chunk_size*0.5,0.0,chunk_size*0.5)
			vertices.append(pos_3d)
			#uvs
			uvs.append(local_pos/chunk_size)
			#normals
			normals.append(Vector3.UP)
			#colors
			colors.append(biome_colors[biome])
	for row in range(0,chunk_subdivisions-1): #index verts for triangles
		for cell in range(0,chunk_subdivisions-1):
			var i1 = row + cell*chunk_subdivisions
			var i2 = row+1 + cell*chunk_subdivisions
			var i3 = row + (cell+1)*chunk_subdivisions
			var i4 = row+1 + (cell+1)*chunk_subdivisions
			#tri 1
			indices.append(i1)
			indices.append(i3)
			indices.append(i2)
			#tri 2
			indices.append(i2)
			indices.append(i3)
			indices.append(i4)
	
	var surface_array = []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_INDEX] = indices
	surface_array[Mesh.ARRAY_TEX_UV] = uvs
	surface_array[Mesh.ARRAY_NORMAL] = normals
	surface_array[Mesh.ARRAY_COLOR] = colors
	var m = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_array)
	m.surface_set_material(0,ground_mat)
	
	#[coord,ground_mesh,heightmap, scale, lod]
	return [coords,m,hm,s,lod]

func update_chunk_from_data(data : Array) -> void: #NOTE this cannot be called in thread
	var coord = data[0]
	var gm = data[1]
	var hm = data[2]
	var s = data[3]
	var lod = data[4]
	
	if chunks.has(coord):
		chunks[coord][0].call_deferred("queue_free")
		#chunks.erase(coord)
	var c = Node3D.new()
	chunk_handler.add_child(c)
	chunks[coord] = [c,lod]
	c.position.x = float(coord.x) * chunk_size
	c.position.z = float(coord.y) * chunk_size
	
	#populate chunk
	var chunk_pos = Vector2(float(coord.x),float(coord.y))*chunk_size
	var ground_mesh = MeshInstance3D.new()
	ground_mesh.mesh = gm
	c.add_child(ground_mesh)
	
	if lod < 3:
		var gc = StaticBody3D.new()
		var ground_shape = CollisionShape3D.new()
		c.add_child(gc)
		gc.position = Vector3.ZERO
		gc.add_child(ground_shape)
		ground_shape.position = Vector3.ZERO
		ground_shape.shape = hm
		gc.scale = Vector3(s,1.0,s)
	
	
	##now for trees and such
	var biome = get_biome(chunk_pos.x,chunk_pos.y)
	var s2 = chunk_size/float(chunk_scatter_subdivisions-1)
	for x in range(0,chunk_scatter_subdivisions):
		for y in range(0,chunk_scatter_subdivisions):
			var local_pos = Vector2(float(x)*s2,float(y)*s2)
			var pos = (chunk_pos + local_pos)
			var height = get_height(pos.x,pos.y)
			var pos_3d = Vector3(local_pos.x,height,local_pos.y) - Vector3(chunk_size*0.5,0.0,chunk_size*0.5)
			var tree = tree_density.get_noise_2d(pos.x,pos.y)
			var forest = forest_noise.get_noise_2d(pos.x,pos.y)
			
			if biome == BIOME_PINE_FOREST:
				if forest > 0.1:
					if tree > 0.25:
						var mi = MeshInstance3D.new()
						mi.mesh = old_pine[lod]
						mi.position = pos_3d
						mi.scale = Vector3(tree*2.0,tree*2.0,tree*2.0)
						mi.rotation.y = randf_from_seed(sin(sin(pos.x)+pos.y))*PI
						c.add_child(mi)
						var nudge = rand_vec3_from_seed(mi.rotation.y)
						mi.position.x += nudge.x*s2
						mi.position.z += nudge.z*s2
						mi.position.y -= abs(nudge.y)


##end threaded friendly



func change_current_chunk() -> void:
	for x in range(-render_distance,render_distance):
		for y in range(-render_distance,render_distance):
			var coord = Vector2i(x,y) + current_chunk
			var lod = 0
			var dis = (current_chunk - coord).length()/32.0
			if dis > 0.5:
				lod = 3
			elif dis > 0.25:
				lod = 2
			elif dis > 0.1:
				lod = 1
			update_chunk(coord,lod)
	
	for coord in chunks.keys(): #not the most elegant but it does work
		if (coord.x > current_chunk.x + render_distance) or (coord.x < current_chunk.x - render_distance):
			chunks[coord][0].call_deferred("queue_free")
			chunks.erase(coord)
		elif (coord.y > current_chunk.y + render_distance) or (coord.y < current_chunk.y - render_distance):
			chunks[coord][0].call_deferred("queue_free")
			chunks.erase(coord)

func update_chunk(coord : Vector2i, LOD : int) -> void:
	if chunks.has(coord):
		var info = chunks[coord]
		if info[1] == LOD:
			return #correct chunk already exists no point in updating it
		else:
			info[0].call_deferred("queue_free") #delete old lod to make way for new
			chunks.erase(coord)
	
	
	
	#create_chunk
	var c = Node3D.new()
	chunk_handler.add_child(c)
	chunks[coord] = [c,LOD]
	c.position.x = float(coord.x) * chunk_size
	c.position.z = float(coord.y) * chunk_size
	
	#add all children needed to chunk
	populate_chunk(coord,LOD,c)

@export var height_noise = FastNoiseLite.new()
@export var tree_density = FastNoiseLite.new()
@export var forest_noise = FastNoiseLite.new()
@export var biome_noise = FastNoiseLite.new()
@export var ground_mat = Material

func get_height(x,y) -> float:
	var val = 0.0
	val = height_noise.get_noise_2d(x,y) * 10.0
	val += height_noise.get_noise_2d(x*0.5,y*0.5) * 25.0
	val += pow(height_noise.get_noise_2d(x*0.1,y*0.1),2.0)* 30.0
	val += height_noise.get_noise_2d(x*20.0,y*20.0)* 0.5
	return val

enum {
	BIOME_PINE_FOREST,
	BIOME_MEADOW,
	BIOME_TALL_GRASS,
}

var biome_colors = [
	Color.DIM_GRAY,
	Color.SEA_GREEN,
	Color.SADDLE_BROWN,
]

func get_biome(x,y) -> int:
	var n = biome_noise.get_noise_2d(x,y)
	if n > 0.25:
		return BIOME_TALL_GRASS
	else:
		return BIOME_PINE_FOREST
	return 0

var chunk_scatter_subdivisions:int = 8
func populate_chunk(coords:Vector2i,lod:int,c:Node3D) -> void:
	var chunk_subdivisions:int = 8
	match lod:
		0:
			chunk_subdivisions = 32
		1:
			chunk_subdivisions = 16
		2:
			chunk_subdivisions = 8
		3:
			chunk_subdivisions = 2
	var chunk_pos = Vector2(float(coords.x),float(coords.y))*chunk_size
	var s = chunk_size/float(chunk_subdivisions-1)
	
	var ground_mesh = MeshInstance3D.new()
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	var hm = HeightMapShape3D.new()
	hm.map_width = chunk_subdivisions
	hm.map_depth = chunk_subdivisions
	for x in range(0,chunk_subdivisions):
		for y in range(0,chunk_subdivisions):
			var local_pos = Vector2(float(x)*s,float(y)*s)
			var pos = (chunk_pos + local_pos)
			var h = get_height(pos.x,pos.y)
			var hmi = x + y*chunk_subdivisions
			hm.map_data[hmi] = h
			var biome = get_biome(pos.x,pos.y)
			var pos_3d = Vector3(local_pos.x,h,local_pos.y) - Vector3(chunk_size*0.5,0.0,chunk_size*0.5)
			vertices.append(pos_3d)
			#uvs
			uvs.append(local_pos/chunk_size)
			#normals
			normals.append(Vector3.UP)
			#colors
			colors.append(biome_colors[biome])
	for row in range(0,chunk_subdivisions-1): #index verts for triangles
		for cell in range(0,chunk_subdivisions-1):
			var i1 = row + cell*chunk_subdivisions
			var i2 = row+1 + cell*chunk_subdivisions
			var i3 = row + (cell+1)*chunk_subdivisions
			var i4 = row+1 + (cell+1)*chunk_subdivisions
			#tri 1
			indices.append(i1)
			indices.append(i3)
			indices.append(i2)
			#tri 2
			indices.append(i2)
			indices.append(i3)
			indices.append(i4)
	
	var surface_array = []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_INDEX] = indices
	surface_array[Mesh.ARRAY_TEX_UV] = uvs
	surface_array[Mesh.ARRAY_NORMAL] = normals
	surface_array[Mesh.ARRAY_COLOR] = colors
	var m = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_array)
	m.surface_set_material(0,ground_mat)
	ground_mesh.mesh = m
	c.add_child(ground_mesh)
	
	if lod < 3:
		var gc = StaticBody3D.new()
		var ground_shape = CollisionShape3D.new()
		c.add_child(gc)
		gc.position = Vector3.ZERO
		gc.add_child(ground_shape)
		ground_shape.position = Vector3.ZERO
		ground_shape.shape = hm
		gc.scale = Vector3(s,1.0,s)
	
	
	##now for trees and such
	
	var biome = get_biome(chunk_pos.x,chunk_pos.y)
	var s2 = chunk_size/float(chunk_scatter_subdivisions-1)
	for x in range(0,chunk_scatter_subdivisions):
		for y in range(0,chunk_scatter_subdivisions):
			var local_pos = Vector2(float(x)*s2,float(y)*s2)
			var pos = (chunk_pos + local_pos)
			var height = get_height(pos.x,pos.y)
			var pos_3d = Vector3(local_pos.x,height,local_pos.y) - Vector3(chunk_size*0.5,0.0,chunk_size*0.5)
			var tree = tree_density.get_noise_2d(pos.x,pos.y)
			var forest = forest_noise.get_noise_2d(pos.x,pos.y)
			
			if biome == BIOME_PINE_FOREST:
				if forest > 0.1:
					if tree > 0.25:
						var mi = MeshInstance3D.new()
						mi.mesh = old_pine[lod]
						mi.position = pos_3d
						mi.scale = Vector3(tree*2.0,tree*2.0,tree*2.0)
						mi.rotation.y = randf_from_seed(sin(sin(pos.x)+pos.y))*PI
						c.add_child(mi)
						var nudge = rand_vec3_from_seed(mi.rotation.y)
						mi.position.x += nudge.x*s2
						mi.position.z += nudge.z*s2
						mi.position.y -= abs(nudge.y)


func randf_from_seed(seed : float) :
	return sin(sin(seed*109873.234)*9843.2323+cos(seed*1083.09832)*234.023)

func rand_vec3_from_seed(seed : float):
	return Vector3(randf_from_seed(seed),randf_from_seed(seed+3287.12345*sin(seed)),randf_from_seed(seed*2342458.023425))

#water plane at y10.0 beaches and mud y15.0 normal y50.0 highlands onward
#normal has biomes 
#biomes include
#old_pine, tall_grass, meadow

