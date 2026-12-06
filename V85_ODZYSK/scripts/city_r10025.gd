extends Node3D


const ROOT:= "res://assets/r10025/"
const SIZE:= 256.0
var game: Node3D
var map_keys: Dictionary = {}
var preview_keys: Dictionary = {}
var cached: Dictionary = {}
var visible_tiles: Dictionary = {}
var pending: Array[String] = []
var enabled:= false
var bounds: Array = []
var timer:= 0.0
var material:= StandardMaterial3D.new()
var infra_r10026: Node3D
var surfaces_r10027: Node3D
var markings_r10028: Node3D
const MarkingsR10028 = preload("res://scripts/markings_r10028.gd")
const SurfacesR10027 = preload("res://scripts/surfaces_r10027.gd")
const InfraR10026 = preload("res://scripts/infrastructure_r10026.gd")

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if not data is Dictionary:
		return
	for key in data.get("map_keys", []):
		map_keys[str(key)] = true
	for key in data.get("preview_keys", []):
		preview_keys[str(key)] = true
	bounds = data.get("bounds_east_north", [])
	material.albedo_texture = preload("res://assets/r10014/asphalt.png")
	material.albedo_color = Color(0.83, 0.83, 0.83)
	material.roughness = 0.96
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	infra_r10026 = InfraR10026.new()
	infra_r10026.game = game
	add_child(infra_r10026)
	surfaces_r10027 = SurfacesR10027.new()
	surfaces_r10027.game = game
	add_child(surfaces_r10027)
	markings_r10028 = MarkingsR10028.new()
	markings_r10028.game = game
	add_child(markings_r10028)

	set_process(false)

func nearby(p: Vector3, radius: float) -> Array:
	var out: Array = []
	var needed: Dictionary = {}
	var keep_radius:= 320.0
	var seen: Dictionary = {}
	for x in range(floori((p.x - radius) / SIZE), floori((p.x + radius) / SIZE) + 1):
		for y in range(floori(( - p.z - radius) / SIZE), floori(( - p.z + radius) / SIZE) + 1):
			var key:= "%d_%d" % [x, y]
			if not map_keys.has(key):
				continue
			needed[key] = true
			if not cached.has(key):
				var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "map_tiles/" + key + ".json"))
				cached[key] = data if data is Array else []
			for road in cached[key]:
				var id = road.get("id", -1)
				if not seen.has(id):
					seen[id] = true
					out.append(road)
	for key in cached.keys():
		var cell: PackedStringArray = str(key).split("_")
		if cell.size() == 2:
			var center:= Vector2((float(cell[0]) + 0.5) * SIZE, (float(cell[1]) + 0.5) * SIZE)
			if absf(center.x - p.x) > keep_radius + SIZE or absf(center.y + p.z) > keep_radius + SIZE:
				cached.erase(key)
	return out

func toggle_preview() -> void :
	enabled = not enabled
	if is_instance_valid(markings_r10028):
		markings_r10028.set_enabled(enabled)
	if is_instance_valid(surfaces_r10027):
		surfaces_r10027.set_enabled(false)
	if is_instance_valid(infra_r10026):
		infra_r10026.set_enabled(enabled)
	if not enabled:
		for node in visible_tiles.values():
			node.queue_free()
		visible_tiles.clear()
		pending.clear()
	timer = 0.0

func _process(delta: float) -> void :
	if not enabled or not is_instance_valid(game) or game.car == null:
		return
	timer -= delta
	if timer <= 0.0:
		timer = 0.25
		var p: Vector3 = game.active_player().global_position
		var cx:= floori(p.x / SIZE)
		var cy:= floori( - p.z / SIZE)
		var wanted: Dictionary = {}
		pending.clear()
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var key:= "%d_%d" % [cx + d.x, cy + d.y]
			if preview_keys.has(key):
				wanted[key] = true
				if not visible_tiles.has(key):
					pending.append(key)
		for key in visible_tiles.keys():
			if not wanted.has(key):
				visible_tiles[key].queue_free()
				visible_tiles.erase(key)
	if not pending.is_empty():
		var key: String = pending.pop_front()
		_load_tile(key)

func _load_tile(key: String) -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "preview_tiles/" + key + ".json"))
	if not data is Array or data.size() % 6 != 0 or data.is_empty():
		return
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, data.size(), 2):
		var x:= float(data[i])
		var z:= - float(data[i + 1])
		var y: float = game.terrain_r4.riverbed_at(x, z) + 0.065
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(x, z) * 0.35)
		st.add_vertex(Vector3(x, y, z))
	var node:= MeshInstance3D.new()
	node.name = "OSM_preview_" + key
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	visible_tiles[key] = node
