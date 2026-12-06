extends Node3D



const NORTHERN_CITY:= preload("res://assets/north_city.glb")
const ROADS_FILE:= "res://assets/north_roads_osm.json"
const TownOffice:= preload("res://scripts/town_office.gd")
var building_collision:= false
var street_segment_count:= 0
var trees_count:= 0
var municipal_office: Node3D

func _ready() -> void :
	var city: Node = NORTHERN_CITY.instantiate()
	city.name = "Zabudowa placu Wolności"
	add_child(city)
	var zemelka: Node3D = preload("res://assets/zemelka_detail_v3.glb").instantiate()
	zemelka.name = "Dom Zemelki - elewacja V3"
	add_child(zemelka)
	var walls: MeshInstance3D = city.find_child("NorthBuildings", true, false) as MeshInstance3D
	if walls != null and walls.mesh != null:
		for surface in range(walls.mesh.get_surface_count()):
			var original: Material = walls.mesh.surface_get_material(surface)
			if original is BaseMaterial3D:
				var detail: BaseMaterial3D = original.duplicate()
				if original.resource_name.begins_with("North plaster"):
					detail.albedo_texture = preload("res://assets/r10014/plaster.png")
					detail.normal_enabled = true
					detail.normal_texture = preload("res://assets/r10014/plaster_normal.png")
					detail.normal_scale = 0.32
					detail.roughness = 0.92
				elif original.resource_name.begins_with("North roof"):
					detail.albedo_texture = preload("res://assets/roof_tile_handmade.jpg")
					detail.normal_enabled = true
					detail.normal_texture = preload("res://assets/r10016/roof_normal.png")
					detail.normal_scale = 0.42
					detail.roughness = 0.94
				walls.set_surface_override_material(surface, detail)
		walls.create_trimesh_collision()
	var glazing:= city.find_child("NorthWindowDetails", true, false) as MeshInstance3D
	if glazing != null and glazing.mesh != null:
		for surface in range(glazing.mesh.get_surface_count()):
			var original: Material = glazing.mesh.surface_get_material(surface)
			if original is BaseMaterial3D and original.resource_name == "North glass":
				var detail:= original.duplicate() as BaseMaterial3D
				detail.albedo_color = Color(0.38, 0.47, 0.51)
				detail.albedo_texture = preload("res://assets/r10003_glass_0.png")
				detail.roughness = 0.28
				detail.metallic = 0.04
				glazing.set_surface_override_material(surface, detail)
	building_collision = walls != null and walls.mesh != null
	_build_surfaces()
	_build_square_furniture()
	_build_apteka_architecture()
	_build_apteka()
	_build_notary_front()
	municipal_office = TownOffice.new()
	municipal_office.name = "Urząd Miejski – Plac Wolności 1"
	add_child(municipal_office)

func _surface_material(texture: Texture2D, color: Color, normal: bool = false) -> StandardMaterial3D:
	var material:= StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = color
	material.roughness = 0.95
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if normal:
		material.normal_enabled = true
		material.normal_texture = preload("res://assets/r10014/red_pavers_normal.png") if texture == preload("res://assets/r10014/red_pavers.png") else preload("res://assets/r10014/granite_normal.png")
		material.normal_scale = 0.5
	return material

func _vertex(st: SurfaceTool, p: Vector2, level: float, factor: float) -> void :
	st.set_normal(Vector3.UP)
	st.set_uv(p * factor)
	st.add_vertex(Vector3(p.x, level, - p.y))

func _quad(st: SurfaceTool, points: Array, level: float, factor: float) -> void :


	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	var c: Vector2 = points[2]
	var order: Array = [0, 2, 1, 0, 3, 2] if (b - a).cross(c - a) > 0.0 else [0, 1, 2, 0, 2, 3]
	for index in order:
		_vertex(st, points[index], level, factor)

func _strip(st: SurfaceTool, a: Vector2, b: Vector2, width_a: float, width_b: float, level: float) -> void :
	var d:= (b - a).normalized()
	var n:= Vector2( - d.y, d.x)
	_quad(st, [a + n * width_a * 0.5, a - n * width_a * 0.5, b - n * width_b * 0.5, b + n * width_b * 0.5], level, 0.4)

func _build_surfaces() -> void :
	var ground:= SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(ground, [Vector2(-78, 188), Vector2(78, 188), Vector2(78, 320), Vector2(-78, 320)], 0.01, 0.24)
	var ground_node:= MeshInstance3D.new()
	ground_node.name = "Podłoże rozszerzenia rynku"
	ground_node.mesh = ground.commit()
	ground_node.material_override = _surface_material(preload("res://assets/r10014/asphalt.png"), Color(0.76, 0.77, 0.74))
	ground_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_node)

	var plaza:= SurfaceTool.new()
	plaza.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(plaza, [Vector2(-7.6, 212.7), Vector2(30.3, 208.4), Vector2(38, 288.5), Vector2(1.7, 294.2)], 0.045, 0.31)
	plaza.generate_tangents()
	var plaza_node:= MeshInstance3D.new()
	plaza_node.name = "Bruk placu Wolności"
	plaza_node.mesh = plaza.commit()
	plaza_node.material_override = _surface_material(preload("res://assets/r10014/granite.png"), Color(1.0, 0.99, 0.96), true)
	plaza_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza_node)
	var roads:= SurfaceTool.new()
	roads.begin(Mesh.PRIMITIVE_TRIANGLES)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROADS_FILE))
	for item in data.get("roads", []):
		var pair: Array = item.coordinates_m
		if pair.size() != 2: continue
		var a:= Vector2(pair[0][0], pair[0][1])
		var b:= Vector2(pair[1][0], pair[1][1])
		var width:= 6.1
		if item.name == "3 Maja":

			var width_a:= 10.2 if abs(a.y - 188.0) < 0.2 else 7.0
			var width_b:= 10.2 if abs(b.y - 188.0) < 0.2 else 7.0
			_strip(roads, a, b, width_a, width_b, 0.08)
		else:
			if item.name == "Przechodnia": width = 4.0
			_strip(roads, a, b, width, width, 0.08)
		street_segment_count += 1
	roads.generate_tangents()
	var roads_node:= MeshInstance3D.new()
	roads_node.name = "Przedłużenie 3 Maja i drogi wokół rynku"
	roads_node.mesh = roads.commit()
	roads_node.material_override = _surface_material(preload("res://assets/r10014/granite.png"), Color(0.91, 0.92, 0.9), true)
	roads_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roads_node)
	var walks:= SurfaceTool.new()
	walks.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sidewalk(walks, Vector2(-11.074, 188), Vector2(-7.582, 212.72), 5.0, 3.5, 1.2)
	_sidewalk(walks, Vector2(-7.582, 212.72), Vector2(-11.074, 188), 3.5, 5.0, 1.2)
	_sidewalk(walks, Vector2(-7.582, 212.72), Vector2(1.658, 294.204), 3.1, 3.1, 1.0)
	walks.generate_tangents()
	var walks_node:= MeshInstance3D.new()
	walks_node.name = "Chodniki północnego odcinka"
	walks_node.mesh = walks.commit()
	walks_node.material_override = _surface_material(preload("res://assets/r10014/red_pavers.png"), Color(1.0, 0.98, 0.93), true)
	walks_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walks_node)

func _sidewalk(st: SurfaceTool, a: Vector2, b: Vector2, inner_a: float, inner_b: float, width: float) -> void :
	var d:= (b - a).normalized()
	var n:= Vector2( - d.y, d.x)
	_quad(st, [a + n * inner_a, a + n * (inner_a + width), b + n * (inner_b + width), b + n * inner_b], 0.125, 0.4)

func _solid(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _part(parent: Node3D, name: String, mesh: Mesh, where: Vector3, material: Material) -> MeshInstance3D:
	var node:= MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.position = where
	node.material_override = material
	parent.add_child(node)
	if name in ["Słupek znaku", "Słup ogłoszeniowy"]:
		preload("res://scripts/infrastructure_collision_r10021.gd").primitive_batch(parent, mesh, [Transform3D(Basis.IDENTITY, where)], "R10021 " + name)
	return node

func _batch(mesh: Mesh, transforms: Array, name: String) -> void :
	var instances:= MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i, transforms[i])
	var node:= MultiMeshInstance3D.new()
	node.name = name
	node.multimesh = instances
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") or name == "Liście drzew placu" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	if name == "Latarnie placu Wolności":
		preload("res://scripts/infrastructure_collision_r10021.gd").primitive_batch(self, mesh, transforms, "R10021 latarnie placu")

func _build_square_furniture() -> void :
	var tree_points:= [Vector2(12, 224), Vector2(22, 224), Vector2(13.5, 240), Vector2(24, 240), Vector2(15, 256), Vector2(25.5, 256), Vector2(16.5, 273), Vector2(27, 273)]
	var bark:= _solid(Color("6b5142"))
	var wood:= _solid(Color("a57d55"))
	var dark:= _solid(Color("303638"))
	var trunks: Array = []
	var leaves: Array = []
	var supports: Array = []
	var rng:= RandomNumberGenerator.new()
	rng.seed = 20261124
	for p in tree_points:
		trunks.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 1.15, - p.y)))
		for i in range(36):
			var angle:= rng.randf_range(0.0, TAU)
			var radius:= rng.randf_range(0.05, 0.85)
			var center:= Vector3(p.x + cos(angle) * radius, rng.randf_range(2.25, 3.6), - p.y + sin(angle) * radius)
			var basis:= Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range( - 0.45, 0.45))
			leaves.append(Transform3D(basis, center))
		for side in [-1.0, 1.0]:
			supports.append(Transform3D(Basis.IDENTITY, Vector3(p.x + side * 0.38, 0.65, - p.y)))
		trees_count += 1
	var trunk:= CylinderMesh.new()
	trunk.top_radius = 0.07
	trunk.bottom_radius = 0.12
	trunk.height = 2.3
	trunk.radial_segments = 9
	trunk.material = bark
	_batch(trunk, trunks, "Młode drzewa na placu")
	var leaf_material:= StandardMaterial3D.new()
	leaf_material.albedo_texture = preload("res://assets/tree_leaf_card.png")
	leaf_material.albedo_color = Color(0.78, 0.88, 0.67)
	leaf_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_material.alpha_scissor_threshold = 0.35
	leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_material.roughness = 0.98
	var leaf:= QuadMesh.new()
	leaf.size = Vector2(0.75, 1.25)
	leaf.material = leaf_material
	_batch(leaf, leaves, "Liście drzew placu")
	var support:= CylinderMesh.new()
	support.top_radius = 0.045
	support.bottom_radius = 0.045
	support.height = 1.3
	support.radial_segments = 7
	support.material = wood
	_batch(support, supports, "Paliki przy drzewach")

	var benches: Array = []
	for p in [Vector2(16, 229), Vector2(20, 245), Vector2(21, 262), Vector2(24, 278)]:
		benches.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.42, - p.y)))
	var seat:= BoxMesh.new()
	seat.size = Vector3(2.2, 0.15, 0.52)
	seat.material = wood
	_batch(seat, benches, "Ławki na placu")
	var legs: Array = []
	var backs: Array = []
	var posts: Array = []
	for b in benches:
		for x in [ - 0.82, 0.82]:
			legs.append(Transform3D(Basis.IDENTITY, b.origin + Vector3(x, - 0.22, 0)))
			posts.append(Transform3D(Basis.IDENTITY, b.origin + Vector3(x, 0.23, 0.22)))
		for y in [0.21, 0.34, 0.47]:
			backs.append(Transform3D(Basis.IDENTITY, b.origin + Vector3(0, y, 0.24)))
	var leg:= BoxMesh.new()
	leg.size = Vector3(0.1, 0.43, 0.42)
	leg.material = _solid(Color("41474a"))
	_batch(leg, legs, "Metalowe nogi ławek")
	var post:= BoxMesh.new()
	post.size = Vector3(0.075, 0.52, 0.075)
	post.material = leg.material
	_batch(post, posts, "Wsporniki oparć")
	var back:= BoxMesh.new()
	back.size = Vector3(2.12, 0.1, 0.045)
	back.material = wood
	_batch(back, backs, "Listwy oparcia ławek")


	var long_planks: Array = []
	var short_planks: Array = []
	var soils: Array = []
	var bench_slats: Array = []
	for p in tree_points:
		for level in [0.1, 0.23, 0.36]:
			for side in [-1.0, 1.0]:
				long_planks.append(Transform3D(Basis.IDENTITY, Vector3(p.x, level, - p.y + side * 0.84)))
				short_planks.append(Transform3D(Basis.IDENTITY, Vector3(p.x + side * 1.15, level, - p.y)))
		soils.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.38, - p.y)))
		for j in range(5):
			bench_slats.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.46, - p.y + 1.01 + j * 0.11)))
	var plank:= BoxMesh.new()
	plank.size = Vector3(2.4, 0.1, 0.08)
	plank.material = wood
	_batch(plank, long_planks, "Drewniane donice – długie boki")
	var side_plank:= BoxMesh.new()
	side_plank.size = Vector3(0.08, 0.1, 1.76)
	side_plank.material = wood
	_batch(side_plank, short_planks, "Drewniane donice – krótkie boki")
	var soil:= BoxMesh.new()
	soil.size = Vector3(2.2, 0.06, 1.55)
	soil.material = _solid(Color("494439"))
	_batch(soil, soils, "Ziemia w donicach")
	var slat:= BoxMesh.new()
	slat.size = Vector3(2.4, 0.06, 0.08)
	slat.material = wood
	_batch(slat, bench_slats, "Drewniane siedziska")

	var poles: Array = []
	var lanterns: Array = []
	var lantern_tops: Array = []
	var source = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map_source_points_r5.json"))
	var positions: Array = source.get("street_lamp", []) if source is Dictionary else []
	for item in positions:
		var x:= float(item["position_m"][0])
		var yy:= float(item["position_m"][1])
		poles.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.72, - yy)))
		lanterns.append(Transform3D(Basis.IDENTITY, Vector3(x, 3.57, - yy)))
		lantern_tops.append(Transform3D(Basis.IDENTITY, Vector3(x, 3.86, - yy)))
	var pole:= CylinderMesh.new()
	pole.top_radius = 0.055
	pole.bottom_radius = 0.095
	pole.height = 3.45
	pole.radial_segments = 8
	pole.material = dark
	_batch(pole, poles, "Latarnie placu Wolności")
	var lantern:= BoxMesh.new()
	lantern.size = Vector3(0.33, 0.48, 0.33)
	lantern.material = _solid(Color("d9d8c9"))
	_batch(lantern, lanterns, "Lampiony latarni")
	var hood:= BoxMesh.new()
	hood.size = Vector3(0.46, 0.11, 0.46)
	hood.material = dark
	_batch(hood, lantern_tops, "Daszki latarni")
	var notice_post:= CylinderMesh.new()
	notice_post.top_radius = 0.48
	notice_post.bottom_radius = 0.48
	notice_post.height = 2.3
	notice_post.radial_segments = 16
	_part(self, "Słup ogłoszeniowy", notice_post, Vector3(3.0, 1.15, -216.7), _solid(Color("c4bdb0")))
	var cap:= CylinderMesh.new()
	cap.top_radius = 0.25
	cap.bottom_radius = 0.62
	cap.height = 0.35
	cap.radial_segments = 16
	_part(self, "Daszek słupa", cap, Vector3(3.0, 2.47, -216.7), dark)

	var sign_pole:= CylinderMesh.new()
	sign_pole.top_radius = 0.04
	sign_pole.bottom_radius = 0.055
	sign_pole.height = 2.6
	sign_pole.radial_segments = 8
	_part(self, "Słupek znaku", sign_pole, Vector3(5.5, 1.3, -220), _solid(Color("62696b")))
	var disk:= CylinderMesh.new()
	disk.top_radius = 0.42
	disk.bottom_radius = 0.42
	disk.height = 0.055
	disk.radial_segments = 24
	var face:= _part(self, "Znak zakazu wjazdu", disk, Vector3(5.5, 2.55, -220), _solid(Color("bd3032")))
	face.rotation.x = PI * 0.5
	var bar:= BoxMesh.new()
	bar.size = Vector3(0.54, 0.13, 0.08)
	_part(self, "Biały pas znaku", bar, Vector3(5.5, 2.55, -219.95), _solid(Color("f1eee8")))




func _box_transform(out: Array, center: Vector3, axis: Vector3, normal: Vector3, size: Vector3) -> void :
	out.append(Transform3D(Basis(axis * size.x, Vector3.UP * size.y, normal * size.z), center))

func _architecture_batch(items: Array, name: String, color: Color, roughness: float = 0.85) -> void :
	var box:= BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _solid(color, roughness)
	_batch(box, items, name)

func _build_apteka_architecture() -> void :
	var cream: Array = []
	var glass: Array = []
	var frames: Array = []
	var plinths: Array = []
	var walls:= [
		[Vector3(-38.8, 0, -218.2), Vector3(-11.5, 0, -215.3), 7], 
		[Vector3(-11.5, 0, -215.3), Vector3(-10.8, 0, -221.8), 2]
	]
	for wall_index in range(walls.size()):
		var start: Vector3 = walls[wall_index][0]
		var end: Vector3 = walls[wall_index][1]
		var count: int = walls[wall_index][2]
		var axis:= (end - start).normalized()
		var normal:= axis.cross(Vector3.UP).normalized()
		var length:= start.distance_to(end)
		var center:= start.lerp(end, 0.5)
		_box_transform(plinths, center + normal * 0.05 + Vector3.UP * 0.23, axis, normal, Vector3(length, 0.46, 0.1))
		for h in [3.24, 3.48, 7.85, 8.08]:
			_box_transform(cream, center + normal * 0.07 + Vector3.UP * h, axis, normal, Vector3(length, 0.12, 0.14))
		for i in range(count):
			var along: float = (float(i) + 0.5) * length / float(count)
			var point:= start + axis * along

			var floors:= [5.55] if wall_index == 1 else [1.65, 5.55]
			for h in floors:


				if wall_index == 0 and i == 3 and h < 3.0:
					var entry_center:= point + normal * 0.14 + Vector3.UP * 1.25
					_box_transform(cream, entry_center, axis, normal, Vector3(1.5, 2.5, 0.1))
					_box_transform(frames, entry_center + normal * 0.07, axis, normal, Vector3(1.25, 2.42, 0.07))
					_box_transform(glass, entry_center + normal * 0.12 + Vector3.UP * 0.43, axis, normal, Vector3(0.91, 0.92, 0.035))
					_box_transform(cream, entry_center + axis * 0.46 + normal * 0.15 - Vector3.UP * 0.22, axis, normal, Vector3(0.06, 0.12, 0.04))
					continue
				var frame_center: Vector3 = point + normal * 0.1 + Vector3.UP * float(h)
				var height: float = 2.05 if h > 3.0 else 1.85
				var width:= 1.28
				_box_transform(cream, frame_center, axis, normal, Vector3(width + 0.25, height + 0.25, 0.09))
				_box_transform(glass, frame_center + normal * 0.065, axis, normal, Vector3(width, height, 0.07))
				for side in [-1.0, 1.0]:
					_box_transform(frames, frame_center + normal * 0.11 + axis * (side * width * 0.5), axis, normal, Vector3(0.07, height, 0.07))
					_box_transform(frames, frame_center + normal * 0.11 + Vector3.UP * (side * height * 0.5), axis, normal, Vector3(width, 0.07, 0.07))
				_box_transform(frames, frame_center + normal * 0.115, axis, normal, Vector3(0.045, height, 0.075))
				_box_transform(cream, frame_center + normal * 0.12 - Vector3.UP * (height * 0.5 + 0.1), axis, normal, Vector3(width + 0.36, 0.1, 0.27))
				if h > 3.0:
					_box_transform(cream, frame_center + normal * 0.1 + Vector3.UP * (height * 0.5 + 0.2), axis, normal, Vector3(width + 0.48, 0.1, 0.15))
	_architecture_batch(plinths, "Cokół narożnej apteki", Color("824f43"))
	_architecture_batch(cream, "Gzymsy i obramowania apteki", Color("eee9db"))
	_architecture_batch(glass, "Szyby narożnej apteki", Color("536c70"), 0.28)
	_architecture_batch(frames, "Drewniane ramy apteki", Color("60423a"))

func _build_apteka() -> void :

	var a:= Vector3(-11.5, 0, -215.3)
	var b:= Vector3(-10.8, 0, -221.8)
	var axis:= (b - a).normalized()
	var normal:= axis.cross(Vector3.UP).normalized()
	var center:= a.lerp(b, 0.5)
	_facade_box(center + normal * 0.15 + Vector3(0, 1.55, 0), axis, normal, Vector3(3.5, 2.1, 0.08), Color("364d53"), "Witryna apteki")
	for u in [-1.75, 0.0, 1.75]:
		_facade_box(center + axis * u + normal * 0.21 + Vector3(0, 1.55, 0), axis, normal, Vector3(0.08, 2.2, 0.1), Color("e7e6db"), "Rama apteki")
	var backing:= BoxMesh.new()
	backing.size = Vector3(0.08, 0.58, 3.8)
	_part(self, "Tablica apteki", backing, Vector3(-10.76, 3.25, -218.7), _solid(Color("e7e5d8")))
	var label:= Label3D.new()
	label.name = "APTEKA na narożniku"
	label.text = "APTEKA"
	label.font = preload("res://assets/DejaVuSans.ttf")
	label.font_size = 68
	label.pixel_size = 0.009
	label.modulate = Color("1b3d70")
	label.outline_size = 0
	label.double_sided = true
	label.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), Vector3(-10.68, 3.25, -218.7))
	add_child(label)

	var projecting:= BoxMesh.new()
	projecting.size = Vector3(0.82, 0.68, 0.1)
	_part(self, "Niebieski szyld apteki", projecting, Vector3(-10.2, 3.55, -215.75), _solid(Color("183e8e")))
	var projecting_text:= Label3D.new()
	projecting_text.text = "APTEKA"
	projecting_text.font = preload("res://assets/DejaVuSans.ttf")
	projecting_text.font_size = 42
	projecting_text.pixel_size = 0.0032
	projecting_text.modulate = Color.WHITE
	projecting_text.outline_size = 0
	projecting_text.position = Vector3(-10.2, 3.56, -215.68)
	add_child(projecting_text)
	var step:= BoxMesh.new()
	step.size = Vector3(1.1, 0.16, 2.7)
	_part(self, "Stopień przed apteką", step, Vector3(-10.15, 0.08, -218.6), _solid(Color("b9b4aa")))
	var unit:= BoxMesh.new()
	unit.size = Vector3(0.95, 0.72, 0.38)
	_part(self, "Klimatyzator na aptece", unit, Vector3(-17.8, 2.55, -215.72), _solid(Color("deded8")))

func _facade_box(center: Vector3, axis: Vector3, normal: Vector3, size: Vector3, color: Color, name: String) -> void :
	var mesh:= BoxMesh.new()
	mesh.size = size
	var node:= _part(self, name, mesh, center, _solid(color))
	node.transform = Transform3D(Basis(axis, Vector3.UP, normal), center)

func _build_notary_front() -> void :

	var a:= Vector3(-14.6, 0, -193.2)
	var b:= Vector3(-13.2, 0, -208.0)
	var axis:= (b - a).normalized()
	var normal:= axis.cross(Vector3.UP).normalized()
	var shop:= a.lerp(b, 0.27)
	_facade_box(shop + normal * 0.16 + Vector3(0, 1.55, 0), axis, normal, Vector3(3.3, 2.05, 0.1), Color("3c5055"), "Witryna przy 3 Maja")
	for u in [-1.65, 0.0, 1.65]:
		_facade_box(shop + axis * u + normal * 0.22 + Vector3(0, 1.55, 0), axis, normal, Vector3(0.09, 2.2, 0.1), Color("e6ded0"), "Ramy witryny")
	var door:= a.lerp(b, 0.69)
	_facade_box(door + normal * 0.16 + Vector3(0, 1.28, 0), axis, normal, Vector3(1.15, 2.55, 0.09), Color("4b352a"), "Wejście do kamienicy")
	_facade_box(door + normal * 0.52 + Vector3(0, 0.1, 0), axis, normal, Vector3(1.65, 0.18, 0.75), Color("b68e79"), "Schody przed wejściem")
	var label:= Label3D.new()
	label.text = "NOTARIUSZ"
	label.font = preload("res://assets/DejaVuSans.ttf")
	label.font_size = 48
	label.pixel_size = 0.005
	label.modulate = Color("2e4260")
	label.outline_size = 0
	label.double_sided = true
	label.transform = Transform3D(Basis(axis, Vector3.UP, normal), door + normal * 0.24 + Vector3(0, 3.15, 0))
	add_child(label)
