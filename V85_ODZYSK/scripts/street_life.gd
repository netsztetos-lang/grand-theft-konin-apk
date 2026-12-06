extends Node3D



var game: Node3D
var clock: float = 0.0
var signals_stop: bool = true
var people: Array = []
var body_instances: MultiMesh
var backpack_instances: MultiMesh
var backpack_pocket_instances: MultiMesh
var pose_instances: Array[MultiMesh] = []
var visible_people_count: int = 0
var outfit_colors:= [Color(0.48, 0.64, 0.84), Color(0.82, 0.42, 0.34), Color(0.52, 0.72, 0.52), Color(0.62, 0.58, 0.76), Color(0.8, 0.72, 0.48), Color(0.88, 0.9, 0.89)]
var signal_materials: Array[StandardMaterial3D] = []
const JunctionSignals = preload("res://scripts/junction_signals.gd")
var junction_signals: Node3D
var all_people: Array = []
var people_cells: Dictionary = {}
var refresh_timer:= 0.0
var reduced_density:= false
const MAX_PEOPLE:= 28
const Guard = preload("res://scripts/traffic_guard_r10029.gd")
var tuning:= Guard.config()
var physics_started:= false
const POSE_COUNT:= 12

func _ready() -> void :
	_create_people()
	_create_signals()
	junction_signals = JunctionSignals.new()
	junction_signals.terrain = game.terrain_r4
	add_child(junction_signals)
	_update_lamps()
	if junction_signals != null:
		junction_signals.update_lamps(clock)

func _shared_material() -> StandardMaterial3D:
	var material:= StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.85
	return material

func _multimesh(mesh: Mesh, count: int, name: String) -> MultiMesh:
	var data:= MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.use_custom_data = true
	data.mesh = mesh
	data.instance_count = count
	data.visible_instance_count = 0
	var node:= MultiMeshInstance3D.new()
	node.name = name
	node.multimesh = data
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	return data

func _create_people() -> void :
	var routes:= [
		[Vector2(-6.1, -28.0), Vector2(-2.2, -13.0)], 
		[Vector2(-18.0, 88.0), Vector2(-20.8, 115.0)], 
		[Vector2(-21.0, 1.7), Vector2(-48.0, -1.2)], 
		[Vector2(-72.0, -0.7), Vector2(-92.0, -3.4)], 
		[Vector2(-57.0, 8.0), Vector2(-58.8, 34.0)], 
		[Vector2(-69.0, 83.0), Vector2(-69.0, 114.0)], 
		[Vector2(-103.0, 82.0), Vector2(-105.0, 110.0)], 
		[Vector2(-112.0, 135.0), Vector2(-86.0, 141.0)], 
		[Vector2(-103.0, 19.0), Vector2(-108.0, 38.0)], 
		[Vector2(32.0, 220.0), Vector2(34.0, 281.0)], 
		[Vector2(-10.0, 224.0), Vector2(-5.6, 285.0)], 
		[Vector2(10.0, 285.0), Vector2(30.0, 286.0)]
	]
	var coverage = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10029/pedestrian_runtime.json"))
	if coverage is Dictionary:

		routes.clear()
		for r in coverage.get("routes", []):
			routes.append([Vector2(r[0][0], r[0][1]), Vector2(r[1][0], r[1][1])])
	else:
		coverage = JSON.parse_string(FileAccess.get_file_as_string("res://assets/street_coverage_r10022.json"))
		if coverage is Dictionary:
			for r in coverage["routes"]:
				routes.append([Vector2(r[0][0], r[0][1]), Vector2(r[1][0], r[1][1])])
	var shirts:= [Color("467da4"), Color("cc5948"), Color("e4c76c"), Color("508d66"), Color("b36290"), Color("54738e"), Color("d89957"), Color("365f78"), Color("785ca4"), Color("d16e73"), Color("43827c"), Color("d4a24e")]
	var pants:= [Color("333b47"), Color("404b52"), Color("3c3530"), Color("384b57")]
	var skins:= [Color("d5a283"), Color("bf876b"), Color("e2bb9e"), Color("9c6a51")]
	var hair:= [Color("2d2423"), Color("674734"), Color("b98b54"), Color("454044"), Color("b8aaa1")]


	for copy_index in range(1):
		for i in range(routes.size()):
			if copy_index == 1 and routes[i][0].distance_to(routes[i][1]) < 13.0:
				continue
			var n: int = i + copy_index * routes.size()
			var speed: float = 0.85 + float(n % 7) * 0.1
			var separation: float = routes[i][0].distance_to(routes[i][1]) * 0.5 / speed if copy_index == 1 else 0.0
			var initial_offset: float = float(i) * 2.7 + separation
			if i >= 12:
				initial_offset = float(i - 12) * 4.0 + separation
			people.append({"a": routes[i][0], "b": routes[i][1], "speed": speed, "offset": initial_offset, "shirt": shirts[(i * 3 + copy_index * 5) % shirts.size()], "pants": pants[(i + copy_index) % pants.size()], "skin": skins[(i + copy_index * 2) % skins.size()], "hair": hair[n % hair.size()], "height": 0.89 + float(n % 9) * 0.025, "style": (n * 7 + int(float(n) / 5.0)) % 4, "bag": n % 4 == 0})
	all_people = people.duplicate()
	_index_people()
	people.clear()


	var source: Node = load("res://assets/pedestrians_r10004.glb").instantiate()
	for pose in range(POSE_COUNT):
		var part: MeshInstance3D = source.find_child("Pose_%d" % pose, true, false) as MeshInstance3D
		var person_mesh: Mesh = part.mesh.duplicate()
		for surface in range(person_mesh.get_surface_count()):
			var original:= person_mesh.surface_get_material(surface) as BaseMaterial3D
			var material:= ShaderMaterial.new()
			material.shader = preload("res://scripts/pedestrian.gdshader")
			material.set_shader_parameter("clothing_texture", original.albedo_texture)
			person_mesh.surface_set_material(surface, material)
		pose_instances.append(_multimesh(person_mesh, MAX_PEOPLE, "Postacie przechodniów – faza %d" % pose))
	source.free()
	body_instances = pose_instances[0]

	var pack:= SphereMesh.new()
	pack.radius = 0.17
	pack.height = 0.46
	pack.radial_segments = 12
	pack.rings = 8
	pack.material = _shared_material()
	backpack_instances = _multimesh(pack, MAX_PEOPLE, "Plecaki 3D")
	var pocket:= SphereMesh.new()
	pocket.radius = 0.115
	pocket.height = 0.24
	pocket.radial_segments = 10
	pocket.rings = 6
	pocket.material = _shared_material()
	backpack_pocket_instances = _multimesh(pocket, MAX_PEOPLE, "Kieszenie plecaków 3D")
	set_reduced_density(false)

func set_reduced_density(reduced: bool) -> void :
	reduced_density = reduced
	if body_instances == null:
		return
	if physics_started:
		refresh_timer = 0.0

func _index_people() -> void :
	people_cells.clear()
	for i in range(all_people.size()):
		var person: Dictionary = all_people[i]
		person["route_id"] = i
		var a: Vector2 = person.a
		var b: Vector2 = person.b
		for x in range(floori(minf(a.x, b.x) / 256.0), floori(maxf(a.x, b.x) / 256.0) + 1):
			for y in range(floori(minf(a.y, b.y) / 256.0), floori(maxf(a.y, b.y) / 256.0) + 1):
				var cell:= Vector2i(x, y)
				if not people_cells.has(cell): people_cells[cell] = []
				people_cells[cell].append(person)

func _refresh_people() -> void :
	if game == null or game.car == null:
		return
	var pos: Vector3 = game.active_player().global_position
	var here:= Vector2(pos.x, - pos.z)
	var ranked: Array = []
	var nearby: Array = []
	var seen: Dictionary = {}
	for x in range(floori((here.x - 145.0) / 256.0), floori((here.x + 145.0) / 256.0) + 1):
		for y in range(floori((here.y - 145.0) / 256.0), floori((here.y + 145.0) / 256.0) + 1):
			for person in people_cells.get(Vector2i(x, y), []):
				if seen.has(person.route_id): continue
				seen[person.route_id] = true
				nearby.append(person)
	for person in nearby:
		var a: Vector2 = person.a
		var b: Vector2 = person.b
		var length:= maxf(0.01, a.distance_to(b))
		var progress:= fposmod((clock + float(person.offset)) * float(person.speed) / length, 2.0)
		var point:= a.lerp(b, progress if progress <= 1.0 else 2.0 - progress)
		if person.get("selected_last", false) and person.has("position"):
			var old: Vector3 = person.position
			point = Vector2(old.x, - old.z)
		var distance:= here.distance_squared_to(point)
		if distance < 145.0 * 145.0:
			ranked.append([distance - (700.0 if person.get("selected_last", false) else 0.0), person])
	ranked.sort_custom( func(a, b): return a[0] < b[0])
	var previous_people:= people.duplicate()
	people.clear()
	var busy_area: bool = (here.y >= 218.0 and here.y <= 300.0 and here.x >= -15.0 and here.x <= 45.0) or (here.y > 2250.0 and here.y < 2500.0 and here.x > -480.0 and here.x < -70.0)
	var cap:= int(tuning.get("ped_square" if busy_area else "ped_street", 16 if busy_area else 7))
	if reduced_density: cap = int(tuning.get("ped_low_square" if busy_area else "ped_low_street", 8 if busy_area else 4))
	cap = clampi(cap, 0, MAX_PEOPLE)
	var chosen: Array[Vector2] = []
	for candidate in ranked:
		if people.size() >= cap: break
		var person: Dictionary = candidate[1]
		var a: Vector2 = person.a
		var b: Vector2 = person.b
		var progress:= fposmod((clock + float(person.offset)) * float(person.speed) / maxf(0.01, a.distance_to(b)), 2.0)
		var point:= a.lerp(b, progress if progress <= 1.0 else 2.0 - progress)
		if person.get("selected_last", false) and person.has("position"):
			var old: Vector3 = person.position
			point = Vector2(old.x, - old.z)
		else:
			var spawn:= Vector3(point.x, game.terrain_r4.height_at(point.x, - point.y), - point.y)
			if not Guard.safe_spawn(game.active_player(), spawn, float(tuning.get("ped_spawn_min_m", 20)), float(tuning.get("ped_spawn_front_m", 65))): continue
			if _near_vehicle(spawn) or not _clear_ped(spawn): continue
			person.erase("position")
			person.erase("hit_until")
			person.erase("hit_position")
			person.erase("blocked_time")
			person.erase("probe_at")
			person.erase("probe_clear")
		var spaced:= true
		for other in chosen:
			if point.distance_to(other) < (3.0 if busy_area else 5.0):
				spaced = false
				break
		if not spaced: continue
		chosen.append(point)
		people.append(person)
	for person in previous_people:
		person["selected_last"] = false
	for person in people:
		person["selected_last"] = true
	visible_people_count = people.size()

func _near_vehicle(point: Vector3) -> bool:
	var vehicles: Array = game.cars_owned.duplicate()
	if not vehicles.has(game.car): vehicles.append(game.car)
	if game.police != null and game.police.visible: vehicles.append(game.police)
	for state in game.traffic:
		if state.body.visible: vehicles.append(state.body)
	for actor in vehicles:
		if not is_instance_valid(actor) or actor.global_position.distance_squared_to(point) > 64.0: continue
		var variant:= int(actor.get_meta("civilian_variant", -1))
		var dimensions: Vector3 = game.CIVILIAN_SIZES[variant] if variant >= 0 else Vector3(2.104, 1.56, 4.907)
		var local: Vector3 = actor.to_local(point)
		if absf(local.x) < dimensions.x * 0.5 + 0.65 and absf(local.z) < dimensions.z * 0.5 + 0.9:
			return true
	return false

func _clear_ped(point: Vector3) -> bool:

	return Guard.clear_box(get_world_3d(), point + Vector3(0, 1.04, 0), Vector3(0.58, 1.44, 0.58), Basis.IDENTITY)

func _update_people(delta: float = 0.0) -> void :

	var counts: Array[int] = []
	counts.resize(POSE_COUNT)
	counts.fill(0)
	var bag_count:= 0
	for i in range(visible_people_count):
		var person: Dictionary = people[i]
		var start: Vector2 = person.a
		var finish: Vector2 = person.b
		var length: float = maxf(0.01, start.distance_to(finish))
		var travel: float = fposmod((clock + float(person.offset)) * float(person.speed) / length, 2.0)
		var fraction: float = travel if travel <= 1.0 else 2.0 - travel
		var direction: Vector2 = (finish - start).normalized() * (1.0 if travel <= 1.0 else -1.0)
		var p: Vector2 = start.lerp(finish, fraction)
		var position:= Vector3(p.x, game.terrain_r4.height_at(p.x, - p.y) + 0.025, - p.y)
		var waiting:= false
		if delta > 0.0 and person.has("position"):
			var previous: Vector3 = person.position

			if clock >= float(person.get("probe_at", 0.0)):
				person["probe_at"] = clock + 0.12
				var lookahead:= position + Vector3(direction.x, 0, - direction.y) * 0.18
				person["probe_clear"] = _clear_ped(position) and _clear_ped(lookahead)
			if _near_vehicle(position) or not bool(person.get("probe_clear", true)): waiting = true
			for j in range(visible_people_count):
				if i == j or not people[j].has("position"): continue
				var other: Vector3 = people[j].position
				if position.distance_squared_to(other) < 1.44 and position.distance_squared_to(other) < previous.distance_squared_to(other):
					waiting = true
					break
			if waiting:
				person["offset"] = float(person.offset) - delta
				position = previous
				person["blocked_time"] = float(person.get("blocked_time", 0.0)) + delta
				if float(person.blocked_time) > 1.8:

					var phase:= fposmod((clock + float(person.offset)) * float(person.speed) / length, 2.0)
					person["offset"] = (2.0 - phase) * length / float(person.speed) - clock
					person["blocked_time"] = 0.0
					person["probe_at"] = 0.0
			else:
				person["blocked_time"] = 0.0
		var hit: bool = float(person.get("hit_until", 0.0)) > clock
		if hit:
			position = person.get("hit_position", position)
		person["position"] = position
		var surface_y:= 0.16 if position.z < -35 and position.z > -120 and position.x > -25 else 0.03
		var yaw: float = atan2(direction.x, - direction.y)
		var facing:= Basis(Vector3.UP, yaw)
		var height: float = float(person.height)
		var width:= 0.93 + float(posmod(int(person.offset * 10.0), 9)) * 0.018
		var body_basis:= facing * Basis.from_scale(Vector3(height * width, height, height * width))
		if hit:
			body_basis = facing * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(height, height, height))
		var frame:= 0 if hit or waiting else int(fposmod((clock + float(person.offset)) * float(person.speed) * float(POSE_COUNT) / 1.08, float(POSE_COUNT)))
		var slot: int = counts[frame]
		counts[frame] += 1
		pose_instances[frame].set_instance_transform(slot, Transform3D(body_basis, position + Vector3(0, surface_y + 0.04 if hit else surface_y, 0)))
		pose_instances[frame].set_instance_color(slot, person.shirt)
		var trousers: Color = person.pants
		trousers.a = float(person.style) / 3.0
		pose_instances[frame].set_instance_custom_data(slot, trousers)
		if person.bag and not hit and position.distance_squared_to(game.active_player().global_position) < 55.0 * 55.0:
			var origin:= position + Vector3(0, surface_y, 0)
			var color:= Color("263c49") if int(person.style) % 2 == 0 else Color("55483e")
			backpack_instances.set_instance_transform(bag_count, Transform3D(body_basis * Basis.from_scale(Vector3(0.85, 1.0, 0.48)), origin + body_basis * Vector3(0, 1.2, - 0.17)))
			backpack_instances.set_instance_color(bag_count, color)
			backpack_pocket_instances.set_instance_transform(bag_count, Transform3D(body_basis * Basis.from_scale(Vector3(0.9, 1.0, 0.39)), origin + body_basis * Vector3(0, 1.12, - 0.245)))
			backpack_pocket_instances.set_instance_color(bag_count, color.lightened(0.13))
			bag_count += 1
	for pose in range(pose_instances.size()):
		pose_instances[pose].visible_instance_count = counts[pose]
	backpack_instances.visible_instance_count = bag_count
	backpack_pocket_instances.visible_instance_count = bag_count

func _solid(color: Color, rough: float = 0.7) -> StandardMaterial3D:
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material

func _mesh_part(parent: Node3D, mesh: Mesh, position: Vector3, material: Material) -> MeshInstance3D:
	var node:= MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = position
	parent.add_child(node)
	return node

func _create_signals() -> void :
	var pole_mesh:= CylinderMesh.new()
	pole_mesh.top_radius = 0.075
	pole_mesh.bottom_radius = 0.095
	pole_mesh.height = 3.7
	pole_mesh.radial_segments = 8
	var housing_mesh:= BoxMesh.new()
	housing_mesh.size = Vector3(0.36, 0.98, 0.25)
	var lens_mesh:= SphereMesh.new()
	lens_mesh.radius = 0.105
	lens_mesh.height = 0.21
	lens_mesh.radial_segments = 12
	lens_mesh.rings = 6
	var pole_mat:= _solid(Color("484d50"))
	var housing_mat:= _solid(Color("171e22"))
	for color in [Color("e82318"), Color("ffc128"), Color("1ed466")]:
		var material:= _solid(color * 0.18)
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.0
		signal_materials.append(material)


	for spec in [[-187.4, -19.3, PI / 2], [-194.0, -29.0, - PI / 2]]:
		var pole:= Node3D.new()
		pole.name = "Sygnalizacja świetlna 3D"
		pole.position = Vector3(spec[0], 0, - spec[1])
		pole.rotation.y = spec[2]
		add_child(pole)
		_mesh_part(pole, pole_mesh, Vector3(0, 1.85, 0), pole_mat)
		_mesh_part(pole, housing_mesh, Vector3(0, 3.45, 0), housing_mat)
		var body:= StaticBody3D.new()
		body.collision_layer = 2
		body.collision_mask = 1
		var shape:= CollisionShape3D.new()
		var cylinder:= CylinderShape3D.new()
		cylinder.radius = 0.12
		cylinder.height = 3.7
		shape.shape = cylinder
		shape.position = Vector3(0, 1.85, 0)
		body.add_child(shape)
		pole.add_child(body)
		for i in range(3):
			_mesh_part(pole, lens_mesh, Vector3(0, 3.73 - i * 0.28, 0.17), signal_materials[i])

func _update_lamps() -> void :
	var t: float = fposmod(clock, 22.0)
	var active: int = 0 if t < 8.0 else 1 if t < 10.0 else 2 if t < 19.0 else 1
	signals_stop = active != 2
	var colors:= [Color("e82318"), Color("ffc128"), Color("1ed466")]
	for i in range(signal_materials.size()):
		var lit: bool = i == active
		signal_materials[i].albedo_color = colors[i] if lit else colors[i] * 0.15
		signal_materials[i].emission_energy_multiplier = 1.15 if lit else 0.0

func _physics_process(delta: float) -> void :
	physics_started = true
	if game != null and ((game.hud != null and game.hud.map_open) or game.finished):
		return
	clock += delta
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = maxf(0.25, float(tuning.get("ped_refresh_s", 0.55)))
		_refresh_people()
	_update_people(delta)
	_update_lamps()
	if junction_signals != null:
		junction_signals.update_lamps(clock)
