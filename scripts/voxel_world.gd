extends Node3D

@onready var chunk_handler = $chunk_handler
var unit_size = 0.5
var chunk_dimensions:Vector2i=Vector2i(64,256)
var render_distance : int = 32
var current_chunk = Vector2i.ZERO
var t = WorkerThreadPool
func _ready():
	current_chunk = get_chunk(PlayerInformation.position)
	queue_chunk_changes()

func get_chunk(pos : Vector3) -> Vector2i:
	return Vector2i(int(pos.x / chunk_dimensions.x*unit_size),int(pos.z / chunk_dimensions.x*unit_size))


func _process(delta):
	var p_c = get_chunk(PlayerInformation.position)
	if p_c != current_chunk:
		current_chunk = p_c
		print("added chunk_update task")
		t.add_task(queue_chunk_changes)
	
	var counter = 0
	while chunk_changes_queue.size() > 0 and counter < 8:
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

enum {
	D_AIR,
	D_DIRT,
	D_STONE
}

enum {
	transparent,
	color,
}

const d = {
	D_AIR : {
		transparent : true,
		color : Color.RED
	},
	D_DIRT : {
		transparent : false,
		color : Color.SADDLE_BROWN
	},
	D_STONE : {
		transparent : false,
		color : Color.DIM_GRAY
	}
}

func update_chunk_queued(coord : Vector2i, LOD : int) -> void:
	if chunks.has(coord):
		var info = chunks[coord]
		if info[1] == LOD:
			return #correct chunk already exists no point in updating it
	chunk_changes_queue.append(get_chunk_ground_data(coord,LOD))

func get_chunk_ground_data(coords : Vector2i, lod : int) -> Array: #[coord,ground_mesh,heightmap, lod]
	var ground_mesh = MeshInstance3D.new()
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	var data = get_chunk_data(coords)
	
	for x in range(0,chunk_dimensions.x):
		for y in range(0,0,chunk_dimensions.y):
			for z in range(0,0,chunk_dimensions.x):
				var v = data[x][y][z]
				if !d[v][transparent]:
					var pos = Vector3(x,y,z) * unit_size
					vertices.append(pos)
					normals.append(Vector3.UP)
					colors.append(d[v][color])
					
					vertices.append(pos+Vector3(0.1,0.0,-0.1))
					normals.append(Vector3.UP)
					colors.append(d[v][color])
					
					vertices.append(pos+Vector3(0.1,0.0,0.1))
					normals.append(Vector3.UP)
					colors.append(d[v][color])
					
					var i = (x + z + v) * 3
					indices.append(i)
					indices.append(i+1)
					indices.append(i+2)
	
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
	
	#[coord,ground_mesh,heightmap, lod]
	return [coords,m,lod]

func get_chunk_data(coords : Vector2i) -> Array:
	var data = []
	var zd = []
	zd.resize(chunk_dimensions.x)
	for f in range(D_AIR,zd.size()):
		zd[f] = 0
	var yd = []
	for i in range(0, chunk_dimensions.y):
		yd.append(zd.duplicate(true))
	for j in range(0, chunk_dimensions.x):
		data.append(yd.duplicate(true))
	
	for x in range(0,data.size()):
		for y in range(0,data[x].size()):
			for z in range(0,data[x][y].size()):
				data[x][y][z] = D_DIRT
				pass
	return data

func update_chunk_from_data(data : Array) -> void: #NOTE this cannot be called in thread
	var coord = data[0]
	var gm = data[1]
	var lod = data[2]
	if chunks.has(coord):
		chunks[coord][0].call_deferred("queue_free")
		#chunks.erase(coord)
	var c = Node3D.new()
	chunk_handler.add_child(c)
	chunks[coord] = [c,lod]
	c.position.x = float(coord.x) * chunk_dimensions.x * unit_size
	c.position.z = float(coord.y) * chunk_dimensions.x * unit_size
	
	#populate chunk
	var chunk_pos = Vector2(float(coord.x),float(coord.y))*chunk_dimensions.x * unit_size
	var ground_mesh = MeshInstance3D.new()
	ground_mesh.mesh = gm
	c.add_child(ground_mesh)
	
	
	


##end threaded friendly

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

func randf_from_seed(seed : float) :
	return sin(sin(seed*109873.234)*9843.2323+cos(seed*1083.09832)*234.023)

func rand_vec3_from_seed(seed : float):
	return Vector3(randf_from_seed(seed),randf_from_seed(seed+3287.12345*sin(seed)),randf_from_seed(seed*2342458.023425))

#water plane at y10.0 beaches and mud y15.0 normal y50.0 highlands onward
#normal has biomes 
#biomes include
#old_pine, tall_grass, meadow

