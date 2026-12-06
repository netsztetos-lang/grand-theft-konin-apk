extends Node3D

const SIZE:= 256.0
const Most200R23 = preload("res://scripts/most200_r10023.gd")
var most200:= Most200R23.new()
const AllFacades = preload("res://scripts/all_facades.gd")
const SectorVegetation = preload("res://scripts/sector_vegetation.gd")
var vegetation:= SectorVegetation.new()
var game: Node
var loaded: Dictionary = {}
var available: Dictionary = {}
var north_exclusions: Dictionary = {}
var route_facade_sectors: Dictionary = {}
var timer:= 0.0
var last_cell:= ""
var stream_log: FileAccess
var busy:= false
var loading_key:= ""
const BUILD_BUDGET_USEC:= 2200
var walls:= StandardMaterial3D.new()
var stucco:= StandardMaterial3D.new()
var cladding:= StandardMaterial3D.new()
var roofs:= StandardMaterial3D.new()
var pitched_roofs:= StandardMaterial3D.new()
var building_base_y:= 0.0
var building_tint:= Color.WHITE
var roof_tint:= Color.WHITE
var asphalt:= StandardMaterial3D.new()
var pavement:= StandardMaterial3D.new()
var infrastructure_materials: Dictionary = {}
const INFRASTRUCTURE_DIR:= "res://assets/infrastructure/"

func _ready() -> void :
	walls.albedo_texture = preload("res://assets/r10014/plaster.png")
	walls.normal_enabled = true
	walls.normal_texture = preload("res://assets/r10014/plaster_normal.png")
	walls.normal_scale = 0.26
	walls.albedo_color = Color(0.95, 0.94, 0.92)
	walls.vertex_color_use_as_albedo = true
	roofs.albedo_color = Color(0.96, 0.95, 0.94)
	roofs.albedo_texture = preload("res://assets/roof_micro_r3.png")
	roofs.vertex_color_use_as_albedo = true
	roofs.normal_enabled = true
	roofs.normal_texture = preload("res://assets/r10019/flat_roof_normal.png")
	roofs.normal_scale = 0.3
	asphalt.albedo_texture = preload("res://assets/r10014/asphalt.png")
	pavement.albedo_texture = preload("res://assets/r10014/red_pavers.png")
	pitched_roofs.albedo_texture = preload("res://assets/roof_tile_handmade.jpg")
	pitched_roofs.albedo_color = Color(0.96, 0.96, 0.96)
	pitched_roofs.vertex_color_use_as_albedo = true
	pitched_roofs.normal_enabled = true
	pitched_roofs.normal_texture = preload("res://assets/r10016/roof_normal.png")
	pitched_roofs.normal_scale = 0.33
	for mat in [stucco, cladding]:
		mat.vertex_color_use_as_albedo = true
		mat.normal_enabled = true
		mat.normal_scale = 0.65
	stucco.albedo_texture = preload("res://assets/r10002_stucco.png")
	stucco.normal_texture = preload("res://assets/r10002_stucco_normal.png")
	cladding.albedo_texture = preload("res://assets/r10002_cladding.png")
	cladding.normal_texture = preload("res://assets/r10002_cladding_normal.png")
	for mat in [walls, stucco, cladding, roofs, pitched_roofs, asphalt, pavement]:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.94
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_setup_infrastructure_materials()
	if FileAccess.file_exists("user://r10021_sectors.log"):
		var directory:= DirAccess.open("user://")
		if directory != null:
			if directory.file_exists("r10021_sectors_previous.log"):
				directory.remove("r10021_sectors_previous.log")
			directory.rename("r10021_sectors.log", "r10021_sectors_previous.log")
	stream_log = FileAccess.open("user://r10021_sectors.log", FileAccess.WRITE)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_expansion_manifest.json"))
	var excluded = JSON.parse_string(FileAccess.get_file_as_string("res://assets/north_sector_exclusions.json"))
	if excluded is Dictionary:
		north_exclusions = excluded
	var route_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/route_facade_profiles_r10016.json"))
	if route_data is Dictionary:
		route_facade_sectors = route_data.get("sectors", {})
	for key in manifest["sector_keys"]:
		available[str(key)] = true

func _process(delta: float) -> void :
	timer -= delta
	if timer > 0 or game.car == null or busy:
		return
	timer = 0.12
	var p: Vector3 = game.active_player().global_position
	var cx:= floori(p.x / SIZE)
	var cy:= floori( - p.z / SIZE)


	var radius:= 1
	var cell:= "%d_%d" % [cx, cy]
	if last_cell != cell:
		last_cell = cell
		_log_stream("CELL " + cell, p)
	var desired: Dictionary = {}
	var nearest:= ""
	var nearest_distance:= INF
	for x in range(cx - radius, cx + radius + 1):
		for y in range(cy - radius, cy + radius + 1):
			var key:= "%d_%d" % [x, y]
			if not available.has(key):
				continue
			desired[key] = true
			if not loaded.has(key):
				var point:= Vector2(p.x, - p.z)
				var nearest_point:= Vector2(clampf(point.x, x * SIZE, (x + 1) * SIZE), clampf(point.y, y * SIZE, (y + 1) * SIZE))
				var distance:= point.distance_squared_to(nearest_point)
				if key == cell: distance = -1.0
				if distance < nearest_distance:
					nearest_distance = distance
					nearest = key
	var removed:= false
	for key in loaded.keys():
		if not desired.has(key):
			var old: Node3D = loaded[key]
			loaded.erase(key)
			if is_instance_valid(old):
				old.queue_free()
			removed = true
			_log_stream("UNLOAD " + str(key), p)

	if removed: return
	if not nearest.is_empty():
		busy = true
		_log_stream("BEGIN " + nearest, p)
		loading_key = nearest
		await _load_sector(nearest, true)
		_log_stream("END " + nearest, game.active_player().global_position)
		loading_key = ""
		busy = false

func _log_stream(event: String, p: Vector3) -> void :
	if stream_log == null: return
	stream_log.store_line("%d %s pos=%s sectors=%s building=%s static_bytes=%d video_bytes=%d" % [Time.get_ticks_msec(), event, str(p), str(loaded.keys()), loading_key, int(Performance.get_monitor(Performance.MEMORY_STATIC)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))])
	stream_log.flush()



func _vertex(st: SurfaceTool, p: Vector3, uv: Vector2, normal: Vector3, roof_face: bool = false) -> void :
	st.set_uv(uv)
	st.set_normal(normal)
	st.set_color(roof_tint if roof_face else building_tint)
	if not roof_face and absf(normal.y) < 0.5 and absf(p.y) < 1e-05:
		p.y = minf(building_base_y, game.terrain_r4.height_at(p.x, p.z)) - 0.08
	else:
		p.y += building_base_y
	st.add_vertex(p)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void :
	var n:= (c - a).cross(b - a)
	if n.length_squared() < 1e-08:
		return
	if n.y < 0.0:
		var swap:= b
		b = c
		c = swap
		n = - n
	n = n.normalized()


	var roof_u:= Vector3.RIGHT
	if absf(n.dot(roof_u)) > 0.9:
		roof_u = Vector3.BACK
	roof_u = (roof_u - n * n.dot(roof_u)).normalized()
	var roof_v:= n.cross(roof_u).normalized()
	for point in [a, b, c]:
		var v: Vector3 = point
		_vertex(st, v, Vector2(v.dot(roof_u), v.dot(roof_v)) * 0.25, n, true)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void :


	var n:= (c - a).cross(b - a).normalized()
	var width:= Vector2(b.x - a.x, b.z - a.z).length() * 0.25
	var ua:= Vector2(0, a.y * 0.25)
	var ub:= Vector2(width, b.y * 0.25)
	var uc:= Vector2(width, c.y * 0.25)
	var ud:= Vector2(0, d.y * 0.25)
	_vertex(st, a, ua, n)
	_vertex(st, b, ub, n)
	_vertex(st, c, uc, n)
	_vertex(st, a, ua, n)
	_vertex(st, c, uc, n)
	_vertex(st, d, ud, n)

func _ring_for_walls(ring: Array, hole: bool) -> Array:
	var signed_area:= 0.0
	for i in range(ring.size()):
		var a: Array = ring[i]
		var b: Array = ring[(i + 1) % ring.size()]
		signed_area += float(a[0]) * float(b[1]) - float(b[0]) * float(a[1])
	var result:= ring.duplicate()
	if (signed_area > 0.0) != hole:
		result.reverse()
	return result

func _surface(st: SurfaceTool, mat: Material, parent: Node3D, collision: bool) -> void :
	var mesh:= st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var node:= MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	if collision:
		var shape:= mesh.create_trimesh_shape()
		shape.backface_collision = true
		var body:= StaticBody3D.new()
		var collider:= CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		node.add_child(body)

func _load_sector(key: String, incremental: bool = false) -> void :


	while not incremental and busy:
		await get_tree().process_frame
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_sectors/" + key + ".json"))
	if not data is Dictionary or not data.get("buildings") is Array or loaded.has(key):
		return
	var parent:= Node3D.new()
	parent.name = "Sector_" + key
	add_child(parent)
	var details = AllFacades.new()
	var route_profiles: Dictionary = route_facade_sectors.get(key, {})
	var profiles: Array = []
	var profile_path:= "res://assets/building_profiles/" + key + ".json"
	if FileAccess.file_exists(profile_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		if parsed is Array:
			profiles = parsed
	var wall:= SurfaceTool.new()
	var stucco_wall:= SurfaceTool.new()
	var cladding_wall:= SurfaceTool.new()
	var roof:= SurfaceTool.new()
	var pitched:= SurfaceTool.new()
	var pitched_count:= 0
	for st in [wall, stucco_wall, cladding_wall, roof, pitched]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_count:= 0
	var wall_counts:= [0, 0, 0]
	var roof_count:= 0
	var fixes: Dictionary = {}
	var fix_path:= "res://assets/building_corrections/" + key + ".json"
	if FileAccess.file_exists(fix_path):
		var fix_data = JSON.parse_string(FileAccess.get_file_as_string(fix_path))
		if fix_data is Dictionary:
			fixes = fix_data
	var measured: Dictionary = {}
	var measured_path:= "res://assets/verified_roofs/" + key + ".json"
	if FileAccess.file_exists(measured_path):
		var measured_data = JSON.parse_string(FileAccess.get_file_as_string(measured_path))
		if measured_data is Dictionary:
			measured = measured_data
	var silhouettes: Dictionary = {}
	var silhouette_path:= "res://assets/roof_silhouettes/" + key + ".json"
	if FileAccess.file_exists(silhouette_path):
		var silhouette_data = JSON.parse_string(FileAccess.get_file_as_string(silhouette_path))
		if silhouette_data is Dictionary:
			silhouettes = silhouette_data



	var omitted: Dictionary = {}
	for index in north_exclusions.get(key, []):
		omitted[int(index)] = true
	var slice_started:= Time.get_ticks_usec()
	for building_index in range(data["buildings"].size()):
		if incremental and building_index > 0 and Time.get_ticks_usec() - slice_started >= BUILD_BUDGET_USEC:
			await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(parent): return
			var current: Vector3 = game.active_player().global_position
			var parts:= key.split("_")
			if absi(int(parts[0]) - floori(current.x / SIZE)) > 1 or absi(int(parts[1]) - floori( - current.z / SIZE)) > 1:
				loaded.erase(key)
				parent.queue_free()
				_log_stream("CANCEL " + key, current)
				return
			slice_started = Time.get_ticks_usec()


		if omitted.has(building_index):
			continue
		var seed:= absi((key + str(building_index)).hash())
		var profile = profiles[building_index] if building_index < profiles.size() else null
		var entry = data["buildings"][building_index]
		if not entry is Array or entry.size() < 2 or not entry[0] is Array or entry[0].size() < 3: continue
		if most200.try_build(key, building_index, entry, parent, game.terrain_r4):
			continue
		var center:= Vector2.ZERO
		for xy in entry[0]:
			center += Vector2(float(xy[0]), - float(xy[1]))
		center /= float(entry[0].size())
		building_base_y = game.terrain_r4.height_at(center.x, center.y) + 0.025
		details.vertical_offset = building_base_y
		var style:= -1
		var profile_h:= float(entry[1])
		if fixes.has(str(building_index)):
			profile_h = float(fixes[str(building_index)]["height_m"])
		var silhouette: Dictionary = silhouettes.get(str(building_index), {})
		var pitched_house: bool = not silhouette.is_empty() and not measured.has(str(building_index)) and not fixes.has(str(building_index))
		if pitched_house:
			profile_h = float(silhouette["eave"])

		var use_profile: bool = profile is Array and not measured.has(str(building_index))
		if use_profile:
			var route_spans: Array = route_profiles.get(str(building_index), [])
			style = int(profile[0])
			seed = int(profile[1])
			for span_index in range(profile[3].size()):
				var span: Array = profile[3][span_index]
				var pa:= Vector3(float(span[0]), 0, - float(span[1]))
				var pb:= Vector3(float(span[2]), 0, - float(span[3]))
				var n:= Vector3.UP.cross(pb - pa).normalized()
				details.add_wall(pa, pb, profile_h, n, span_index == int(profile[2]), true, style, seed, float(span[4]), int(silhouette["floors"]) if pitched_house else (int(profile[5]) if profile.size() > 5 else 0), bool(span[5]) if span.size() > 5 else true, int(profile[6]) if profile.size() > 6 else -1, int(span[6]) if span.size() > 6 else 0, route_spans.has(float(span_index)))
			if not pitched_house and profile.size() > 4 and profile[4].size() == 3:
				var rp: Array = profile[4]
				details.add_roof_detail(Vector3(float(rp[0]), profile_h, - float(rp[1])), float(rp[2]), style, seed, not route_spans.is_empty())

		var wall_colors:= [Color("d4c8b7"), Color("e3dfd4"), Color("c3c6c1"), Color("c9b9a2"), Color("bfc3c5"), Color("ddc3a9"), Color("cccbbd")]
		var roof_colors:= [Color("6e4a3e"), Color("54514f"), Color("826655"), Color("777879"), Color("5e5552")]
		building_tint = wall_colors[seed % wall_colors.size()]
		roof_tint = roof_colors[seed % roof_colors.size()]
		if style == 4:
			building_tint = [Color("c6c8c0"), Color("a6b0b3"), Color("b6bab7"), Color("b6b9b1")][seed % 4]
			roof_tint = [Color("747a7c"), Color("92999b"), Color("697176")][seed % 3]
		elif style == 3:
			building_tint = [Color("dcd4c2"), Color("dadcda"), Color("c3c9c4"), Color("d8c6b6"), Color("ccd3d9")][seed % 5]
		elif style == 0:
			building_tint = [Color("b5b3aa"), Color("c6b6a4"), Color("b7bdb9")][seed % 3]

		if not use_profile and not measured.has(str(building_index)):
			var shade:= 0.95 + float(seed % 11) * 0.009
			building_tint = Color(building_tint.r * shade, building_tint.g * shade, building_tint.b * shade)
		var wall_group:= 1 if style in [1, 2, 3] else (2 if style == 4 and seed % 2 == 0 else 0)
		var facade_wall: SurfaceTool = [wall, stucco_wall, cladding_wall][wall_group]
		if measured.has(str(building_index)):
			var patch: Dictionary = measured[str(building_index)]
			var entrance_edge:= -1
			var longest:= 0.0
			for j in range(patch["wall_edges"].size()):
				var e: Array = patch["wall_edges"][j]
				var length:= Vector2(e[0][0], e[0][1]).distance_to(Vector2(e[1][0], e[1][1]))
				if length > longest:
					longest = length
					entrance_edge = j
			for edge_index in range(patch["wall_edges"].size()):
				var edge: Array = patch["wall_edges"][edge_index]
				var a:= Vector3(float(edge[0][0]), float(edge[0][2]), - float(edge[0][1]))
				var b:= Vector3(float(edge[1][0]), float(edge[1][2]), - float(edge[1][1]))
				_quad(facade_wall, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), b, a)
				_add_facade(details, Vector2(a.x, a.z), Vector2(b.x, b.z), minf(a.y, b.y), edge_index == entrance_edge)
				wall_count += 1
				wall_counts[wall_group] += 1
			for t in patch["roof_triangles"]:
				_tri(roof, Vector3(float(t[0][0]), float(t[0][2]), - float(t[0][1])), Vector3(float(t[1][0]), float(t[1][2]), - float(t[1][1])), Vector3(float(t[2][0]), float(t[2][2]), - float(t[2][1])))
				roof_count += 1
			continue
		if fixes.has(str(building_index)):
			var fix: Dictionary = fixes[str(building_index)]
			var fix_height:= float(fix["height_m"])
			var rings: Array = [fix["outer"]]
			rings.append_array(fix["holes"])
			for ring_index in range(rings.size()):
				var ring:= _ring_for_walls(rings[ring_index], ring_index > 0)
				var longest_edge:= _longest_edge(ring)
				for i in range(ring.size()):
					var a:= Vector2(float(ring[i][0]), - float(ring[i][1]))
					var j:= (i + 1) % ring.size()
					var b:= Vector2(float(ring[j][0]), - float(ring[j][1]))
					_quad(facade_wall, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, fix_height, b.y), Vector3(a.x, fix_height, a.y))
					if not use_profile:
						_add_facade(details, a, b, fix_height, ring_index == 0 and i == longest_edge)
					wall_count += 1
					wall_counts[wall_group] += 1
			for triangle in fix["roof_triangles"]:
				var a:= Vector3(float(triangle[0][0]), fix_height, - float(triangle[0][1]))
				var b:= Vector3(float(triangle[1][0]), fix_height, - float(triangle[1][1]))
				var c:= Vector3(float(triangle[2][0]), fix_height, - float(triangle[2][1]))
				_tri(roof, a, b, c)
				roof_count += 1
			continue

		if pitched_house:
			roof_tint = [Color("a37b69"), Color("98918a"), Color("b2917b"), Color("93999d")][seed % 4]
			for edge in silhouette["edges"]:
				var a:= Vector3(float(edge[0][0]), float(edge[0][2]), - float(edge[0][1]))
				var b:= Vector3(float(edge[1][0]), float(edge[1][2]), - float(edge[1][1]))
				_quad(facade_wall, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), b, a)
				wall_count += 1
				wall_counts[wall_group] += 1
			for t in silhouette["triangles"]:
				_tri(pitched, Vector3(float(t[0][0]), float(t[0][2]), - float(t[0][1])), Vector3(float(t[1][0]), float(t[1][2]), - float(t[1][1])), Vector3(float(t[2][0]), float(t[2][2]), - float(t[2][1])))
				pitched_count += 1
			continue
		var polygon:= PackedVector2Array()
		var ring: Array = _ring_for_walls(entry[0], false)
		var longest_edge:= _longest_edge(ring)
		for xy in ring:
			polygon.append(Vector2(float(xy[0]), - float(xy[1])))
		var h:= float(entry[1])
		for i in range(polygon.size()):
			var a:= polygon[i]
			var b:= polygon[(i + 1) % polygon.size()]
			_quad(facade_wall, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y))
			if not use_profile:
				_add_facade(details, a, b, h, i == longest_edge)
			wall_count += 1
			wall_counts[wall_group] += 1
		var indices:= Geometry2D.triangulate_polygon(polygon)
		for i in range(0, indices.size(), 3):
			var a:= polygon[indices[i]]
			var b:= polygon[indices[i + 1]]
			var c:= polygon[indices[i + 2]]
			_tri(roof, Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(c.x, h, c.y))
			roof_count += 1
	for group in range(3):
		if int(wall_counts[group]) > 0:
			var st: SurfaceTool = [wall, stucco_wall, cladding_wall][group]
			var mat: StandardMaterial3D = [walls, stucco, cladding][group]
			st.generate_tangents()
			_surface(st, mat, parent, true)
			if incremental: await get_tree().process_frame
	if roof_count > 0:
		roof.generate_tangents()
		_surface(roof, roofs, parent, false)
	if pitched_count > 0:
		pitched.generate_tangents()
		_surface(pitched, pitched_roofs, parent, false)
	_log_stream("FACADE " + key, game.active_player().global_position)
	await details.finish(parent, incremental)
	_add_infrastructure(key, parent)
	_add_map_fidelity(key, parent)
	_add_r10021_infill(key, parent)
	vegetation.populate(key, parent, game.terrain_r4)
	loaded[key] = parent

func _longest_edge(ring: Array) -> int:
	var best:= -1
	var length:= 0.0
	for i in range(ring.size()):
		var a: Array = ring[i]
		var b: Array = ring[(i + 1) % ring.size()]
		var d:= Vector2(a[0], a[1]).distance_squared_to(Vector2(b[0], b[1]))
		if d > length:
			length = d
			best = i
	return best

func _add_facade(details: RefCounted, a: Vector2, b: Vector2, h: float, entrance: bool) -> void :
	var start:= Vector3(a.x, 0, a.y)
	var end:= Vector3(b.x, 0, b.y)
	var n:= Vector3.UP.cross(end - start).normalized()
	details.add_wall(start, end, h, n, entrance)

func _road_material(texture: Texture2D, tint: Color) -> StandardMaterial3D:
	var mat:= StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func _setup_infrastructure_materials() -> void :
	var asphalt_tex: Texture2D = preload("res://assets/r10014/asphalt.png")
	var sett_tex: Texture2D = preload("res://assets/r10014/granite.png")
	var paving_tex: Texture2D = preload("res://assets/r10014/red_pavers.png")
	infrastructure_materials["road_asphalt"] = _road_material(asphalt_tex, Color(0.82, 0.83, 0.85))
	infrastructure_materials["road_sett"] = _road_material(sett_tex, Color(0.87, 0.86, 0.83))
	infrastructure_materials["road_paving"] = _road_material(paving_tex, Color(0.83, 0.82, 0.8))
	infrastructure_materials["pedestrian_asphalt"] = _road_material(asphalt_tex, Color(0.85, 0.85, 0.85))
	infrastructure_materials["pedestrian_sett"] = _road_material(sett_tex, Color(0.96, 0.94, 0.91))
	infrastructure_materials["pedestrian_paving"] = _road_material(paving_tex, Color(0.95, 0.94, 0.91))
	infrastructure_materials["walk"] = _road_material(paving_tex, Color(0.96, 0.95, 0.93))
	infrastructure_materials["estimated_walk"] = _road_material(paving_tex, Color(0.92, 0.91, 0.89))
	infrastructure_materials["curb"] = _road_material(null, Color(0.56, 0.55, 0.52))
	for kind in ["road_asphalt", "pedestrian_asphalt"]:
		var mat: StandardMaterial3D = infrastructure_materials[kind]
		mat.normal_enabled = true
		mat.normal_texture = preload("res://assets/r10014/asphalt_normal.png")
		mat.normal_scale = 0.34
	for kind in ["road_sett", "pedestrian_sett"]:
		var mat: StandardMaterial3D = infrastructure_materials[kind]
		mat.normal_enabled = true
		mat.normal_texture = preload("res://assets/r10014/granite_normal.png")
		mat.normal_scale = 0.45


func _add_infrastructure(key: String, parent: Node3D) -> void :
	var path:= INFRASTRUCTURE_DIR + key + ".json"
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for kind in data:
		if not infrastructure_materials.has(kind):
			continue
		var values: Array = data[kind]
		if values.size() < 6 or values.size() % 6 != 0:
			continue
		var height:= 0.028
		if kind == "walk" or kind == "estimated_walk":
			height = 0.075
		elif kind == "curb":
			height = 0.082
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, values.size(), 2):
			var x:= float(values[i])
			var z:= - float(values[i + 1])
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x, z) * 0.5)
			st.add_vertex(Vector3(x, game.terrain_r4.height_at(x, z) + height + 0.025, z))
		var instance:= MeshInstance3D.new()
		instance.name = "Infrastructure_" + str(kind)
		st.generate_tangents()
		instance.mesh = st.commit()
		instance.material_override = infrastructure_materials[kind]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)


func _add_map_fidelity(key: String, parent: Node3D) -> void :
	var path:= "res://assets/map_fidelity_r5/" + key + ".json"
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for kind in data:
		var values: Array = data[kind]
		if values.size() < 6 or values.size() % 6 != 0:
			continue
		var mat: Material
		var height:= 0.053
		if infrastructure_materials.has(kind):
			mat = infrastructure_materials[kind]
			if kind == "walk":
				height = 0.1
		elif kind == "zebra":
			mat = _road_material(null, Color("deded6"))
			height = 0.07
		else:
			var tint:= Color("829562")
			if kind == "wood": tint = Color("596e48")
			elif kind == "scrub": tint = Color("788b54")
			elif kind == "flowerbed": tint = Color("73634b")
			mat = _road_material(preload("res://assets/grass_handmade.jpg"), tint)
			height = 0.012
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, values.size(), 2):
			var x:= float(values[i])
			var z:= - float(values[i + 1])
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x, z) * 0.35)
			st.add_vertex(Vector3(x, game.terrain_r4.height_at(x, z) + height, z))
		var node:= MeshInstance3D.new()
		node.name = "OSM_R5_" + str(kind)
		st.generate_tangents()
		node.mesh = st.commit()
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)


func _add_r10021_infill(key: String, parent: Node3D) -> void :
	var path:= "res://assets/r10021_road_infill/" + key + ".json"
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary: return
	for kind in data:
		var values: Array = data[kind]
		if values.is_empty() or values.size() % 6 != 0: continue
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, values.size(), 2):
			var x:= float(values[i])
			var z:= - float(values[i + 1])
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x, z) * 0.35)
			st.add_vertex(Vector3(x, game.terrain_r4.height_at(x, z) + (0.115 if kind == "estimated_walk" else 0.095), z))
		st.generate_tangents()
		_surface(st, infrastructure_materials[kind], parent, false)
