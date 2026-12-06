extends Node3D


const ROOT:= "res://assets/r10027/"
const SIZE:= 256.0
var game: Node3D
var enabled:= false
var keys: Dictionary = {}
var active: Dictionary = {}
var pending: Array[String] = []
var timer:= 0.0
var materials: Dictionary = {}

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if data is Dictionary:
		for k in data.get("keys", []):
			keys[str(k)] = true
	set_process(false)

func set_enabled(value: bool) -> void :
	enabled = value
	set_process(value)
	timer = 0.0
	if not value:
		pending.clear()
		for node in active.values():
			node.queue_free()
		active.clear()

func _process(delta: float) -> void :
	if not enabled or not is_instance_valid(game) or not is_instance_valid(game.car):
		return
	timer -= delta
	if timer <= 0.0:
		timer = 0.35
		var p: Vector3 = game.active_player().global_position
		var cx:= floori(p.x / SIZE)
		var cy:= floori( - p.z / SIZE)
		var wanted: Dictionary = {}
		pending.clear()
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var k:= "%d_%d" % [cx + d.x, cy + d.y]
			if keys.has(k):
				wanted[k] = true
				if not active.has(k):
					pending.append(k)
		for k in active.keys():
			if not wanted.has(k):
				active[k].queue_free()
				active.erase(k)
	if not pending.is_empty():
		_load_tile(pending.pop_front())

func _material(surface: String) -> StandardMaterial3D:
	if materials.has(surface):
		return materials[surface]
	var mat:= StandardMaterial3D.new()
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	match surface:
		"asphalt":
			mat.albedo_texture = preload("res://assets/r10014/asphalt.png")
		"concrete", "concrete:plates":
			mat.albedo_texture = preload("res://assets/r10014/concrete.png")
		"paving_stones":
			mat.albedo_texture = preload("res://assets/r10027/pavers_neutral.png")
		"sett", "cobblestone":
			mat.albedo_texture = preload("res://assets/r10014/granite.png")
		"ground", "dirt", "earth":
			mat.albedo_texture = preload("res://assets/r10014/soil.png")
		"gravel", "fine_gravel", "compacted":
			mat.albedo_color = Color(0.5, 0.46, 0.39)
		"paved", "unpaved":
			mat.albedo_color = Color(0.6, 0.5, 0.75)
		_:
			mat.albedo_color = Color(0.15, 0.65, 0.78)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materials[surface] = mat
	return mat

func _load_tile(key: String) -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "tiles/" + key + ".json"))
	if not data is Dictionary:
		return
	var tile:= Node3D.new()
	tile.name = "OSM_surface_review_" + key
	for group in data.keys():
		var vertices: Array = data[group]
		if vertices.is_empty() or vertices.size() % 6 != 0:
			continue
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, vertices.size(), 2):
			var x:= float(vertices[i])
			var z:= - float(vertices[i + 1])
			var y: float = game.terrain_r4.riverbed_at(x, z) + 0.11
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x, z) * 0.5)
			st.add_vertex(Vector3(x, y, z))
		var node:= MeshInstance3D.new()
		node.mesh = st.commit()
		var surface: String = str(group).get_slice("|", 1)
		node.material_override = _material(surface)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(node)
	add_child(tile)
	active[key] = tile
