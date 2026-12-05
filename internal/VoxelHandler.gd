extends Node

var active = false
var loaded_chunks:Array[Vector2i] =[]
var chunk_dimensions:Vector2i = Vector2i(16,64)
var unit_size:float = 2.0 #size of individual voxel
var render_distance : int = 24
var current_chunk := Vector2i.ZERO
var t := Thread.new()
var m := Mutex.new()
var threads : Array[Thread] = [
	Thread.new(),
	Thread.new(),
	Thread.new(),
	Thread.new()
]

var world_key = ""

##external interaction

func settup_world(new_key:String) -> void:
	if active:
		save_world(world_key)
	current_chunk = current_chunk + Vector2i(1,1) #just so it updates
	load_world(new_key)
	active = true

func purge_world() -> void: #makes inactive
	if !active:
		return
	active = false
	save_world(world_key)
	for old in get_children(false):
		old.call_deferred("queue_free")
	chunk_deletion_queue = []
	chunk_changes_queue = []
	chunk_changes_queue_lookup = []
	chunks = {}
	edited_chunks = {}

func get_chunk_coords(pos : Vector3) -> Vector2i:
	return Vector2i(int(pos.x / (chunk_dimensions.x*unit_size)),int(pos.z / (chunk_dimensions.x*unit_size)))

func is_safe(pos:Vector3) -> bool:
	if !active:
		return true
	return loaded_chunks.has(get_chunk_coords(pos))

func _physics_process(delta):
	if active:
		var c = get_chunk_coords(PlayerInformation.position)
		if c != current_chunk and !threads_working:
			current_chunk = c
			t.wait_to_finish()
			t.start(queue_chunk_changes)
			print("changed chunk")

var changes_thread = Thread.new()
func set_block(pos : Vector3, val : int) -> void:
	print("setting block")
	var chunk = get_chunk_coords(pos)
	#var coords = Vector3i((pos - Vector3(chunk.x,0.0,chunk.y)*chunk_dimensions.x))
	var local_pos = (pos - Vector3(chunk.x*chunk_dimensions.x*unit_size,0.0,chunk.y*chunk_dimensions.x*unit_size))
	local_pos = clamp(local_pos/unit_size,Vector3.ZERO,Vector3(chunk_dimensions.x-1,chunk_dimensions.y-1,chunk_dimensions.x-1))
	var coords = Vector3i(int(local_pos.x),int(local_pos.y),int(local_pos.z))
	var index = coords_to_index(coords.x,coords.y,coords.z)
	print("setting in chunk " + str(chunk) + " with coords of " + str(coords))
	if chunks.has(chunk):
		m.lock()
		chunks[chunk][2][index] = val
		chunks[chunk][3] = true
		m.unlock()
		
		var to_update = [chunk]
		if coords.x == 0:
			to_update.append(chunk - Vector2i(1,0))
		elif coords.x == chunk_dimensions.x-1:
			to_update.append(chunk + Vector2i(1,0))
		if coords.z == 0:
			to_update.append(chunk - Vector2i(0,1))
		elif coords.z == chunk_dimensions.x-1:
			to_update.append(chunk + Vector2i(0,1))
		for i in to_update:
			if changes_thread.is_started():
				changes_thread.wait_to_finish()
			changes_thread.start(add_chunk_to_queue.bind(i,0))



## saving start

func load_world(key:String) -> void:
	world_key = key
	var subfolder_path = Global.save_filepath + "voxel_data/" + world_key + "/"
	
	var data = SaveHandler.load_file(subfolder_path,"edited_chunks.dat")
	print(data)
	if data != null:
		edited_chunks = data

func save_world(key:String) -> void:
	var subfolder_path = Global.save_filepath + "voxel_data/" + world_key + "/"
	var checkpoint_subfolder_path = Global.save_filepath + "checkpoint/voxel_data/" + world_key + "/"
	
	var data = edited_chunks
	SaveHandler.save_file(subfolder_path,"edited_chunks.dat",data)
	SaveHandler.save_file(checkpoint_subfolder_path,"edited_chunks.dat",data)

##saving end

##thread handling start

var timer = 0.0
var threads_working = false

func queue_chunk_changes() -> void:
	threads_working = true
	timer = 0.0
	var counter = 0
	print("##  chunk changes started from origin " + str(current_chunk) + "  ##")
	for coords in chunks:
		var cp = coords - current_chunk
		if abs(cp.x) > render_distance or abs(cp.y) > render_distance:
			if !chunk_deletion_queue.has(coords):
				chunk_deletion_queue.append(coords)
	var to_do:Array[Vector2i] = []
	var stretch:int = 1
	var stretch_counter:int = 0
	var second_stretch:bool = false
	var dir:Vector2i = Vector2(1,0)
	var pos:Vector2i = current_chunk
	
	for i in range(0,(render_distance*2)**2):
		
		if !chunks.has(pos):
			to_do.append(pos)
		
		pos += dir
		stretch_counter += 1
		if stretch_counter == stretch:
			stretch_counter = 0
			if second_stretch:
				stretch += 1
				second_stretch = false
			else:
				second_stretch = true
			match dir:
				Vector2i(1,0):dir = Vector2i(0,1)
				Vector2i(0,1):dir = Vector2i(-1,0)
				Vector2i(-1,0):dir = Vector2i(0,-1)
				Vector2i(0,-1):dir = Vector2i(1,0)
	
	var chunks_done = false
	while !to_do.is_empty():
		if !active:
			print("## chunk changes aborted after time of " + str(timer) + "  ##")
			threads_working = false
			return
		
		for thread in threads:
			if to_do.is_empty():
				break
			if thread.is_started():
				thread.wait_to_finish()
			thread.start(add_chunk_to_queue.bind(to_do[0],0))
			to_do.remove_at(0)
	
	
	print("##  " + str(counter) + " chunk changes finished with time of " + str(timer) + "  ##")
	threads_working = false

func add_chunk_to_queue(coords:Vector2i,lod:int) -> void:
	if chunk_changes_queue_lookup.has(coords):
		return
	var data:Array[int] = []# get_chunk_data(coords)
	var edited : bool = false
	m.lock()
	if chunks.has(coords):
		var val = chunks[coords][2]
		data = val
		edited = chunks[coords][3]
	elif edited_chunks.has(coords):
		var val = edited_chunks[coords]
		data = val
		edited = true
	else:
		data = generate_chunk_data(coords)
		edited = false
	m.unlock()
	#var m:Mesh = get_chunk_mesh(data,lod)
	#var m:Mesh = get_connected_chunk_mesh_old(data,get_chunk_data(coords+Vector2i(1,0)),get_chunk_data(coords+Vector2i(0,1)),get_chunk_data(coords+Vector2i(1,1)),0)
	var m:Mesh = get_connected_chunk_mesh(data,get_chunk_data(coords+Vector2i(-1,0)),get_chunk_data(coords+Vector2i(0,-1)),get_chunk_data(coords+Vector2i(-1,-1)),0)
	#var m:Mesh = BoxMesh.new()
	chunk_changes_queue.append([coords,lod,m,data,edited])
	chunk_changes_queue_lookup.append(coords)

var chunk_changes_queue_lookup:Array[Vector2i] = [] #used for storing just the coords of chunks already in queue
var chunk_changes_queue:Array[Array] = [
	#[coords, lod, mesh, data, col_shape
]

var chunk_deletion_queue:Array[Vector2i] = [
	#coords
]

func _process(delta):
	if !active:
		return
	timer += delta
	
	#delete old chunks
	for old in chunk_deletion_queue:
		delete_chunk(old)
	chunk_deletion_queue = []
	
	#instance new chunks
	for c in chunk_changes_queue:
		instance_chunk(c[0],c[1],c[2],c[3],c[4])
	chunk_changes_queue = []
	chunk_changes_queue_lookup = []

func delete_chunk(coords:Vector2i) -> void:
	if chunks.has(coords):
		if chunks[coords][3]:
			edited_chunks[coords] = chunks[coords][2]
		chunks[coords][0].call_deferred("queue_free")
		chunks.erase(coords)
		loaded_chunks.erase(coords)

##thread handling end

##generation and meshing start

var height_noise:FastNoiseLite = FastNoiseLite.new()
var height_scale = 32
func generate_chunk_data(coords : Vector2i) -> Array[int]:
	var data:Array[int] = []
	data.resize(chunk_dimensions.x*chunk_dimensions.y*chunk_dimensions.x)
	data.fill(0)
	var x = 0
	var y = 0
	var z = 0
	for i in range(0,data.size()):
		var h = clamp(height_noise.get_noise_2d(x+coords.x*chunk_dimensions.x,z+coords.y*chunk_dimensions.x)*height_scale + 4,1,256)
		var val = voxel.AIR
		if y < h*0.5:
			val = voxel.STONE
		elif y < h:
			val = voxel.DIRT
		data[i] = val
		
		x += 1
		if x >= chunk_dimensions.x:
			x = 0
			y += 1
		if y >= chunk_dimensions.y:
			y = 0
			z += 1
	
	
	return data

func get_chunk_data(coords : Vector2i) -> Array[int]:
	var data:Array[int] = []
	m.lock()
	if chunks.has(coords):
		var val = chunks[coords][2]
		m.unlock()
		return val
	elif edited_chunks.has(coords):
		var val = edited_chunks[coords]
		m.unlock()
		return val
	m.unlock()
	return generate_chunk_data(coords)

func coords_to_index(x:int,y:int,z:int) -> int:
	var i = x + chunk_dimensions.x * (y + (chunk_dimensions.y * z ))
	return i

@onready var ground_mat :Material = load("res://assets/materials/debug_environment_material.tres")
func get_connected_chunk_mesh(data : Array[int], data2 : Array[int], data3 : Array[int], data4 : Array[int], lod : int) -> Mesh:
	#meshing
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	var vert_index = 0
	var x:int = -1 #are updated at end of loop
	var y:int = -1
	var z:int = -1
	var max_indx = chunk_dimensions.x-1
	for index in data:
		var cube_corners:Array[int] = [0,0,0,0,0,0,0,0]
		if !(x < 0 or y < 0 or z < 0):
			cube_corners = [
				data[coords_to_index(x,y,z)],
				data[coords_to_index(x+1,y,z)],
				data[coords_to_index(x+1,y,z+1)],
				data[coords_to_index(x,y,z+1)],
				data[coords_to_index(x,y+1,z)],
				data[coords_to_index(x+1,y+1,z)],
				data[coords_to_index(x+1,y+1,z+1)],
				data[coords_to_index(x,y+1,z+1)],
			]
		elif x<0 and z<0 and y>=0:
				cube_corners = [
					data4[coords_to_index(max_indx,y,max_indx)],
					data3[coords_to_index(x+1,y,max_indx)],
					data[coords_to_index(x+1,y,z+1)],
					data2[coords_to_index(max_indx,y,z+1)],
					data4[coords_to_index(max_indx,y+1,max_indx)],
					data3[coords_to_index(x+1,y+1,max_indx)],
					data[coords_to_index(x+1,y+1,z+1)],
					data2[coords_to_index(max_indx,y+1,z+1)],
				]
		elif x<0:
			if y>=0:
				cube_corners = [
					data2[coords_to_index(max_indx,y,z)],
					data[coords_to_index(x+1,y,z)],
					data[coords_to_index(x+1,y,z+1)],
					data2[coords_to_index(max_indx,y,z+1)],
					data2[coords_to_index(max_indx,y+1,z)],
					data[coords_to_index(x+1,y+1,z)],
					data[coords_to_index(x+1,y+1,z+1)],
					data2[coords_to_index(max_indx,y+1,z+1)],
				]
		elif z<0:
			if y>=0:
				cube_corners = [
					data3[coords_to_index(x,y,max_indx)],
					data3[coords_to_index(x+1,y,max_indx)],
					data[coords_to_index(x+1,y,z+1)],
					data[coords_to_index(x,y,z+1)],
					data3[coords_to_index(x,y+1,max_indx)],
					data3[coords_to_index(x+1,y+1,max_indx)],
					data[coords_to_index(x+1,y+1,z+1)],
					data[coords_to_index(x,y+1,z+1)],
				]
			
		
		var corner_pos:Array[Vector3] = [
			Vector3(x,y,z)*unit_size,
			Vector3(x+1.0,y,z)*unit_size,
			Vector3(x+1.0,y,z+1.0)*unit_size,
			Vector3(x,y,z+1.0)*unit_size,
			Vector3(x,y+1.0,z)*unit_size,
			Vector3(x+1.0,y+1.0,z)*unit_size,
			Vector3(x+1.0,y+1.0,z+1.0)*unit_size,
			Vector3(x,y+1.0,z+1.0)*unit_size,
		]
		
		
		var cubeIndex = 0
		m.lock()
		if info[cube_corners[0]][transparent]: cubeIndex += 1
		if info[cube_corners[1]][transparent]: cubeIndex += 2
		if info[cube_corners[2]][transparent]: cubeIndex += 4
		if info[cube_corners[3]][transparent]: cubeIndex += 8
		if info[cube_corners[4]][transparent]: cubeIndex += 16
		if info[cube_corners[5]][transparent]: cubeIndex += 32
		if info[cube_corners[6]][transparent]: cubeIndex += 64
		if info[cube_corners[7]][transparent]: cubeIndex += 128
		
		var tri = TRIANGLE_TABLE[cubeIndex]
		m.unlock()
		for ix in range(0,int(tri.size()/3)):
			var i = ix*3
			if tri[i] != -1:
				var a = tri[i]
				var b = tri[i+1]
				var c = tri[i+2]
				
				m.lock()
				#point 1
				var e1 = EdgeVertexIndices[a]
				var bl1 = 0.5 + info[cube_corners[e1.x]][scale]-info[cube_corners[e1.y]][scale]
				var p1 = lerp(corner_pos[e1.x],corner_pos[e1.y],bl1)
				var col1 = info[cube_corners[e1.x]][color]
				if cube_corners[e1.x] == voxel.AIR:
					col1 = info[cube_corners[e1.y]][color]
				
				#point 2
				var e2 = EdgeVertexIndices[b]
				var bl2 = 0.5 + info[cube_corners[e2.x]][scale]-info[cube_corners[e2.y]][scale]
				var p2 = lerp(corner_pos[e2.x],corner_pos[e2.y],bl2)
				var col2 = info[cube_corners[e2.x]][color]
				if cube_corners[e2.x] == voxel.AIR:
					col2 = info[cube_corners[e2.y]][color]
				
				#point 3
				var e3 = EdgeVertexIndices[c]
				var bl3 = 0.5 + info[cube_corners[e3.x]][scale]-info[cube_corners[e3.y]][scale]
				var p3 = lerp(corner_pos[e3.x],corner_pos[e3.y],bl3)
				var col3 = info[cube_corners[e3.x]][color]
				if cube_corners[e3.x] == voxel.AIR:
					col3 = info[cube_corners[e3.y]][color]
				
				m.unlock()
				
				
				#normals
				var n = (p3-p1).cross((p2-p1))
				
				var p1i = vertices.rfind(p1)
				if p1i != -1:
					indices.append(p1i)
					normals[p1i] = lerp(normals[p1i],n,0.5).normalized()
				else:
					vertices.append(p1)
					normals.append(n)
					colors.append(col1)
					indices.append(vert_index)
					vert_index += 1
					uvs.append(Vector2(0.5,0.0))
				
				var p2i = vertices.rfind(p2)
				if p2i != -1:
					indices.append(p2i)
					normals[p2i] = lerp(normals[p2i],n,0.5).normalized()
				else:
					vertices.append(p2)
					normals.append(n)
					colors.append(col2)
					indices.append(vert_index)
					vert_index += 1
					uvs.append(Vector2(1.0,1.0))
				
				var p3i = vertices.rfind(p3)
				if p3i != -1:
					indices.append(p3i)
					normals[p3i] = lerp(normals[p3i],n,0.5).normalized()
				else:
					vertices.append(p3)
					normals.append(n)
					colors.append(col3)
					indices.append(vert_index)
					vert_index += 1
					uvs.append(Vector2(0.0,1.0))
				
		x += 1
		if x >= chunk_dimensions.x-1:
			x = -1
			y += 1
		if y >= chunk_dimensions.y-1:
			y = -1
			z += 1
		if z >= chunk_dimensions.x-1: #idek but just in case
			z = -1
	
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
	#var m = BoxMesh.new() ##NOTE to test the speed of meshing
	return m

var chunks = {} #coords : [n,lod,data,edited]

var edited_chunks ={} #coords : data

func instance_chunk(coords : Vector2i, lod : int, m : Mesh, data : Array[int], edited:bool) -> void:
	var n = Node3D.new()
	n.position = Vector3(coords.x*chunk_dimensions.x,0.0,coords.y*chunk_dimensions.x)*unit_size
	add_child(n)
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = m
	n.add_child(mesh_instance)
	var body = StaticBody3D.new()
	var col = CollisionShape3D.new()
	n.add_child(body)
	body.add_child(col)
	col.shape = m.create_trimesh_shape()
	
	if chunks.has(coords):
		chunks[coords][0].call_deferred("queue_free")
	chunks[coords] = [n,lod,data,edited] #finalize
	loaded_chunks.append(coords)

##generation and meshing end

##references start

enum voxel {
	AIR,
	DIRT,
	STONE,
	WOOD
}

enum {
	transparent,
	color,
	scale, 
}

const info = {
	voxel.AIR : {
		transparent : true,
		color : Color.PURPLE,
		scale : 0.5, #N/A
	},
	voxel.DIRT : {
		transparent : false,
		color : Color.SADDLE_BROWN,
		scale : 0.5,
	},
	voxel.STONE : {
		transparent : false,
		color : Color.DIM_GRAY,
		scale : 0.75
	},
	voxel.WOOD : {
		transparent : false,
		color : Color.BROWN,
		scale : 0.25
	},
}

const EDGE_OFFSETS = [
	Vector3(0.5,0.0,0.0), #0  #0 x 1
	Vector3(0.5,0.0,0.5), #1  #1 x 3
	Vector3(0.5,0.0,1.0), #2  #3 x 2
	Vector3(0.5,0.0,0.5), #3  #2 x 0
	Vector3(0.5,1.0,0.0), #4  #4 x 5
	Vector3(0.5,1.0,0.5), #5  #5 x 7
	Vector3(0.5,1.0,1.0), #6  #6 x 7
	Vector3(0.5,1.0,0.5), #7  #6 x 4
	Vector3(0.0,0.5,0.0), #8  #4 x 0
	Vector3(1.0,0.5,0.0), #9  #1 x 5
	Vector3(0.0,0.5,1.0), #10 #7 x 3
	Vector3(1.0,0.5,1.0), #11 #6 x 2
]

const EdgeVertexIndices = [
	Vector2i(0, 1),
	Vector2i(1, 2),
	Vector2i(2, 3),
	Vector2i(3, 0),
	Vector2i(4, 5),
	Vector2i(5, 6),
	Vector2i(6, 7),
	Vector2i(7, 4),
	Vector2i(0, 4),
	Vector2i(1, 5),
	Vector2i(2, 6),
	Vector2i(3, 7),
]

 #For each MC case, a list of triangles, specified as triples of edge indices, terminated by -1
const TRIANGLE_TABLE = [
	[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 8, 3, 9, 8, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, 1, 2, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 2, 10, 0, 2, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[2, 8, 3, 2, 10, 8, 10, 9, 8, -1, -1, -1, -1, -1, -1, -1],
	[3, 11, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 11, 2, 8, 11, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 9, 0, 2, 3, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 11, 2, 1, 9, 11, 9, 8, 11, -1, -1, -1, -1, -1, -1, -1],
	[3, 10, 1, 11, 10, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 10, 1, 0, 8, 10, 8, 11, 10, -1, -1, -1, -1, -1, -1, -1],
	[3, 9, 0, 3, 11, 9, 11, 10, 9, -1, -1, -1, -1, -1, -1, -1],
	[9, 8, 10, 10, 8, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 7, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 3, 0, 7, 3, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 1, 9, 8, 4, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 1, 9, 4, 7, 1, 7, 3, 1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, 8, 4, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 4, 7, 3, 0, 4, 1, 2, 10, -1, -1, -1, -1, -1, -1, -1],
	[9, 2, 10, 9, 0, 2, 8, 4, 7, -1, -1, -1, -1, -1, -1, -1],
	[2, 10, 9, 2, 9, 7, 2, 7, 3, 7, 9, 4, -1, -1, -1, -1],
	[8, 4, 7, 3, 11, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[11, 4, 7, 11, 2, 4, 2, 0, 4, -1, -1, -1, -1, -1, -1, -1],
	[9, 0, 1, 8, 4, 7, 2, 3, 11, -1, -1, -1, -1, -1, -1, -1],
	[4, 7, 11, 9, 4, 11, 9, 11, 2, 9, 2, 1, -1, -1, -1, -1],
	[3, 10, 1, 3, 11, 10, 7, 8, 4, -1, -1, -1, -1, -1, -1, -1],
	[1, 11, 10, 1, 4, 11, 1, 0, 4, 7, 11, 4, -1, -1, -1, -1],
	[4, 7, 8, 9, 0, 11, 9, 11, 10, 11, 0, 3, -1, -1, -1, -1],
	[4, 7, 11, 4, 11, 9, 9, 11, 10, -1, -1, -1, -1, -1, -1, -1],
	[9, 5, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 5, 4, 0, 8, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 5, 4, 1, 5, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[8, 5, 4, 8, 3, 5, 3, 1, 5, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, 9, 5, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 0, 8, 1, 2, 10, 4, 9, 5, -1, -1, -1, -1, -1, -1, -1],
	[5, 2, 10, 5, 4, 2, 4, 0, 2, -1, -1, -1, -1, -1, -1, -1],
	[2, 10, 5, 3, 2, 5, 3, 5, 4, 3, 4, 8, -1, -1, -1, -1],
	[9, 5, 4, 2, 3, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 11, 2, 0, 8, 11, 4, 9, 5, -1, -1, -1, -1, -1, -1, -1],
	[0, 5, 4, 0, 1, 5, 2, 3, 11, -1, -1, -1, -1, -1, -1, -1],
	[2, 1, 5, 2, 5, 8, 2, 8, 11, 4, 8, 5, -1, -1, -1, -1],
	[10, 3, 11, 10, 1, 3, 9, 5, 4, -1, -1, -1, -1, -1, -1, -1],
	[4, 9, 5, 0, 8, 1, 8, 10, 1, 8, 11, 10, -1, -1, -1, -1],
	[5, 4, 0, 5, 0, 11, 5, 11, 10, 11, 0, 3, -1, -1, -1, -1],
	[5, 4, 8, 5, 8, 10, 10, 8, 11, -1, -1, -1, -1, -1, -1, -1],
	[9, 7, 8, 5, 7, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 3, 0, 9, 5, 3, 5, 7, 3, -1, -1, -1, -1, -1, -1, -1],
	[0, 7, 8, 0, 1, 7, 1, 5, 7, -1, -1, -1, -1, -1, -1, -1],
	[1, 5, 3, 3, 5, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 7, 8, 9, 5, 7, 10, 1, 2, -1, -1, -1, -1, -1, -1, -1],
	[10, 1, 2, 9, 5, 0, 5, 3, 0, 5, 7, 3, -1, -1, -1, -1],
	[8, 0, 2, 8, 2, 5, 8, 5, 7, 10, 5, 2, -1, -1, -1, -1],
	[2, 10, 5, 2, 5, 3, 3, 5, 7, -1, -1, -1, -1, -1, -1, -1],
	[7, 9, 5, 7, 8, 9, 3, 11, 2, -1, -1, -1, -1, -1, -1, -1],
	[9, 5, 7, 9, 7, 2, 9, 2, 0, 2, 7, 11, -1, -1, -1, -1],
	[2, 3, 11, 0, 1, 8, 1, 7, 8, 1, 5, 7, -1, -1, -1, -1],
	[11, 2, 1, 11, 1, 7, 7, 1, 5, -1, -1, -1, -1, -1, -1, -1],
	[9, 5, 8, 8, 5, 7, 10, 1, 3, 10, 3, 11, -1, -1, -1, -1],
	[5, 7, 0, 5, 0, 9, 7, 11, 0, 1, 0, 10, 11, 10, 0, -1],
	[11, 10, 0, 11, 0, 3, 10, 5, 0, 8, 0, 7, 5, 7, 0, -1],
	[11, 10, 5, 7, 11, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[10, 6, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, 5, 10, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 0, 1, 5, 10, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 8, 3, 1, 9, 8, 5, 10, 6, -1, -1, -1, -1, -1, -1, -1],
	[1, 6, 5, 2, 6, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 6, 5, 1, 2, 6, 3, 0, 8, -1, -1, -1, -1, -1, -1, -1],
	[9, 6, 5, 9, 0, 6, 0, 2, 6, -1, -1, -1, -1, -1, -1, -1],
	[5, 9, 8, 5, 8, 2, 5, 2, 6, 3, 2, 8, -1, -1, -1, -1],
	[2, 3, 11, 10, 6, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[11, 0, 8, 11, 2, 0, 10, 6, 5, -1, -1, -1, -1, -1, -1, -1],
	[0, 1, 9, 2, 3, 11, 5, 10, 6, -1, -1, -1, -1, -1, -1, -1],
	[5, 10, 6, 1, 9, 2, 9, 11, 2, 9, 8, 11, -1, -1, -1, -1],
	[6, 3, 11, 6, 5, 3, 5, 1, 3, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 11, 0, 11, 5, 0, 5, 1, 5, 11, 6, -1, -1, -1, -1],
	[3, 11, 6, 0, 3, 6, 0, 6, 5, 0, 5, 9, -1, -1, -1, -1],
	[6, 5, 9, 6, 9, 11, 11, 9, 8, -1, -1, -1, -1, -1, -1, -1],
	[5, 10, 6, 4, 7, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 3, 0, 4, 7, 3, 6, 5, 10, -1, -1, -1, -1, -1, -1, -1],
	[1, 9, 0, 5, 10, 6, 8, 4, 7, -1, -1, -1, -1, -1, -1, -1],
	[10, 6, 5, 1, 9, 7, 1, 7, 3, 7, 9, 4, -1, -1, -1, -1],
	[6, 1, 2, 6, 5, 1, 4, 7, 8, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 5, 5, 2, 6, 3, 0, 4, 3, 4, 7, -1, -1, -1, -1],
	[8, 4, 7, 9, 0, 5, 0, 6, 5, 0, 2, 6, -1, -1, -1, -1],
	[7, 3, 9, 7, 9, 4, 3, 2, 9, 5, 9, 6, 2, 6, 9, -1],
	[3, 11, 2, 7, 8, 4, 10, 6, 5, -1, -1, -1, -1, -1, -1, -1],
	[5, 10, 6, 4, 7, 2, 4, 2, 0, 2, 7, 11, -1, -1, -1, -1],
	[0, 1, 9, 4, 7, 8, 2, 3, 11, 5, 10, 6, -1, -1, -1, -1],
	[9, 2, 1, 9, 11, 2, 9, 4, 11, 7, 11, 4, 5, 10, 6, -1],
	[8, 4, 7, 3, 11, 5, 3, 5, 1, 5, 11, 6, -1, -1, -1, -1],
	[5, 1, 11, 5, 11, 6, 1, 0, 11, 7, 11, 4, 0, 4, 11, -1],
	[0, 5, 9, 0, 6, 5, 0, 3, 6, 11, 6, 3, 8, 4, 7, -1],
	[6, 5, 9, 6, 9, 11, 4, 7, 9, 7, 11, 9, -1, -1, -1, -1],
	[10, 4, 9, 6, 4, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 10, 6, 4, 9, 10, 0, 8, 3, -1, -1, -1, -1, -1, -1, -1],
	[10, 0, 1, 10, 6, 0, 6, 4, 0, -1, -1, -1, -1, -1, -1, -1],
	[8, 3, 1, 8, 1, 6, 8, 6, 4, 6, 1, 10, -1, -1, -1, -1],
	[1, 4, 9, 1, 2, 4, 2, 6, 4, -1, -1, -1, -1, -1, -1, -1],
	[3, 0, 8, 1, 2, 9, 2, 4, 9, 2, 6, 4, -1, -1, -1, -1],
	[0, 2, 4, 4, 2, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[8, 3, 2, 8, 2, 4, 4, 2, 6, -1, -1, -1, -1, -1, -1, -1],
	[10, 4, 9, 10, 6, 4, 11, 2, 3, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 2, 2, 8, 11, 4, 9, 10, 4, 10, 6, -1, -1, -1, -1],
	[3, 11, 2, 0, 1, 6, 0, 6, 4, 6, 1, 10, -1, -1, -1, -1],
	[6, 4, 1, 6, 1, 10, 4, 8, 1, 2, 1, 11, 8, 11, 1, -1],
	[9, 6, 4, 9, 3, 6, 9, 1, 3, 11, 6, 3, -1, -1, -1, -1],
	[8, 11, 1, 8, 1, 0, 11, 6, 1, 9, 1, 4, 6, 4, 1, -1],
	[3, 11, 6, 3, 6, 0, 0, 6, 4, -1, -1, -1, -1, -1, -1, -1],
	[6, 4, 8, 11, 6, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[7, 10, 6, 7, 8, 10, 8, 9, 10, -1, -1, -1, -1, -1, -1, -1],
	[0, 7, 3, 0, 10, 7, 0, 9, 10, 6, 7, 10, -1, -1, -1, -1],
	[10, 6, 7, 1, 10, 7, 1, 7, 8, 1, 8, 0, -1, -1, -1, -1],
	[10, 6, 7, 10, 7, 1, 1, 7, 3, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 6, 1, 6, 8, 1, 8, 9, 8, 6, 7, -1, -1, -1, -1],
	[2, 6, 9, 2, 9, 1, 6, 7, 9, 0, 9, 3, 7, 3, 9, -1],
	[7, 8, 0, 7, 0, 6, 6, 0, 2, -1, -1, -1, -1, -1, -1, -1],
	[7, 3, 2, 6, 7, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[2, 3, 11, 10, 6, 8, 10, 8, 9, 8, 6, 7, -1, -1, -1, -1],
	[2, 0, 7, 2, 7, 11, 0, 9, 7, 6, 7, 10, 9, 10, 7, -1],
	[1, 8, 0, 1, 7, 8, 1, 10, 7, 6, 7, 10, 2, 3, 11, -1],
	[11, 2, 1, 11, 1, 7, 10, 6, 1, 6, 7, 1, -1, -1, -1, -1],
	[8, 9, 6, 8, 6, 7, 9, 1, 6, 11, 6, 3, 1, 3, 6, -1],
	[0, 9, 1, 11, 6, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[7, 8, 0, 7, 0, 6, 3, 11, 0, 11, 6, 0, -1, -1, -1, -1],
	[7, 11, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[7, 6, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 0, 8, 11, 7, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 1, 9, 11, 7, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[8, 1, 9, 8, 3, 1, 11, 7, 6, -1, -1, -1, -1, -1, -1, -1],
	[10, 1, 2, 6, 11, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, 3, 0, 8, 6, 11, 7, -1, -1, -1, -1, -1, -1, -1],
	[2, 9, 0, 2, 10, 9, 6, 11, 7, -1, -1, -1, -1, -1, -1, -1],
	[6, 11, 7, 2, 10, 3, 10, 8, 3, 10, 9, 8, -1, -1, -1, -1],
	[7, 2, 3, 6, 2, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[7, 0, 8, 7, 6, 0, 6, 2, 0, -1, -1, -1, -1, -1, -1, -1],
	[2, 7, 6, 2, 3, 7, 0, 1, 9, -1, -1, -1, -1, -1, -1, -1],
	[1, 6, 2, 1, 8, 6, 1, 9, 8, 8, 7, 6, -1, -1, -1, -1],
	[10, 7, 6, 10, 1, 7, 1, 3, 7, -1, -1, -1, -1, -1, -1, -1],
	[10, 7, 6, 1, 7, 10, 1, 8, 7, 1, 0, 8, -1, -1, -1, -1],
	[0, 3, 7, 0, 7, 10, 0, 10, 9, 6, 10, 7, -1, -1, -1, -1],
	[7, 6, 10, 7, 10, 8, 8, 10, 9, -1, -1, -1, -1, -1, -1, -1],
	[6, 8, 4, 11, 8, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 6, 11, 3, 0, 6, 0, 4, 6, -1, -1, -1, -1, -1, -1, -1],
	[8, 6, 11, 8, 4, 6, 9, 0, 1, -1, -1, -1, -1, -1, -1, -1],
	[9, 4, 6, 9, 6, 3, 9, 3, 1, 11, 3, 6, -1, -1, -1, -1],
	[6, 8, 4, 6, 11, 8, 2, 10, 1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, 3, 0, 11, 0, 6, 11, 0, 4, 6, -1, -1, -1, -1],
	[4, 11, 8, 4, 6, 11, 0, 2, 9, 2, 10, 9, -1, -1, -1, -1],
	[10, 9, 3, 10, 3, 2, 9, 4, 3, 11, 3, 6, 4, 6, 3, -1],
	[8, 2, 3, 8, 4, 2, 4, 6, 2, -1, -1, -1, -1, -1, -1, -1],
	[0, 4, 2, 4, 6, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 9, 0, 2, 3, 4, 2, 4, 6, 4, 3, 8, -1, -1, -1, -1],
	[1, 9, 4, 1, 4, 2, 2, 4, 6, -1, -1, -1, -1, -1, -1, -1],
	[8, 1, 3, 8, 6, 1, 8, 4, 6, 6, 10, 1, -1, -1, -1, -1],
	[10, 1, 0, 10, 0, 6, 6, 0, 4, -1, -1, -1, -1, -1, -1, -1],
	[4, 6, 3, 4, 3, 8, 6, 10, 3, 0, 3, 9, 10, 9, 3, -1],
	[10, 9, 4, 6, 10, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 9, 5, 7, 6, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, 4, 9, 5, 11, 7, 6, -1, -1, -1, -1, -1, -1, -1],
	[5, 0, 1, 5, 4, 0, 7, 6, 11, -1, -1, -1, -1, -1, -1, -1],
	[11, 7, 6, 8, 3, 4, 3, 5, 4, 3, 1, 5, -1, -1, -1, -1],
	[9, 5, 4, 10, 1, 2, 7, 6, 11, -1, -1, -1, -1, -1, -1, -1],
	[6, 11, 7, 1, 2, 10, 0, 8, 3, 4, 9, 5, -1, -1, -1, -1],
	[7, 6, 11, 5, 4, 10, 4, 2, 10, 4, 0, 2, -1, -1, -1, -1],
	[3, 4, 8, 3, 5, 4, 3, 2, 5, 10, 5, 2, 11, 7, 6, -1],
	[7, 2, 3, 7, 6, 2, 5, 4, 9, -1, -1, -1, -1, -1, -1, -1],
	[9, 5, 4, 0, 8, 6, 0, 6, 2, 6, 8, 7, -1, -1, -1, -1],
	[3, 6, 2, 3, 7, 6, 1, 5, 0, 5, 4, 0, -1, -1, -1, -1],
	[6, 2, 8, 6, 8, 7, 2, 1, 8, 4, 8, 5, 1, 5, 8, -1],
	[9, 5, 4, 10, 1, 6, 1, 7, 6, 1, 3, 7, -1, -1, -1, -1],
	[1, 6, 10, 1, 7, 6, 1, 0, 7, 8, 7, 0, 9, 5, 4, -1],
	[4, 0, 10, 4, 10, 5, 0, 3, 10, 6, 10, 7, 3, 7, 10, -1],
	[7, 6, 10, 7, 10, 8, 5, 4, 10, 4, 8, 10, -1, -1, -1, -1],
	[6, 9, 5, 6, 11, 9, 11, 8, 9, -1, -1, -1, -1, -1, -1, -1],
	[3, 6, 11, 0, 6, 3, 0, 5, 6, 0, 9, 5, -1, -1, -1, -1],
	[0, 11, 8, 0, 5, 11, 0, 1, 5, 5, 6, 11, -1, -1, -1, -1],
	[6, 11, 3, 6, 3, 5, 5, 3, 1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 10, 9, 5, 11, 9, 11, 8, 11, 5, 6, -1, -1, -1, -1],
	[0, 11, 3, 0, 6, 11, 0, 9, 6, 5, 6, 9, 1, 2, 10, -1],
	[11, 8, 5, 11, 5, 6, 8, 0, 5, 10, 5, 2, 0, 2, 5, -1],
	[6, 11, 3, 6, 3, 5, 2, 10, 3, 10, 5, 3, -1, -1, -1, -1],
	[5, 8, 9, 5, 2, 8, 5, 6, 2, 3, 8, 2, -1, -1, -1, -1],
	[9, 5, 6, 9, 6, 0, 0, 6, 2, -1, -1, -1, -1, -1, -1, -1],
	[1, 5, 8, 1, 8, 0, 5, 6, 8, 3, 8, 2, 6, 2, 8, -1],
	[1, 5, 6, 2, 1, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 3, 6, 1, 6, 10, 3, 8, 6, 5, 6, 9, 8, 9, 6, -1],
	[10, 1, 0, 10, 0, 6, 9, 5, 0, 5, 6, 0, -1, -1, -1, -1],
	[0, 3, 8, 5, 6, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[10, 5, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[11, 5, 10, 7, 5, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[11, 5, 10, 11, 7, 5, 8, 3, 0, -1, -1, -1, -1, -1, -1, -1],
	[5, 11, 7, 5, 10, 11, 1, 9, 0, -1, -1, -1, -1, -1, -1, -1],
	[10, 7, 5, 10, 11, 7, 9, 8, 1, 8, 3, 1, -1, -1, -1, -1],
	[11, 1, 2, 11, 7, 1, 7, 5, 1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, 1, 2, 7, 1, 7, 5, 7, 2, 11, -1, -1, -1, -1],
	[9, 7, 5, 9, 2, 7, 9, 0, 2, 2, 11, 7, -1, -1, -1, -1],
	[7, 5, 2, 7, 2, 11, 5, 9, 2, 3, 2, 8, 9, 8, 2, -1],
	[2, 5, 10, 2, 3, 5, 3, 7, 5, -1, -1, -1, -1, -1, -1, -1],
	[8, 2, 0, 8, 5, 2, 8, 7, 5, 10, 2, 5, -1, -1, -1, -1],
	[9, 0, 1, 5, 10, 3, 5, 3, 7, 3, 10, 2, -1, -1, -1, -1],
	[9, 8, 2, 9, 2, 1, 8, 7, 2, 10, 2, 5, 7, 5, 2, -1],
	[1, 3, 5, 3, 7, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 7, 0, 7, 1, 1, 7, 5, -1, -1, -1, -1, -1, -1, -1],
	[9, 0, 3, 9, 3, 5, 5, 3, 7, -1, -1, -1, -1, -1, -1, -1],
	[9, 8, 7, 5, 9, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[5, 8, 4, 5, 10, 8, 10, 11, 8, -1, -1, -1, -1, -1, -1, -1],
	[5, 0, 4, 5, 11, 0, 5, 10, 11, 11, 3, 0, -1, -1, -1, -1],
	[0, 1, 9, 8, 4, 10, 8, 10, 11, 10, 4, 5, -1, -1, -1, -1],
	[10, 11, 4, 10, 4, 5, 11, 3, 4, 9, 4, 1, 3, 1, 4, -1],
	[2, 5, 1, 2, 8, 5, 2, 11, 8, 4, 5, 8, -1, -1, -1, -1],
	[0, 4, 11, 0, 11, 3, 4, 5, 11, 2, 11, 1, 5, 1, 11, -1],
	[0, 2, 5, 0, 5, 9, 2, 11, 5, 4, 5, 8, 11, 8, 5, -1],
	[9, 4, 5, 2, 11, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[2, 5, 10, 3, 5, 2, 3, 4, 5, 3, 8, 4, -1, -1, -1, -1],
	[5, 10, 2, 5, 2, 4, 4, 2, 0, -1, -1, -1, -1, -1, -1, -1],
	[3, 10, 2, 3, 5, 10, 3, 8, 5, 4, 5, 8, 0, 1, 9, -1],
	[5, 10, 2, 5, 2, 4, 1, 9, 2, 9, 4, 2, -1, -1, -1, -1],
	[8, 4, 5, 8, 5, 3, 3, 5, 1, -1, -1, -1, -1, -1, -1, -1],
	[0, 4, 5, 1, 0, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[8, 4, 5, 8, 5, 3, 9, 0, 5, 0, 3, 5, -1, -1, -1, -1],
	[9, 4, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 11, 7, 4, 9, 11, 9, 10, 11, -1, -1, -1, -1, -1, -1, -1],
	[0, 8, 3, 4, 9, 7, 9, 11, 7, 9, 10, 11, -1, -1, -1, -1],
	[1, 10, 11, 1, 11, 4, 1, 4, 0, 7, 4, 11, -1, -1, -1, -1],
	[3, 1, 4, 3, 4, 8, 1, 10, 4, 7, 4, 11, 10, 11, 4, -1],
	[4, 11, 7, 9, 11, 4, 9, 2, 11, 9, 1, 2, -1, -1, -1, -1],
	[9, 7, 4, 9, 11, 7, 9, 1, 11, 2, 11, 1, 0, 8, 3, -1],
	[11, 7, 4, 11, 4, 2, 2, 4, 0, -1, -1, -1, -1, -1, -1, -1],
	[11, 7, 4, 11, 4, 2, 8, 3, 4, 3, 2, 4, -1, -1, -1, -1],
	[2, 9, 10, 2, 7, 9, 2, 3, 7, 7, 4, 9, -1, -1, -1, -1],
	[9, 10, 7, 9, 7, 4, 10, 2, 7, 8, 7, 0, 2, 0, 7, -1],
	[3, 7, 10, 3, 10, 2, 7, 4, 10, 1, 10, 0, 4, 0, 10, -1],
	[1, 10, 2, 8, 7, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 9, 1, 4, 1, 7, 7, 1, 3, -1, -1, -1, -1, -1, -1, -1],
	[4, 9, 1, 4, 1, 7, 0, 8, 1, 8, 7, 1, -1, -1, -1, -1],
	[4, 0, 3, 7, 4, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[4, 8, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[9, 10, 8, 10, 11, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 0, 9, 3, 9, 11, 11, 9, 10, -1, -1, -1, -1, -1, -1, -1],
	[0, 1, 10, 0, 10, 8, 8, 10, 11, -1, -1, -1, -1, -1, -1, -1],
	[3, 1, 10, 11, 3, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 2, 11, 1, 11, 9, 9, 11, 8, -1, -1, -1, -1, -1, -1, -1],
	[3, 0, 9, 3, 9, 11, 1, 2, 9, 2, 11, 9, -1, -1, -1, -1],
	[0, 2, 11, 8, 0, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[3, 2, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[2, 3, 8, 2, 8, 10, 10, 8, 9, -1, -1, -1, -1, -1, -1, -1],
	[9, 10, 2, 0, 9, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[2, 3, 8, 2, 8, 10, 0, 1, 8, 1, 10, 8, -1, -1, -1, -1],
	[1, 10, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[1, 3, 8, 9, 1, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 9, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[0, 3, 8, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
	[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]]

##references end




