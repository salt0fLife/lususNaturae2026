extends Node3D

@onready var chunk_handler = $chunkHandler
@export var ground_mat : Material
var unit_size = 0.5
var chunk_dimensions:Vector2i=Vector2i(16,128)#Vector2i(64,256)
var render_distance : int = 6
var current_chunk = Vector2i.ZERO
var t = WorkerThreadPool
func _ready():
	current_chunk = get_chunk_coords(PlayerInformation.position)
	var d = get_chunk_mesh(get_chunk_data(current_chunk),0)
	#var m = d[0]
	#var data = d[1]
	#instance_chunk(Vector2i.ZERO,0,m,data)
	#queue_chunk_changes()
	t.add_task(queue_chunk_changes)

func _physics_process(delta):
	var c = get_chunk_coords(PlayerInformation.position)
	if c != current_chunk and !threads_working:
		current_chunk = c
		t.add_task(queue_chunk_changes)
		print("changed chunk")

var threads_working = false

func queue_chunk_changes() -> void:
	threads_working = true
	for x in range(-render_distance,render_distance):
		for y in range(-render_distance,render_distance):
			var pos = Vector2i(x,y) + current_chunk
			add_chunk_to_queue(pos,0)
	threads_working = false

func add_chunk_to_queue(coords:Vector2i,lod:int) -> void:
	if chunks.has(coords):
		if chunks[coords][1] == lod:
			return #chunk already exists
	var data:Array[int] = get_chunk_data(coords)
	var m:Mesh = get_chunk_mesh(data,lod)
	chunk_changes_queue.append([coords,lod,m,data])

var chunk_changes_queue = [
	#[coords, lod, mesh, data
]

func _process(delta):
	for c in chunk_changes_queue:
		instance_chunk(c[0],c[1],c[2],c[3])
	chunk_changes_queue = []

func get_chunk_coords(pos : Vector3) -> Vector2i:
	return Vector2i(int(pos.x / chunk_dimensions.x),int(pos.z / chunk_dimensions.x))

func coords_to_index(x:int,y:int,z:int) -> int:
	var i = x + chunk_dimensions.x * (y + (chunk_dimensions.y * z ))
	return i



##start generation
@export var height_noise:FastNoiseLite
@export var height_scale = 32
func get_chunk_data(coords : Vector2i) -> Array[int]:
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


##end generation

func get_chunk_mesh( data : Array[int], lod : int) -> Mesh:
	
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

var chunks = {}

func instance_chunk(coords : Vector2i, lod : int, m : Mesh, data : Array[int]) -> void:
	var n = Node3D.new()
	n.position = Vector3(coords.x*chunk_dimensions.x,0.0,coords.y*chunk_dimensions.x)
	chunk_handler.add_child(n)
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = m
	n.add_child(mesh_instance)
	
	
	
	if chunks.has(coords):
		chunks[coords][0].call_deferred("queue_free")
	chunks[coords] = [n,lod,data] #finalize
