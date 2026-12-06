extends Node3D

var x0: float
var y0: float
var dx: float
var dy: float
var nx: int
var ny: int
var heights:= PackedFloat32Array()
var route_patch: Dictionary
var route_heights:= PackedFloat32Array()
var bridge_axis: Array = []

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain_r4.json"))
	x0 = float(data.x0)
	y0 = float(data.y0)
	dx = float(data.dx)
	dy = float(data.dy)
	nx = int(data.nx)
	ny = int(data.ny)
	heights = PackedFloat32Array(data.heights)
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/route_r10013.json"))
	route_patch = route.patch
	route_heights = PackedFloat32Array(route_patch.heights)
	bridge_axis = route.deck
	_build_mesh()
	_build_route_patch()

func height_at(x: float, z: float) -> float:

	var north:= - z
	if not bridge_axis.is_empty() and north >= 340.0 and north <= 430.0:
		var i:= mini(floori((north - 340.0) / 2.0), bridge_axis.size() - 2)
		var axis:= lerpf(float(bridge_axis[i][0]), float(bridge_axis[i + 1][0]), (north - 340.0 - float(i) * 2.0) / 2.0)
		if absf(x - axis) <= 5.59:
			return 0.1 if absf(x - axis) > 4.0 else 0.045
	return riverbed_at(x, z)

func riverbed_at(x: float, z: float) -> float:
	if not route_patch.is_empty():
		var gx:= (x - float(route_patch.x0)) / float(route_patch.dx)
		var gy:= ( - z - float(route_patch.y0)) / float(route_patch.dy)
		var px:= int(route_patch.nx)
		var py:= int(route_patch.ny)
		if gx >= 0 and gy >= 0 and gx <= px - 1 and gy <= py - 1:
			var i:= mini(floori(gx), px - 2)
			var j:= mini(floori(gy), py - 2)
			var u:= gx - float(i)
			var v:= gy - float(j)
			var a:= route_heights[j * px + i]
			var b:= route_heights[j * px + i + 1]
			var c:= route_heights[(j + 1) * px + i]
			var d:= route_heights[(j + 1) * px + i + 1]
			if u + v <= 1.0: return a + (b - a) * u + (c - a) * v
			return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
	return _base_height_at(x, z)

func _base_height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return - 0.025
	var gx:= clampf((x - x0) / dx, 0.0, float(nx - 1))
	var gy:= clampf(( - z - y0) / dy, 0.0, float(ny - 1))
	var i:= mini(floori(gx), nx - 2)
	var j:= mini(floori(gy), ny - 2)
	var u:= gx - float(i)
	var v:= gy - float(j)
	var a:= heights[j * nx + i]
	var b:= heights[j * nx + i + 1]
	var c:= heights[(j + 1) * nx + i]
	var d:= heights[(j + 1) * nx + i + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

func _build_mesh() -> void :
	var vertices:= PackedVector3Array()
	var normals:= PackedVector3Array()
	var uvs:= PackedVector2Array()
	var indices:= PackedInt32Array()
	vertices.resize(nx * ny)
	normals.resize(nx * ny)
	uvs.resize(nx * ny)
	indices.resize((nx - 1) * (ny - 1) * 6)
	for j in range(ny):
		for i in range(nx):
			var k:= j * nx + i
			var x:= x0 + float(i) * dx
			var z:= - (y0 + float(j) * dy)
			vertices[k] = Vector3(x, heights[k], z)
			uvs[k] = Vector2(x, z) * 0.12
			var il:= maxi(i - 1, 0)
			var ir:= mini(i + 1, nx - 1)
			var jb:= maxi(j - 1, 0)
			var jt:= mini(j + 1, ny - 1)
			var sx:= (heights[j * nx + ir] - heights[j * nx + il]) / (float(ir - il) * dx)
			var sy:= (heights[jt * nx + i] - heights[jb * nx + i]) / (float(jt - jb) * dy)
			normals[k] = Vector3( - sx, 1.0, sy).normalized()
	var at:= 0
	for j in range(ny - 1):
		for i in range(nx - 1):
			if i >= int(route_patch.ix0) and i < int(route_patch.ix1) and j >= int(route_patch.jy0) and j < int(route_patch.jy1): continue
			var a:= j * nx + i
			var b:= a + 1
			var c:= a + nx
			var d:= c + 1
			for index in [a, c, b, b, c, d]:
				indices[at] = index
				at += 1
	indices.resize(at)
	var arrays:= []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh:= ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material:= ShaderMaterial.new()
	material.shader = preload("res://scripts/route_terrain_r10014.gdshader")
	material.set_shader_parameter("grass_tex", preload("res://assets/r10014/grass.png"))
	material.set_shader_parameter("dry_tex", preload("res://assets/r10014/dry_grass.png"))
	material.set_shader_parameter("soil_tex", preload("res://assets/r10014/soil.png"))
	material.set_shader_parameter("macro_tex", preload("res://assets/r10014/macro.png"))
	var visual:= MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	var body:= StaticBody3D.new()
	var collider:= CollisionShape3D.new()
	var shape:= mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func _build_route_patch() -> void :
	var px:= int(route_patch.nx)
	var py:= int(route_patch.ny)
	var vertices:= PackedVector3Array()
	var normals:= PackedVector3Array()
	var uvs:= PackedVector2Array()
	var indices:= PackedInt32Array()
	for j in range(py):
		for i in range(px):
			var x:= float(route_patch.x0) + float(i) * float(route_patch.dx)
			var z:= - (float(route_patch.y0) + float(j) * float(route_patch.dy))
			vertices.append(Vector3(x, route_heights[j * px + i], z))
			uvs.append(Vector2(x, z) * 0.12)
			var il:= maxi(0, i - 1)
			var ir:= mini(px - 1, i + 1)
			var jb:= maxi(0, j - 1)
			var jt:= mini(py - 1, j + 1)
			var sx:= (route_heights[j * px + ir] - route_heights[j * px + il]) / (float(ir - il) * float(route_patch.dx))
			var sy:= (route_heights[jt * px + i] - route_heights[jb * px + i]) / (float(jt - jb) * float(route_patch.dy))
			normals.append(Vector3( - sx, 1, sy).normalized())
	for j in range(py - 1):
		for i in range(px - 1):
			var a:= j * px + i
			var b:= a + 1
			var c:= a + px
			var d:= c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays:= []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh:= ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var visual:= MeshInstance3D.new()
	visual.name = "Pociejewo i Warta - siatka lokalna"
	visual.mesh = mesh
	visual.material_override = get_child(0).material_override
	add_child(visual)
	visual.create_trimesh_collision()
