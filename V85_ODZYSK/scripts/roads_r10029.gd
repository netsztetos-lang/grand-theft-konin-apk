extends Node3D


const ROOT:= "res://assets/r10029/"
const SIZE:= 256.0
const RADIUS:= 1
var game: Node3D
var keys: Dictionary = {}
var active: Dictionary = {}
var pending: Array[String] = []
var materials: Dictionary = {}
var last_cell:= Vector2i(2147483647, 2147483647)
var log_file: FileAccess
var failed: Dictionary = {}
var support_tiles: Dictionary = {}
var flush_timer:= 0.0
var road_triangles: Dictionary = {}
var road_lookup: Dictionary = {}
const ROAD_BIN:= 16.0
var building_tile:= false
var last_predicted:= Vector2i(2147483647, 2147483647)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / SIZE), floori( - p.z / SIZE))

func _key(cell: Vector2i) -> String:
	return "%d_%d" % [cell.x, cell.y]

func has_tile(p: Vector3) -> bool:
	return active.has(_key(_cell(p)))

func has_road_at(p: Vector3) -> bool:
	var tile:= _key(_cell(p))
	if not active.has(tile): return false
	var point:= Vector2(p.x, p.z)
	var bin:= Vector2i(floori(p.x / ROAD_BIN), floori(p.z / ROAD_BIN))
	var bins: Dictionary = road_lookup.get(tile, {})
	for tri in bins.get(bin, []):
		var a: Vector2 = tri[0]
		var b: Vector2 = tri[1]
		var c: Vector2 = tri[2]
		var u:= (b - a).cross(point - a)
		var v:= (c - b).cross(point - b)
		var w:= (a - c).cross(point - c)
		if (u >= - 0.001 and v >= - 0.001 and w >= - 0.001) or (u <= 0.001 and v <= 0.001 and w <= 0.001): return true
	return false

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if not data is Dictionary:
		push_error("R10029 road manifest unreadable")
		set_process(false)
		return
	keys = data.get("tiles", {})
	var proof = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "terrain_support_r10031.json"))
	if proof is Dictionary and FileAccess.get_sha256("res://assets/terrain_r4.json") == proof.get("terrain_sha256", "") and FileAccess.get_sha256("res://assets/route_r10013.json") == proof.get("route_sha256", ""):
		support_tiles = proof.get("tiles", {})
	log_file = FileAccess.open("user://r10029_roads.log", FileAccess.WRITE)

	if is_instance_valid(game) and is_instance_valid(game.car):
		_refresh(game.active_player().global_position)
		if not pending.is_empty():
			_load_tile(pending.pop_front())

func _process(_delta: float) -> void :
	if not is_instance_valid(game) or not is_instance_valid(game.car): return
	var p: Vector3 = game.active_player().global_position
	var cell:= _cell(p)
	var velocity: Vector3 = game.active_player().get_real_velocity()
	var predicted:= _cell(p + velocity.limit_length(45.0) * 2.0)
	if cell != last_cell or predicted != last_predicted:
		last_predicted = predicted
		_refresh(p)
	flush_timer += _delta
	if flush_timer >= 2.0 and log_file != null:
		log_file.flush()
		flush_timer = 0.0

	if not pending.is_empty() and not building_tile:
		building_tile = true
		await _load_tile(pending.pop_front(), true)
		building_tile = false

func _refresh(p: Vector3) -> void :
	last_cell = Vector2i(floori(p.x / SIZE), floori( - p.z / SIZE))
	var wanted: Dictionary = {}
	pending.clear()
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var cell: Vector2i = last_cell + d
		var key:= "%d_%d" % [cell.x, cell.y]
		if not keys.has(key): continue
		wanted[key] = true
		if not active.has(key) and not failed.has(key): pending.append(key)
	var forecast:= _key(last_predicted)
	if keys.has(forecast) and not wanted.has(forecast):
		wanted[forecast] = true
		if not active.has(forecast) and not failed.has(forecast): pending.push_front(forecast)

	for key in active.keys():
		if not wanted.has(key):
			var old: Node3D = active[key]
			remove_child(old)
			old.queue_free()
			active.erase(key)
			road_triangles.erase(key)
			road_lookup.erase(key)
			_log("UNLOAD " + str(key))

func _mat(group: String) -> StandardMaterial3D:
	if materials.has(group): return materials[group]
	var m:= StandardMaterial3D.new()
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var surface: String = group.get_slice("_", 1)
	match surface:
		"asphalt":
			m.albedo_texture = preload("res://assets/r10014/asphalt.png")
			m.albedo_color = Color(0.83, 0.83, 0.83)
		"stone":
			m.albedo_texture = preload("res://assets/r10014/granite.png")
		"pavers":
			m.albedo_texture = preload("res://assets/r10027/pavers_neutral.png")
		"concrete":
			m.albedo_texture = preload("res://assets/r10014/concrete.png")
		"soil":
			m.albedo_texture = preload("res://assets/r10014/soil.png")
		"water":

			m.albedo_color = Color(0.055, 0.2, 0.25)
			m.roughness = 0.55
			m.metallic = 0.06
	materials[group] = m
	return m

func _load_tile(key: String, incremental: bool = false) -> void :
	if active.has(key): return
	var start:= Time.get_ticks_msec()
	var tile_path:= ROOT + "tiles/" + key + ".json"
	var data = JSON.parse_string(FileAccess.get_file_as_string(tile_path))
	if not data is Dictionary:
		failed[key] = true
		_log("FAIL JSON " + key)
		return
	var cell:= key.split("_")
	var origin:= Vector3(float(cell[0]) * SIZE, 0, - float(cell[1]) * SIZE)
	var root:= Node3D.new()
	root.name = "R10029_" + key
	root.position = origin
	var faces:= PackedVector3Array()
	var proof: Dictionary = support_tiles.get(key, {})
	var supported: Dictionary = proof.get("runs", {}) if not proof.is_empty() and FileAccess.get_sha256(tile_path) == proof.get("sha256", "") else {}
	var drive_triangles: Array = []
	var lookup: Dictionary = {}
	var mesh:= ArrayMesh.new()
	var slice_start:= Time.get_ticks_usec()
	for group in data.keys():
		var values: Array = data[group]
		if values.is_empty() or values.size() % 9 != 0: continue
		if str(group).begins_with("drive_") or str(group).begins_with("road_") or str(group).begins_with("bridge_"): drive_triangles.append(values)
		var runs: Array = supported.get(group, [])
		var cursor:= 0
		var vertices:= PackedVector3Array()
		var normals:= PackedVector3Array()
		var uv:= PackedVector2Array()
		for i in range(0, values.size(), 9):
			if incremental and i % 288 == 0 and Time.get_ticks_usec() - slice_start > 2500:
				await get_tree().process_frame
				if not is_inside_tree():
					root.free()
					return
				slice_start = Time.get_ticks_usec()
			var a:= Vector3(float(values[i]), float(values[i + 1]), float(values[i + 2])) - origin
			var b:= Vector3(float(values[i + 3]), float(values[i + 4]), float(values[i + 5])) - origin
			var c:= Vector3(float(values[i + 6]), float(values[i + 7]), float(values[i + 8])) - origin
			var cross:= (c - a).cross(b - a)
			if cross.length_squared() < 1e-12: continue
			if cross.y < 0.0:
				var temp:= b
				b = c
				c = temp
				cross = - cross
			var normal:= cross.normalized()
			if str(group).begins_with("drive_") or str(group).begins_with("road_") or str(group).begins_with("bridge_"):
				var pa:= Vector2(a.x + origin.x, a.z + origin.z)
				var pb:= Vector2(b.x + origin.x, b.z + origin.z)
				var pc:= Vector2(c.x + origin.x, c.z + origin.z)
				for bx in range(floori((minf(pa.x, minf(pb.x, pc.x)) - 0.01) / ROAD_BIN), floori((maxf(pa.x, maxf(pb.x, pc.x)) + 0.01) / ROAD_BIN) + 1):
					for bz in range(floori((minf(pa.y, minf(pb.y, pc.y)) - 0.01) / ROAD_BIN), floori((maxf(pa.y, maxf(pb.y, pc.y)) + 0.01) / ROAD_BIN) + 1):
						var bin:= Vector2i(bx, bz)
						if not lookup.has(bin): lookup[bin] = []
						lookup[bin].append([pa, pb, pc])
			var tri:= i / 9
			while cursor < runs.size() and tri >= int(runs[cursor][1]): cursor += 1
			var terrain_supported:= cursor < runs.size() and tri >= int(runs[cursor][0]) and tri < int(runs[cursor][1])
			for v in [a, b, c]:
				vertices.append(v)
				normals.append(normal)
				uv.append(Vector2(v.x + origin.x, v.z + origin.z) * 0.35)
				if not str(group).begins_with("water_") and not terrain_supported: faces.append(v)
		if vertices.is_empty(): continue
		var arrays:= []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(str(group)))
	if mesh.get_surface_count() > 0:
		var visual:= MeshInstance3D.new()
		visual.name = "Nawierzchnie"
		visual.mesh = mesh
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(visual)
	if not faces.is_empty():
		var shape:= ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var collision:= CollisionShape3D.new()
		collision.shape = shape
		var body:= StaticBody3D.new()
		body.name = "RoadPhysics_" + key
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(collision)
		root.add_child(body)
	var tile_cell:= Vector2i(int(cell[0]), int(cell[1]))
	if incremental and (absi(tile_cell.x - last_cell.x) > 1 or absi(tile_cell.y - last_cell.y) > 1) and tile_cell != last_predicted:
		root.free()
		return
	add_child(root)
	active[key] = root
	road_triangles[key] = drive_triangles
	road_lookup[key] = lookup
	_log("LOAD %s faces=%d ms=%d" % [key, faces.size() / 3, Time.get_ticks_msec() - start])

func _log(message: String) -> void :
	if log_file != null:
		log_file.store_line("%d %s" % [Time.get_ticks_msec(), message])
