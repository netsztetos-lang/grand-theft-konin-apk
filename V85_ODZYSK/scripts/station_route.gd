extends Node3D

const PKPStation = preload("res://scripts/pkp_station.gd")
const ROUTE_FILE:= "res://assets/station_route.json"
var roads: Array = []
var spawn_position:= Vector3(-240.5, 0.08, -2355.137)
var spawn_rotation:= 1.306
var asset: Dictionary

func _ready() -> void :
	asset = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_FILE))
	_build_surfaces()
	_build_rivers()
	_build_railings()
	var bridge:= preload("res://scripts/route_r10013.gd").new()
	bridge.name = "Most Toruński R10013"
	add_child(bridge)
	_build_street_furniture()



	var pkp:= PKPStation.new()
	pkp.name = "Dworzec PKP Konin"
	add_child(pkp)
	var district: Node3D = preload("res://assets/pkp_district_026.glb").instantiate()
	district.name = "PKP - infrastruktura i otoczenie 0.26"
	district.position = Vector3(-275, 0, -2375)
	add_child(district)

func _material(color: Color, texture: Texture2D = null) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = texture
	m.roughness = 0.88
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if texture == preload("res://assets/r10014/asphalt.png"):
		m.normal_enabled = true
		m.normal_texture = preload("res://assets/r10014/asphalt_normal.png")
		m.normal_scale = 0.42
	elif texture == preload("res://assets/r10014/red_pavers.png"):
		m.normal_enabled = true
		m.normal_texture = preload("res://assets/r10014/red_pavers_normal.png")
		m.normal_scale = 0.4
	return m

func _point(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))

func _triangle(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, height: float, uv_scale: float) -> void :
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(p * uv_scale)
		st.add_vertex(Vector3(p.x, height, - p.y))

func _strip(st: SurfaceTool, a: Vector2, b: Vector2, from_side: float, to_side: float, height: float, uv_scale: float) -> void :
	var direction:= (b - a).normalized()
	var normal:= Vector2( - direction.y, direction.x)
	var p1:= a + normal * from_side
	var p2:= a + normal * to_side
	var p3:= b + normal * to_side
	var p4:= b + normal * from_side
	_triangle(st, p1, p2, p3, height, uv_scale)
	_triangle(st, p1, p3, p4, height, uv_scale)

func _circle(st: SurfaceTool, p: Vector2, r: float, height: float, uv_scale: float) -> void :
	for i in range(10):
		var a:= TAU * float(i) / 10.0
		var b:= TAU * float(i + 1) / 10.0
		_triangle(st, p, p + Vector2(cos(a), sin(a)) * r, p + Vector2(cos(b), sin(b)) * r, height, uv_scale)

func _surface(st: SurfaceTool, name: String, mat: Material) -> void :
	st.generate_tangents()
	var mesh:= st.commit()
	if mesh == null or mesh.get_surface_count() == 0: return
	var instance:= MeshInstance3D.new()
	instance.name = name
	instance.mesh = mesh
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

func _width(name: String) -> float:
	match name:
		"Trasa Warszawska", "Poznańska": return 12.0
		"Dworzec autobusowy": return 12.0
		"Rondo Witolda Friemanna": return 8.0
		"Kolejowa", "Dworcowa": return 9.0
	return 8.0

func _build_surfaces() -> void :

	var generated: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/station_road_mesh.json"))
	var road:= SurfaceTool.new()
	var walk:= SurfaceTool.new()
	var markings:= SurfaceTool.new()
	for st in [road, walk, markings]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spec in [[road, generated["road"], 0.04, 0.35], [walk, generated["walk_base"], 0.027, 0.42]]:
		var vertices: Array = spec[1]
		for i in range(0, vertices.size(), 3):
			_triangle(spec[0], _point(vertices[i]), _point(vertices[i + 1]), _point(vertices[i + 2]), spec[2], spec[3])
	for step in asset["steps"]:
		var name: String = step["name"]
		var coords: Array = step["coordinates_m"]
		for i in range(coords.size() - 1):
			var a:= _point(coords[i])
			var b:= _point(coords[i + 1])
			if a.distance_to(b) < 0.05: continue
			roads.append({"name": name, "coordinates_m": [[a.x, a.y], [b.x, b.y]]})
			if maxf(a.y, b.y) < 318.0: continue
			if a.y < 318.0: a = a.lerp(b, (318.0 - a.y) / (b.y - a.y))
			if b.y < 318.0: b = b.lerp(a, (318.0 - b.y) / (a.y - b.y))
			var length:= a.distance_to(b)
			if name != "Dworzec autobusowy" and name != "Rondo Witolda Friemanna" and length > 5.0:
				var dir:= (b - a).normalized()
				var at:= 1.0
				while at + 2.5 < length:
					var mid:= a + dir * (at + 1.25)
					if not (mid.x > -480.0 and mid.x < -70.0 and mid.y > 2250.0 and mid.y < 2500.0) and not (340.0 <= mid.y and mid.y <= 430.0):
						_strip(markings, a + dir * at, a + dir * (at + 2.5), - 0.07, 0.07, 0.055, 0.4)
					at += 8.0
	_surface(walk, "Chodniki trasy", _material(Color(0.81, 0.78, 0.73), preload("res://assets/r10014/red_pavers.png")))
	_surface(road, "Jezdnia do dworca", _material(Color(0.91, 0.92, 0.92), preload("res://assets/r10014/asphalt.png")))
	_surface(markings, "Oznakowanie poziome", _material(Color(0.85, 0.84, 0.76)))
	_build_r10022_sidewalks()

func _build_r10022_sidewalks() -> void :


	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/corridor_r10022.json"))
	if not data is Dictionary: return
	var paving:= _material(Color(0.76, 0.72, 0.68), preload("res://assets/r10014/red_pavers.png"))
	var curb:= _material(Color(0.68, 0.67, 0.64), preload("res://assets/r10014/concrete.png"))
	for key in ["walk", "curb"]:
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: Array = data[key]
		for i in range(0, v.size(), 3):
			_triangle(st, _point(v[i]), _point(v[i + 1]), _point(v[i + 2]), 0.072 if key == "walk" else 0.085, 0.42)
		_surface(st, "R10022 " + key, paving if key == "walk" else curb)


func _build_rivers() -> void :

	var water:= _material(Color(0.055, 0.2, 0.25))
	water.metallic = 0.08
	water.roughness = 0.52
	for spec in [[-850.0, 850.0, 1045.0, 1150.0]]:
		var mesh:= PlaneMesh.new()
		mesh.size = Vector2(spec[1] - spec[0], spec[3] - spec[2])
		var n:= MeshInstance3D.new()
		n.name = "Woda - uproszczony zarys"
		n.mesh = mesh
		n.material_override = water
		n.position = Vector3((spec[0] + spec[1]) * 0.5, 0.006, - (spec[2] + spec[3]) * 0.5)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _build_railings() -> void :
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var beam:= BoxMesh.new()
	beam.size = Vector3(0.12, 0.24, 1.0)
	beam.material = _material(Color(0.66, 0.7, 0.69))
	mm.mesh = beam
	var transforms: Array[Transform3D] = []
	for step in asset["steps"]:
		var coords: Array = step["coordinates_m"]
		for i in range(coords.size() - 1):
			var a:= _point(coords[i])
			var b:= _point(coords[i + 1])
			var mid:= (a + b) * 0.5
			if not (mid.y > 1040 and mid.y < 1160): continue
			var dir:= (b - a).normalized()
			var right:= Vector2( - dir.y, dir.x)
			var width:= _width(step["name"]) * 0.5 + 1.75
			for side in [-1.0, 1.0]:
				var q: Vector2 = mid + right * width * side
				var angle:= atan2( - dir.x, dir.y)
				var basis:= Basis(Vector3.UP, angle).scaled_local(Vector3(1, 1, a.distance_to(b) + 0.1))
				transforms.append(Transform3D(basis, Vector3(q.x, 0.65, - q.y)))
	mm.instance_count = transforms.size()
	for i in range(transforms.size()): mm.set_instance_transform(i, transforms[i])
	var n:= MultiMeshInstance3D.new()
	n.name = "Barierki mostów"
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	preload("res://scripts/infrastructure_collision_r10021.gd").primitive_batch(self, beam, transforms, "R10021 barierki trasy")

func _build_street_furniture() -> void :

	var trunk_mesh:= CylinderMesh.new()
	trunk_mesh.top_radius = 0.11
	trunk_mesh.bottom_radius = 0.17
	trunk_mesh.height = 3.6
	trunk_mesh.material = _material(Color(0.28, 0.2, 0.14))
	var crown_mesh:= SphereMesh.new()
	crown_mesh.radius = 1.7
	crown_mesh.height = 3.2
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 4
	crown_mesh.material = _material(Color(0.53, 0.69, 0.43), preload("res://assets/tree_canopy.jpg"))
	var pole_mesh:= CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.09
	pole_mesh.height = 5.0
	pole_mesh.material = _material(Color(0.42, 0.45, 0.43))
	var trees: Array[Vector3] = []
	var lamps: Array[Vector3] = []
	var dist:= 0.0
	for step in asset["steps"]:
		if step["name"] in ["Plac Wolności", "Rondo Witolda Friemanna", "Dworzec autobusowy"]: continue
		var coords: Array = step["coordinates_m"]
		for i in range(coords.size() - 1):
			var a:= _point(coords[i])
			var b:= _point(coords[i + 1])
			var len:= a.distance_to(b)
			if len < 0.05: continue
			var right:= Vector2( - (b - a).normalized().y, (b - a).normalized().x)
			var count:= int((dist + len) / 32.0)
			for k in range(count):
				var t:= clampf((32.0 * (k + 1) - dist) / len, 0.0, 1.0)
				var p:= a.lerp(b, t)
				if p.y < 450 or (p.y > 1035 and p.y < 1170): continue

				if p.y < 2250.0: continue
				if p.x > -480.0 and p.x < -70.0 and p.y > 2250.0 and p.y < 2500.0: continue
				var offset:= _width(step["name"]) * 0.5 + 3.1
				var q:= p + right * offset
				lamps.append(Vector3(q.x, 2.5, - q.y))
				if p.y > 1200 and trees.size() < 65:
					q = p - right * (offset + 2.0)
					trees.append(Vector3(q.x, 0, - q.y))
			dist = fmod(dist + len, 32.0)
	_batch_positions("Pnie", trunk_mesh, trees, 1.8)
	var crowns: Array[Vector3] = []
	for i in range(trees.size()):
		var t:= trees[i]
		crowns.append(t + Vector3(0, 0.35, 0))
		crowns.append(t + Vector3(0.72, 0, 0.4))
		crowns.append(t + Vector3( - 0.62, - 0.13, - 0.45))
	_batch_positions("Korony drzew", crown_mesh, crowns, 4.2)
	_batch_positions("Latarnie", pole_mesh, lamps, 0)
	var arm:= BoxMesh.new()
	arm.size = Vector3(0.1, 0.12, 0.58)
	arm.material = _material(Color(0.38, 0.4, 0.39))
	var head:= BoxMesh.new()
	head.size = Vector3(0.3, 0.12, 0.48)
	head.material = _material(Color(0.47, 0.49, 0.48))
	var lens:= BoxMesh.new()
	lens.size = Vector3(0.23, 0.025, 0.36)
	lens.material = _material(Color(0.83, 0.82, 0.71))
	_batch_positions("R10022 ramiona latarni", arm, lamps, 2.38)
	_batch_positions("R10022 oprawy latarni", head, lamps, 2.5)
	_batch_positions("R10022 klosze latarni", lens, lamps, 2.425)


func _batch_positions(label: String, mesh: Mesh, positions: Array[Vector3], height: float) -> void :
	var batch:= MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = positions.size()
	for i in range(positions.size()):
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i] + Vector3(0, height, 0)))
	var n:= MultiMeshInstance3D.new()
	n.name = label
	n.multimesh = batch
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	if label == "Latarnie" or label == "Pnie":
		var poses: Array = []
		for i in range(batch.instance_count):
			poses.append(batch.get_instance_transform(i))
		preload("res://scripts/infrastructure_collision_r10021.gd").primitive_batch(self, mesh, poses, "R10021 " + label)

func _box(label: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh:= BoxMesh.new()
	mesh.size = size
	var node:= MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)
	return node


func _build_station_forecourt() -> void :

	var ground:= PlaneMesh.new()
	ground.size = Vector2(110, 55)
	var pavement_node:= MeshInstance3D.new()
	pavement_node.name = "Plac dworca - wstępna nawierzchnia"
	pavement_node.mesh = ground
	pavement_node.material_override = _material(Color(0.78, 0.78, 0.75), preload("res://assets/r10014/asphalt.png"))
	pavement_node.position = Vector3(-365, 0.015, -2421)
	pavement_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pavement_node)
	var white:= _material(Color(0.82, 0.81, 0.74))
	for x in [-370.5, -363.5, -356.5, -349.5]:
		_box("Oznakowanie parkingu", Vector3(0.09, 0.01, 4.5), Vector3(x, 0.027, -2408), white)
	var steel:= _material(Color(0.32, 0.35, 0.35))
	var shade:= _material(Color(0.12, 0.31, 0.41))

	for x in [-380.0, -375.0]:
		_box("Wiata - słupek", Vector3(0.1, 2.5, 0.1), Vector3(x, 1.25, -2436), steel)
		_box("Wiata - słupek", Vector3(0.1, 2.5, 0.1), Vector3(x, 1.25, -2434.5), steel)
	_box("Wiata - dach", Vector3(5.4, 0.12, 2.0), Vector3(-377.5, 2.54, -2435.25), shade)
	_box("Wiata - ławka", Vector3(3.4, 0.16, 0.55), Vector3(-377.5, 0.7, -2435.9), steel)
	for p in [Vector3(-346, 2.7, -2416), Vector3(-391, 2.7, -2434), Vector3(-406, 2.7, -2390)]:
		var pole:= CylinderMesh.new()
		pole.top_radius = 0.06
		pole.bottom_radius = 0.1
		pole.height = 5.4
		var n:= MeshInstance3D.new()
		n.name = "Latarnia przy dworcu"
		n.mesh = pole
		n.material_override = steel
		n.position = p
		add_child(n)
		_box("Lampa", Vector3(0.65, 0.13, 0.25), p + Vector3(0, 2.65, 0), white)

func _build_station_marker() -> void :

	var steel:= _material(Color(0.19, 0.24, 0.27))
	var blue:= _material(Color(0.06, 0.3, 0.49))
	_box("Dworzec - lewy słupek", Vector3(0.15, 3.2, 0.15), Vector3(-382, 1.6, -2429), steel)
	_box("Dworzec - prawy słupek", Vector3(0.15, 3.2, 0.15), Vector3(-382, 1.6, -2434), steel)
	_box("Dworzec - tablica orientacyjna", Vector3(0.22, 1.05, 5.2), Vector3(-382, 2.95, -2431.5), blue)
	var label:= Label3D.new()
	label.text = "DWORZEC\nAUTOBUSOWY"
	label.font = preload("res://assets/DejaVuSans.ttf")
	label.font_size = 52
	label.pixel_size = 0.008
	label.outline_size = 0
	label.position = Vector3(-381.87, 3.02, -2431.5)
	label.rotation.y = PI / 2.0
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)

func _bus_part(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void :
	var mesh:= BoxMesh.new()
	mesh.size = size
	var item:= MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = material
	parent.add_child(item)

func _add_temporary_bus() -> void :


	var bus:= StaticBody3D.new()
	bus.name = "Autobus 3D - tymczasowy"
	bus.position = Vector3(-382, 0, -2410.5)
	bus.rotation.y = PI / 2
	var body:= _material(Color(0.93, 0.82, 0.56))
	var band:= _material(Color(0.66, 0.12, 0.1))
	var glass:= _material(Color(0.13, 0.28, 0.34))
	glass.metallic = 0.25
	glass.roughness = 0.2
	var rubber:= _material(Color(0.035, 0.04, 0.045))
	_bus_part(bus, Vector3(2.45, 2.2, 10.3), Vector3(0, 1.5, 0), body)
	_bus_part(bus, Vector3(2.5, 0.48, 10.32), Vector3(0, 0.9, 0), band)
	for side in [-1.0, 1.0]:
		for i in range(5):
			_bus_part(bus, Vector3(0.035, 0.8, 1.62), Vector3(side * 1.24, 2.05, -3.8 + i * 1.86), glass)
		for z in [-3.35, 3.2]:
			var wheel:= MeshInstance3D.new()
			var cylinder:= CylinderMesh.new()
			cylinder.top_radius = 0.47
			cylinder.bottom_radius = 0.47
			cylinder.height = 0.23
			cylinder.radial_segments = 12
			wheel.mesh = cylinder
			wheel.material_override = rubber
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(side * 1.25, 0.47, z)
			bus.add_child(wheel)
	_bus_part(bus, Vector3(2.15, 1.0, 0.04), Vector3(0, 1.95, -5.17), glass)
	_bus_part(bus, Vector3(2.15, 0.65, 0.04), Vector3(0, 2.05, 5.17), glass)
	var shape:= CollisionShape3D.new()
	var box:= BoxShape3D.new()
	box.size = Vector3(2.5, 2.6, 10.4)
	shape.shape = box
	shape.position = Vector3(0, 1.3, 0)
	bus.add_child(shape)
	add_child(bus)
