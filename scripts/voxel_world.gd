extends Node3D
##NOTE this is an outdated version of the current implementation on Autoloaded VoxelHandler
##thank you for your service o7

@onready var chunk_handler = $chunkHandler
@export var ground_mat : Material
var unit_size:float = 2.0 #size of individual voxel
var chunk_dimensions:Vector2i=Vector2i(8,128)#Vector2i(64,256)
var render_distance : int = 6
var current_chunk := Vector2i.ZERO
var t := Thread.new()
var m := Mutex.new()
var threads : Array[Thread] = [
	Thread.new(),
	Thread.new(),
	Thread.new(),
	Thread.new()
]


func _ready():
	VoxelInformation.unit_size = unit_size
	VoxelInformation.chunk_dimensions = chunk_dimensions
	current_chunk = get_chunk_coords(PlayerInformation.position)
	var d = get_chunk_mesh(get_chunk_data(current_chunk),0)
	add_chunk_to_queue(current_chunk,0)
	t.start(queue_chunk_changes)

var timer = 0.0
func _physics_process(delta):
	timer += delta
	var c = get_chunk_coords(PlayerInformation.position)
	if c != current_chunk and !threads_working:
		current_chunk = c
		t.wait_to_finish()
		t.start(queue_chunk_changes)
		print("changed chunk")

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
	
	#for x in range(-render_distance,render_distance):
		#for y in range(-render_distance,render_distance):
			#var pos = Vector2i(x,y) + current_chunk
			#add_chunk_to_queue(pos,0)
			#counter += 1
	
	var to_do:Array[Vector2i] = []
	#for x in range(-render_distance,render_distance):
		#for y in range(-render_distance,render_distance):
			#var pos = Vector2i(x,y) + current_chunk
			#if !chunks.has(pos):
				#to_do.append(pos)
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
		for thread in threads:
			if to_do.is_empty():
				break
			if thread.is_started():
				thread.wait_to_finish()
			thread.start(add_chunk_to_queue.bind(to_do[0],0))
			to_do.remove_at(0)
	
	#while !chunks_done:
		#var all_good = true
		#for thread in threads:
			#if !thread.is_alive() and !to_do.is_empty():
				#thread.start(add_chunk_to_queue.bind(to_do[0],0))
				#to_do.remove_at(0)
			#if thread.is_alive():
				#all_good = false
		#if all_good and to_do.is_empty():
			#chunks_done = true
		#dont have to delete threads manually they should auto queue for deletion
	
	
	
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
	selection_stuff()
	
		#delete old chunks
	for old in chunk_deletion_queue:
		delete_chunk(old)
		#if chunks.has(old):
			#if chunks[old][3]:
				#edited_chunks[old] = chunks[old][2]
			#chunks[old][0].call_deferred("queue_free")
			#chunks.erase(old)
			#VoxelInformation.loaded_chunks.erase(old)
	chunk_deletion_queue = []
	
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
		VoxelInformation.loaded_chunks.erase(coords)

func get_chunk_coords(pos : Vector3) -> Vector2i:
	return Vector2i(int(pos.x / (chunk_dimensions.x*unit_size)),int(pos.z / (chunk_dimensions.x*unit_size)))

func coords_to_index(x:int,y:int,z:int) -> int:
	var i = x + chunk_dimensions.x * (y + (chunk_dimensions.y * z ))
	return i



##start generation
@export var height_noise:FastNoiseLite
@export var height_scale = 32
func generate_chunk_data(coords : Vector2i) -> Array[int]:
	var data:Array[int] = []
	data.resize(chunk_dimensions.x*chunk_dimensions.y*chunk_dimensions.x)
	data.fill(0)
	var x = 0
	var y = 0
	var z = 0
	for i in range(0,data.size()):
		var h = clamp(height_noise.get_noise_2d(x+coords.x*chunk_dimensions.x,z+coords.y*chunk_dimensions.x)*height_scale + 4,1,256)
		var val = VoxelInformation.V_AIR
		if y < h*0.5:
			val = VoxelInformation.V_STONE
		elif y < h:
			val = VoxelInformation.V_DIRT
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

##end generation

func get_connected_chunk_mesh_old(data : Array[int], data2 : Array[int], data3 : Array[int], data4 : Array[int], lod : int) -> Mesh:
	#meshing
	
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	var vert_index = 0
	var x:int = 0 #are updated at end of loop
	var y:int = 0
	var z:int = 0
	for index in data:
		var cube_corners:Array[int] = [0,0,0,0,0,0,0,0]
		if !(x >= chunk_dimensions.x-1 or y >= chunk_dimensions.y-1 or z >= chunk_dimensions.x-1):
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
		elif x>= chunk_dimensions.x-1 and z >= chunk_dimensions.x-1 and y < chunk_dimensions.y-1:
				cube_corners = [
					data[coords_to_index(x,y,z)],
					data2[coords_to_index(0,y,z)],
					data4[coords_to_index(0,y,0)],
					data3[coords_to_index(x,y,0)],
					data[coords_to_index(x,y+1,z)],
					data2[coords_to_index(0,y+1,z)],
					data4[coords_to_index(0,y+1,0)],
					data3[coords_to_index(x,y+1,0)],
				]
		elif x >= chunk_dimensions.x-1:
			if y < chunk_dimensions.y-1:
				cube_corners = [
					data[coords_to_index(x,y,z)],
					data2[coords_to_index(0,y,z)],
					data2[coords_to_index(0,y,z+1)],
					data[coords_to_index(x,y,z+1)],
					data[coords_to_index(x,y+1,z)],
					data2[coords_to_index(0,y+1,z)],
					data2[coords_to_index(0,y+1,z+1)],
					data[coords_to_index(x,y+1,z+1)],
				]
		elif z >= chunk_dimensions.x-1:
			if y < chunk_dimensions.y-1:
				cube_corners = [
					data[coords_to_index(x,y,z)],
					data[coords_to_index(x+1,y,z)],
					data3[coords_to_index(x+1,y,0)],
					data3[coords_to_index(x,y,0)],
					data[coords_to_index(x,y+1,z)],
					data[coords_to_index(x+1,y+1,z)],
					data3[coords_to_index(x+1,y+1,0)],
					data3[coords_to_index(x,y+1,0)],
				]
			
		
		var corner_pos:Array[Vector3] = [
			Vector3(x,y,z),
			Vector3(x+1.0,y,z),
			Vector3(x+1.0,y,z+1.0),
			Vector3(x,y,z+1.0),
			Vector3(x,y+1.0,z),
			Vector3(x+1.0,y+1.0,z),
			Vector3(x+1.0,y+1.0,z+1.0),
			Vector3(x,y+1.0,z+1.0),
		]
		
		
		var cubeIndex = 0
		if VoxelInformation.info[cube_corners[0]][VoxelInformation.transparent]: cubeIndex += 1
		if VoxelInformation.info[cube_corners[1]][VoxelInformation.transparent]: cubeIndex += 2
		if VoxelInformation.info[cube_corners[2]][VoxelInformation.transparent]: cubeIndex += 4
		if VoxelInformation.info[cube_corners[3]][VoxelInformation.transparent]: cubeIndex += 8
		if VoxelInformation.info[cube_corners[4]][VoxelInformation.transparent]: cubeIndex += 16
		if VoxelInformation.info[cube_corners[5]][VoxelInformation.transparent]: cubeIndex += 32
		if VoxelInformation.info[cube_corners[6]][VoxelInformation.transparent]: cubeIndex += 64
		if VoxelInformation.info[cube_corners[7]][VoxelInformation.transparent]: cubeIndex += 128
		
		var tri = VoxelInformation.TRIANGLE_TABLE[cubeIndex]
		var pos = Vector3(x,y,z)
		for ix in range(0,int(tri.size()/3)):
			var i = ix*3
			if tri[i] != -1:
				var a = tri[i]
				var b = tri[i+1]
				var c = tri[i+2]
				
				
				#point 1
				var e1 = VoxelInformation.EdgeVertexIndices[a]
				var bl1 = 0.5 + VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e1.y]][VoxelInformation.scale]
				var p1 = lerp(corner_pos[e1.x],corner_pos[e1.y],bl1)
				colors.append(VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.color])
				vertices.append(p1)
				uvs.append(Vector2.ZERO)
				indices.append(vert_index)
				vert_index += 1
				
				#point 2
				var e2 = VoxelInformation.EdgeVertexIndices[b]
				var bl2 = 0.5 + VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e2.y]][VoxelInformation.scale]
				var p2 = lerp(corner_pos[e2.x],corner_pos[e2.y],bl2)
				colors.append(VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.color])
				vertices.append(p2)
				uvs.append(Vector2.ZERO)
				indices.append(vert_index)
				vert_index += 1
				
				#point 3
				var e3 = VoxelInformation.EdgeVertexIndices[c]
				var bl3 = 0.5 + VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e3.y]][VoxelInformation.scale]
				var p3 = lerp(corner_pos[e3.x],corner_pos[e3.y],bl3)
				colors.append(VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.color])
				vertices.append(p3)
				uvs.append(Vector2.ZERO)
				indices.append(vert_index)
				vert_index += 1
				
				#normals
				var n = (p3-p1).cross((p2-p1))
				normals.append(n)
				normals.append(n)
				normals.append(n)
		x += 1
		if x >= chunk_dimensions.x:
			x = 0
			y += 1
		if y >= chunk_dimensions.y:
			y = 0
			z += 1
		if z >= chunk_dimensions.x: #idek but just in case
			z = 0
	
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
	return m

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
		if VoxelInformation.info[cube_corners[0]][VoxelInformation.transparent]: cubeIndex += 1
		if VoxelInformation.info[cube_corners[1]][VoxelInformation.transparent]: cubeIndex += 2
		if VoxelInformation.info[cube_corners[2]][VoxelInformation.transparent]: cubeIndex += 4
		if VoxelInformation.info[cube_corners[3]][VoxelInformation.transparent]: cubeIndex += 8
		if VoxelInformation.info[cube_corners[4]][VoxelInformation.transparent]: cubeIndex += 16
		if VoxelInformation.info[cube_corners[5]][VoxelInformation.transparent]: cubeIndex += 32
		if VoxelInformation.info[cube_corners[6]][VoxelInformation.transparent]: cubeIndex += 64
		if VoxelInformation.info[cube_corners[7]][VoxelInformation.transparent]: cubeIndex += 128
		
		var tri = VoxelInformation.TRIANGLE_TABLE[cubeIndex]
		m.unlock()
		for ix in range(0,int(tri.size()/3)):
			var i = ix*3
			if tri[i] != -1:
				var a = tri[i]
				var b = tri[i+1]
				var c = tri[i+2]
				
				m.lock()
				#point 1
				var e1 = VoxelInformation.EdgeVertexIndices[a]
				var bl1 = 0.5 + VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e1.y]][VoxelInformation.scale]
				var p1 = lerp(corner_pos[e1.x],corner_pos[e1.y],bl1)
				var col1 = VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.color]
				if cube_corners[e1.x] == VoxelInformation.V_AIR:
					col1 = VoxelInformation.info[cube_corners[e1.y]][VoxelInformation.color]
				
				#point 2
				var e2 = VoxelInformation.EdgeVertexIndices[b]
				var bl2 = 0.5 + VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e2.y]][VoxelInformation.scale]
				var p2 = lerp(corner_pos[e2.x],corner_pos[e2.y],bl2)
				var col2 = VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.color]
				if cube_corners[e2.x] == VoxelInformation.V_AIR:
					col2 = VoxelInformation.info[cube_corners[e2.y]][VoxelInformation.color]
				
				#point 3
				var e3 = VoxelInformation.EdgeVertexIndices[c]
				var bl3 = 0.5 + VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e3.y]][VoxelInformation.scale]
				var p3 = lerp(corner_pos[e3.x],corner_pos[e3.y],bl3)
				var col3 = VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.color]
				if cube_corners[e3.x] == VoxelInformation.V_AIR:
					col3 = VoxelInformation.info[cube_corners[e3.y]][VoxelInformation.color]
				
				m.unlock()
				
				#colors.append(col1)
				#vertices.append(p1)
				#uvs.append(Vector2.ZERO)
				#indices.append(vert_index)
				#vert_index += 1
				#colors.append(col2)
				#vertices.append(p2)
				#uvs.append(Vector2.ZERO)
				#indices.append(vert_index)
				#vert_index += 1
				#colors.append(col3)
				#vertices.append(p3)
				#uvs.append(Vector2.ZERO)
				#indices.append(vert_index)
				#vert_index += 1
				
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

func get_chunk_mesh(data : Array[int], lod : int) -> Mesh:
	
	#meshing
	
	var arr_mesh = ArrayMesh.new()
	var vertices:PackedVector3Array = []
	var indices = PackedInt32Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	
	#vertices.append(Vector3.ZERO)
	#vertices.append(Vector3(1.0,0.0,0.0))
	#vertices.append(Vector3(0.0,0.0,1.0))
	#indices.append(0)
	#indices.append(1)
	#indices.append(2)
	#uvs.append(Vector2.ZERO)
	#uvs.append(Vector2.ZERO)
	#uvs.append(Vector2.ZERO)
	#normals.append(Vector3.UP)
	#normals.append(Vector3.UP)
	#normals.append(Vector3.UP)
	#colors.append(Color.WHITE)
	#colors.append(Color.WHITE)
	#colors.append(Color.WHITE)
	var vert_index = 0
	var x:int = 0 #are updated at end of loop
	var y:int = 0
	var z:int = 0
	for index in data:
		if !(x >= chunk_dimensions.x-1 or y >= chunk_dimensions.y-1 or z >= chunk_dimensions.x-1):
			var cube_corners:Array[int] = [
				data[coords_to_index(x,y,z)],
				data[coords_to_index(x+1,y,z)],
				data[coords_to_index(x+1,y,z+1)],
				data[coords_to_index(x,y,z+1)],
				data[coords_to_index(x,y+1,z)],
				data[coords_to_index(x+1,y+1,z)],
				data[coords_to_index(x+1,y+1,z+1)],
				data[coords_to_index(x,y+1,z+1)],
			]
			
			var corner_pos:Array[Vector3] = [
				Vector3(x,y,z),
				Vector3(x+1.0,y,z),
				Vector3(x+1.0,y,z+1.0),
				Vector3(x,y,z+1.0),
				Vector3(x,y+1.0,z),
				Vector3(x+1.0,y+1.0,z),
				Vector3(x+1.0,y+1.0,z+1.0),
				Vector3(x,y+1.0,z+1.0),
			]
			
			
			var cubeIndex = 0
			if VoxelInformation.info[cube_corners[0]][VoxelInformation.transparent]: cubeIndex += 1
			if VoxelInformation.info[cube_corners[1]][VoxelInformation.transparent]: cubeIndex += 2
			if VoxelInformation.info[cube_corners[2]][VoxelInformation.transparent]: cubeIndex += 4
			if VoxelInformation.info[cube_corners[3]][VoxelInformation.transparent]: cubeIndex += 8
			if VoxelInformation.info[cube_corners[4]][VoxelInformation.transparent]: cubeIndex += 16
			if VoxelInformation.info[cube_corners[5]][VoxelInformation.transparent]: cubeIndex += 32
			if VoxelInformation.info[cube_corners[6]][VoxelInformation.transparent]: cubeIndex += 64
			if VoxelInformation.info[cube_corners[7]][VoxelInformation.transparent]: cubeIndex += 128
			
			var tri = VoxelInformation.TRIANGLE_TABLE[cubeIndex]
			var pos = Vector3(x,y,z)
			for ix in range(0,int(tri.size()/3)):
				var i = ix*3
				if tri[i] != -1:
					var a = tri[i]
					var b = tri[i+1]
					var c = tri[i+2]
					
					
					#point 1
					var e1 = VoxelInformation.EdgeVertexIndices[a]
					var bl1 = 0.5 + VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e1.y]][VoxelInformation.scale]
					var p1 = lerp(corner_pos[e1.x],corner_pos[e1.y],bl1)
					colors.append(VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.color])
					vertices.append(p1)
					uvs.append(Vector2.ZERO)
					indices.append(vert_index)
					vert_index += 1
					
					#point 2
					var e2 = VoxelInformation.EdgeVertexIndices[b]
					var bl2 = 0.5 + VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e2.y]][VoxelInformation.scale]
					var p2 = lerp(corner_pos[e2.x],corner_pos[e2.y],bl2)
					colors.append(VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.color])
					vertices.append(p2)
					uvs.append(Vector2.ZERO)
					indices.append(vert_index)
					vert_index += 1
					
					#point 3
					var e3 = VoxelInformation.EdgeVertexIndices[c]
					var bl3 = 0.5 + VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e3.y]][VoxelInformation.scale]
					var p3 = lerp(corner_pos[e3.x],corner_pos[e3.y],bl3)
					colors.append(VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.color])
					vertices.append(p3)
					uvs.append(Vector2.ZERO)
					indices.append(vert_index)
					vert_index += 1
					
					#normals
					var n = (p3-p1).cross((p2-p1))
					normals.append(n)
					normals.append(n)
					normals.append(n)
		x += 1
		if x >= chunk_dimensions.x:
			x = 0
			y += 1
		if y >= chunk_dimensions.y:
			y = 0
			z += 1
		if z >= chunk_dimensions.x: #idek but just in case
			z = 0
	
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
	return m
	#var mesh_instance = MeshInstance3D.new()
	#mesh_instance.mesh = m
	#
	#chunk_handler.add_child(mesh_instance)
	pass


#
#func create_chunk_old(coords : Vector2i, lod : int) -> void:
	#
	#var data = get_chunk_data(coords)
	#
	##meshing
	#
	#var arr_mesh = ArrayMesh.new()
	#var vertices:PackedVector3Array = []
	#var indices = PackedInt32Array()
	#var uvs = PackedVector2Array()
	#var normals = PackedVector3Array()
	#
	#var vert_index = 0
	#for x in range(0,chunk_dimensions.x-1):
		#for y in range(0,chunk_dimensions.y-1):
			#for z in range(0,chunk_dimensions.x-1):
				#
				#var cube_corners:Array[int] = [
					#data[x][y][z],
					#data[x+1][y][z],
					#data[x+1][y][z+1],
					#data[x][y][z+1],
					#data[x][y+1][z],
					#data[x+1][y+1][z],
					#data[x+1][y+1][z+1],
					#data[x][y+1][z+1],
				#]
				#
				#var corner_pos:Array[Vector3] = [
					#Vector3(x,y,z),
					#Vector3(x+1.0,y,z),
					#Vector3(x+1.0,y,z+1.0),
					#Vector3(x,y,z+1.0),
					#Vector3(x,y+1.0,z),
					#Vector3(x+1.0,y+1.0,z),
					#Vector3(x+1.0,y+1.0,z+1.0),
					#Vector3(x,y+1.0,z+1.0),
				#]
				#
				#
				#var cubeIndex = 0
				#if VoxelInformation.info[cube_corners[0]][VoxelInformation.transparent]: cubeIndex += 1
				#if VoxelInformation.info[cube_corners[1]][VoxelInformation.transparent]: cubeIndex += 2
				#if VoxelInformation.info[cube_corners[2]][VoxelInformation.transparent]: cubeIndex += 4
				#if VoxelInformation.info[cube_corners[3]][VoxelInformation.transparent]: cubeIndex += 8
				#if VoxelInformation.info[cube_corners[4]][VoxelInformation.transparent]: cubeIndex += 16
				#if VoxelInformation.info[cube_corners[5]][VoxelInformation.transparent]: cubeIndex += 32
				#if VoxelInformation.info[cube_corners[6]][VoxelInformation.transparent]: cubeIndex += 64
				#if VoxelInformation.info[cube_corners[7]][VoxelInformation.transparent]: cubeIndex += 128
				#
				#var tri = VoxelInformation.TRIANGLE_TABLE[cubeIndex]
				#var pos = Vector3(x,y,z)
				##for i in tri:
					##if i != -1:
						##var e = VoxelInformation.EdgeVertexIndices[i]
						##var p = lerp(corner_pos[e.x],corner_pos[e.y],0.5)
						##vertices.append(p)
						##uvs.append(Vector2.ZERO)
						##indices.append(vert_index)
						##normals.append(Vector3.UP)
						##vert_index += 1
				#for ix in range(0,int(tri.size()/3)):
					#var i = ix*3
					#if tri[i] != -1:
						#var a = tri[i]
						#var b = tri[i+1]
						#var c = tri[i+2]
						#
						#
						##point 1
						#var e1 = VoxelInformation.EdgeVertexIndices[a]
						#
						#var bl1 = 0.5 + VoxelInformation.info[cube_corners[e1.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e1.y]][VoxelInformation.scale]
						#
						#var p1 = lerp(corner_pos[e1.x],corner_pos[e1.y],bl1)
						#vertices.append(p1)
						#uvs.append(Vector2.ZERO)
						#indices.append(vert_index)
						#vert_index += 1
						#
						##point 2
						#var e2 = VoxelInformation.EdgeVertexIndices[b]
						#var bl2 = 0.5 + VoxelInformation.info[cube_corners[e2.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e2.y]][VoxelInformation.scale]
						#var p2 = lerp(corner_pos[e2.x],corner_pos[e2.y],bl2)
						#vertices.append(p2)
						#uvs.append(Vector2.ZERO)
						#indices.append(vert_index)
						#vert_index += 1
						#
						##point 3
						#var e3 = VoxelInformation.EdgeVertexIndices[c]
						#var bl3 = 0.5 + VoxelInformation.info[cube_corners[e3.x]][VoxelInformation.scale]-VoxelInformation.info[cube_corners[e3.y]][VoxelInformation.scale]
						#var p3 = lerp(corner_pos[e3.x],corner_pos[e3.y],bl3)
						#vertices.append(p3)
						#uvs.append(Vector2.ZERO)
						#indices.append(vert_index)
						#vert_index += 1
						#
						##normals
						#var n = (p3-p1).cross((p2-p1))
						#normals.append(n)
						#normals.append(n)
						#normals.append(n)
						#
						##print("adding triangle")
						#
						#
	#
	#var surface_array = []
	#surface_array.resize(Mesh.ARRAY_MAX)
	#surface_array[Mesh.ARRAY_VERTEX] = vertices
	#surface_array[Mesh.ARRAY_INDEX] = indices
	#surface_array[Mesh.ARRAY_TEX_UV] = uvs
	#surface_array[Mesh.ARRAY_NORMAL] = normals
	#var m = ArrayMesh.new()
	#m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_array)
	#m.surface_set_material(0,ground_mat)
	#var mesh_instance = MeshInstance3D.new()
	#chunk_handler.add_child(mesh_instance)
	#mesh_instance.mesh = m
	#pass
#

var chunks = {} #coords : [n,lod,data,edited]

var edited_chunks ={} #coords : data

func instance_chunk(coords : Vector2i, lod : int, m : Mesh, data : Array[int], edited:bool) -> void:
	var n = Node3D.new()
	n.position = Vector3(coords.x*chunk_dimensions.x,0.0,coords.y*chunk_dimensions.x)*unit_size
	chunk_handler.add_child(n)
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
	VoxelInformation.loaded_chunks.append(coords)


##interaction

@onready var cursor = $cameraTrack/cursor
@onready var cursor2 = $cameraTrack/cursor2
func _input(event):
	if Input.is_action_just_pressed("inventory_slot_1"):
		var pos = cursor.position
		set_block(pos, 1)
	if Input.is_action_just_pressed("inventory_slot_2"):
		var pos = cursor.position
		set_block(pos, 2)
	if Input.is_action_just_pressed("inventory_slot_4"):
		var pos = cursor.position
		set_block(pos, 3)
	if Input.is_action_just_pressed("inventory_slot_3"):
		var pos = cursor2.position
		set_block(pos, 0)

func selection_stuff():
	var cam = get_viewport().get_camera_3d()
	if cam != null:
		$cameraTrack.transform = cam.global_transform
		$cameraTrack/RayCast3D.force_raycast_update()
		if $cameraTrack/RayCast3D.is_colliding():
			var poi = $cameraTrack/RayCast3D.get_collision_point()
			var norm = $cameraTrack/RayCast3D.get_collision_normal()
			cursor.position = poi + norm*0.5
			cursor.position = round(cursor.position/unit_size)*unit_size
			cursor2.position = poi - norm*0.25
			cursor2.position = round(cursor2.position/unit_size)*unit_size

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
			#add_chunk_to_queue(i,0)
		#add_chunk_to_queue(chunk,0)

func _exit_tree():
	if t.is_alive():
		t.wait_to_finish()

