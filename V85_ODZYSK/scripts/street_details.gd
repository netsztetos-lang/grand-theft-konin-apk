extends Node3D


const SHOP_TEXTURE = preload("res://assets/shop_signs_atlas.png")
const SHOPS = [
	[-27.51, 4.674, 0.1013, - 0.9949, 0, 3.4, 15.6], 
	[-157.275, -14.271, 0.1673, - 0.9859, 1, 3.4, 12.973], 
	[-194.17, -31.321, - 0.1504, 0.9886, 2, 3.4, 8.578], 
	[-165.2, -27.276, - 0.1582, 0.9874, 3, 3.4, 10.999], 
	[-178.865, -29.511, - 0.1635, 0.9865, 4, 3.4, 16.695], 
	[-62.415, 107.039, - 0.9999, - 0.0128, 5, 3.4, 8.591], 
	[-62.175, 129.484, -1.0, 0.0086, 6, 3.4, 17.521], 
	[0.075, 52.729, - 0.9863, - 0.1648, 7, 3.4, 12.927], 
	[-17.42, -94.406, 1.0, 0.004, 0, 3.4, 14.96], 
	[-113.965, 33.754, 0.9727, 0.2322, 1, 3.4, 26.402], 
	[-124.63, 46.504, - 0.2485, 0.9686, 2, 3.4, 11.108], 
	[-79.505, 164.529, 0.236, - 0.9718, 3, 3.4, 10.466], 
]
const GARDENS = [Vector2(13, -24), Vector2(16, -32), Vector2(18, -40), Vector2(8, -21), Vector2(10, -28), Vector2(13, -38), Vector2(15, -45), Vector2(25, -70)]
var flower_instances:= 0
var shop_count:= 0

func _ready() -> void :
	_create_shop_signs()
	_create_flowers()
	_create_town_hall_details()

func _color_material(roughness: float = 0.84) -> StandardMaterial3D:
	var mat:= StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	return mat

func _batch(name: String, mesh: Mesh, transforms: Array, colors: Array) -> void :
	var data:= MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = transforms.size()
	for i in range(transforms.size()):
		data.set_instance_transform(i, transforms[i])
		data.set_instance_color(i, colors[i])
	var node:= MultiMeshInstance3D.new()
	node.name = name
	node.multimesh = data
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _scaled_at(position: Vector3, scale: Vector3 = Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_scale(scale), position)

func _vertex(st: SurfaceTool, p: Vector3, uv: Vector2, normal: Vector3) -> void :
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(p)

func _create_shop_signs() -> void :
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frames: Array = []
	var frame_colors: Array = []
	var mullions: Array = []
	var mullion_colors: Array = []
	for spec in SHOPS:
		var normal:= Vector3(spec[2], 0, - spec[3]).normalized()
		var tangent:= Vector3(normal.z, 0, - normal.x)
		var width: float = spec[5]
		var height:= 0.55
		var center:= Vector3(spec[0], 3.63, - spec[1]) + normal * 0.16
		var left: Vector3 = center - tangent * width * 0.5
		var right: Vector3 = center + tangent * width * 0.5
		var up:= Vector3(0, height * 0.5, 0)
		var index: int = spec[4]
		var u0:= float(index % 2) * 0.5 + 0.002
		var u1:= float(index % 2 + 1) * 0.5 - 0.002
		var v0:= float(floori(float(index) / 2.0)) * 0.25 + 0.004
		var v1:= float(floori(float(index) / 2.0) + 1) * 0.25 - 0.004
		_vertex(st, left + up, Vector2(u0, v0), normal)
		_vertex(st, left - up, Vector2(u0, v1), normal)
		_vertex(st, right - up, Vector2(u1, v1), normal)
		_vertex(st, left + up, Vector2(u0, v0), normal)
		_vertex(st, right - up, Vector2(u1, v1), normal)
		_vertex(st, right + up, Vector2(u1, v0), normal)
		frames.append(Transform3D(Basis(tangent * (width + 0.12), Vector3.UP * (height + 0.11), normal * 0.1), center - normal * 0.09))
		frame_colors.append(Color("ddd0b1"))


		var window_width: float = float(spec[6]) - 2.4
		var window_center:= Vector3(spec[0], 1.48, - spec[1]) + normal * 0.11 + tangent * 0.65
		var panes: int = maxi(2, ceili(window_width / 1.7))
		for i in range(panes + 1):
			var x: float = - window_width * 0.5 + window_width * float(i) / float(panes)
			mullions.append(Transform3D(Basis(tangent * 0.065, Vector3.UP * 2.03, normal * 0.09), window_center + tangent * x))
			mullion_colors.append(Color("54483c"))
		for y in [0.48, 2.48]:
			var rail_pos:= Vector3(window_center.x, y, window_center.z)
			mullions.append(Transform3D(Basis(tangent * window_width, Vector3.UP * 0.065, normal * 0.09), rail_pos))
			mullion_colors.append(Color("54483c"))
		shop_count += 1
	var mesh: ArrayMesh = st.commit()
	var sign_mat:= StandardMaterial3D.new()
	sign_mat.albedo_texture = SHOP_TEXTURE
	sign_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sign_mat.roughness = 0.8
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(1.0, 0.86, 0.68)
	sign_mat.emission_energy_multiplier = 0.12
	sign_mat.emission_texture = SHOP_TEXTURE
	var signs:= MeshInstance3D.new()
	signs.name = "Kolorowe szyldy sklepów 3D"
	signs.mesh = mesh
	signs.material_override = sign_mat
	signs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(signs)
	var box:= BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _color_material()
	_batch("Ramy szyldów 3D", box, frames, frame_colors)
	_batch("Ramy witryn 3D", box, mullions, mullion_colors)

func _create_flowers() -> void :
	var plant_transforms: Array = []
	var plant_colors: Array = []
	var blossom_transforms: Array = []
	var blossom_colors: Array = []
	var pot_transforms: Array = []
	var pot_colors: Array = []
	var rng:= RandomNumberGenerator.new()
	rng.seed = 20261123
	var greens:= [Color(0.8, 0.96, 0.78), Color(0.91, 0.98, 0.82), Color(0.72, 0.9, 0.76), Color(0.95, 0.94, 0.73)]
	var flowers:= [Color("f4c843"), Color("e84d50"), Color("ef8ea4"), Color("fcf2da"), Color("a77fca")]

	for site in GARDENS:
		for k in range(5):
			var x: float = site.x + rng.randf_range( - 0.65, 0.65)
			var z: float = - site.y + rng.randf_range( - 0.65, 0.65)
			plant_transforms.append(_scaled_at(Vector3(x, 0.18, z), Vector3(0.9, 0.75, 0.9)))
			plant_colors.append(greens[(k + int(site.x)) % greens.size()])
		for k in range(14):
			var x: float = site.x + rng.randf_range( - 0.7, 0.7)
			var z: float = - site.y + rng.randf_range( - 0.7, 0.7)
			blossom_transforms.append(_scaled_at(Vector3(x, rng.randf_range(0.29, 0.37), z)))
			blossom_colors.append(flowers[(k + int(site.x)) % flowers.size()])

	for y in [14.0, 31.0, 49.0, 67.0, 84.0]:
		for side in [-1.0, 1.0]:
			var x: float = - 0.185 * y + side * 6.1 + side * 0.34
			var z: float = - y
			pot_transforms.append(_scaled_at(Vector3(x, 2.78, z)))
			pot_colors.append(Color("a9593c"))
			plant_transforms.append(_scaled_at(Vector3(x, 3.04, z), Vector3(0.75, 0.52, 0.75)))
			plant_colors.append(greens[int(y + side + 100) % greens.size()])
			for k in range(5):
				var angle: float = float(k) * TAU / 5.0
				blossom_transforms.append(_scaled_at(Vector3(x + cos(angle) * 0.14, 3.14, z + sin(angle) * 0.14), Vector3(0.85, 0.85, 0.85)))
				blossom_colors.append(flowers[(k + int(y)) % flowers.size()])
	var pot:= CylinderMesh.new()
	pot.top_radius = 0.25
	pot.bottom_radius = 0.16
	pot.height = 0.32
	pot.radial_segments = 10
	pot.material = _color_material()
	_batch("Wiszące donice 3D", pot, pot_transforms, pot_colors)
	var leaves:= SphereMesh.new()
	leaves.radius = 0.24
	leaves.height = 0.38
	leaves.radial_segments = 8
	leaves.rings = 4
	var leaf_mat:= _color_material()
	leaf_mat.albedo_texture = preload("res://assets/tree_canopy.jpg")
	leaves.material = leaf_mat
	_batch("Rośliny i zieleń 3D", leaves, plant_transforms, plant_colors)
	var blossom:= SphereMesh.new()
	blossom.radius = 0.05
	blossom.height = 0.1
	blossom.radial_segments = 6
	blossom.rings = 3
	blossom.material = _color_material()
	_batch("Kolorowe kwiaty 3D", blossom, blossom_transforms, blossom_colors)
	flower_instances = blossom_transforms.size()

func _create_town_hall_details() -> void :

	var a:= Vector3(-11.6, 0, -91.6)
	var b:= Vector3( - 0.8, 0, -89.9)
	var outward:= Vector3( - 0.155, 0, 0.988).normalized()
	var column_transforms: Array = []
	var cap_transforms: Array = []
	var colors: Array = []
	var cap_colors: Array = []
	for f in [0.03, 0.34, 0.66, 0.97]:
		var p: Vector3 = a.lerp(b, f) + outward * 0.2
		column_transforms.append(_scaled_at(p + Vector3(0, 3.85, 0)))
		colors.append(Color("c6bca8"))
		cap_transforms.append(_scaled_at(p + Vector3(0, 0.42, 0)))
		cap_transforms.append(_scaled_at(p + Vector3(0, 7.26, 0)))
		cap_colors.append(Color("d7cdb9"))
		cap_colors.append(Color("d7cdb9"))
	var column:= CylinderMesh.new()
	column.top_radius = 0.17
	column.bottom_radius = 0.21
	column.height = 6.75
	column.radial_segments = 12
	column.material = _color_material()
	_batch("Kolumny ratusza 3D", column, column_transforms, colors)
	var cap:= BoxMesh.new()
	cap.size = Vector3(0.48, 0.18, 0.48)
	cap.material = _color_material()
	_batch("Detale kolumn ratusza", cap, cap_transforms, cap_colors)
	var lower_left:= Vector3(-11.6, 8.25, -91.4) + outward * 0.2
	var lower_right:= Vector3( - 0.8, 8.25, -89.7) + outward * 0.2
	var peak:= Vector3(-6.2, 10.5, -90.55) + outward * 0.2
	var pediment_transforms: Array = []
	var pediment_colors: Array = []
	for segment in [[lower_left, peak], [peak, lower_right], [lower_right, lower_left]]:
		var from: Vector3 = segment[0]
		var to: Vector3 = segment[1]
		var axis:= (to - from).normalized()
		var in_plane:= outward.cross(axis).normalized()
		pediment_transforms.append(Transform3D(Basis(axis * from.distance_to(to), in_plane * 0.12, outward * 0.14), (from + to) * 0.5))
		pediment_colors.append(Color("a99a80"))
	var trim:= BoxMesh.new()
	trim.size = Vector3.ONE
	trim.material = _color_material()
	_batch("Obramowanie frontonu ratusza", trim, pediment_transforms, pediment_colors)
	var flag_mesh:= BoxMesh.new()
	flag_mesh.size = Vector3.ONE
	flag_mesh.material = _color_material()
	var tangent:= Vector3(outward.z, 0, - outward.x)
	var center:= a.lerp(b, 0.5) + outward * 0.32
	var flag_basis:= Basis(tangent * 0.95, Vector3.UP * 0.3, outward * 0.055)
	_batch("Flaga na ratuszu 3D", flag_mesh, [Transform3D(flag_basis, center + Vector3(0, 4.05, 0)), Transform3D(flag_basis, center + Vector3(0, 3.75, 0))], [Color("f6f3ec"), Color("cb233a")])
