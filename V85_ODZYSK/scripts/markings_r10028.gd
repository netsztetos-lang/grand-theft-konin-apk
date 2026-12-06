extends Node3D

const ROOT:= "res://assets/r10028/"
const SIZE:= 256.0
const COLORS:= {"zebra": Color.WHITE, "zebra:bicolour": Color(1, 0.5, 0.5), "ladder": Color(0.9, 0.9, 0.7), "dots": Color(0.2, 0.8, 1), "surface": Color(0.8, 0.6, 0.4), "unmarked": Color(0.55, 0.55, 0.55), "unknown": Color(0.6, 0.4, 0.9), "marked_unspecified": Color(0.9, 0.8, 0.2), "conflict": Color(1, 0.15, 0.15), "stop": Color(1, 0.1, 0.1), "give_way": Color(1, 0.5, 0.1), "turn_lane_review": Color(0.3, 1, 0.4), "lane_markings_no": Color(0.6, 0.35, 0.2)}
var game: Node3D
var keys: Dictionary = {}
var active: Dictionary = {}
var pending: Array[String] = []
var timer:= 0.0
var mat:= StandardMaterial3D.new()

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if data is Dictionary:
		for k in data.get("keys", []):
			keys[str(k)] = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	set_process(false)

func set_enabled(value: bool) -> void :
	set_process(value)
	timer = 0.0
	if not value:
		pending.clear()
		for n in active.values():
			n.queue_free()
		active.clear()

func _process(delta: float) -> void :
	if not is_instance_valid(game) or not is_instance_valid(game.car):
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
			var key:= "%d_%d" % [cx + d.x, cy + d.y]
			if keys.has(key):
				wanted[key] = true
				if not active.has(key):
					pending.append(key)
		for key in active.keys():
			if not wanted.has(key):
				active[key].queue_free()
				active.erase(key)
	if not pending.is_empty():
		_load_tile(pending.pop_front())

func _ground(x: float, north: float) -> Vector3:
	var z:= - north
	return Vector3(x, game.terrain_r4.riverbed_at(x, z) + 0.25, z)

func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Color) -> void :
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(a)
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(b)

func _load_tile(key: String) -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "tiles/" + key + ".json"))
	if not data is Dictionary:
		return
	var points: Array = data.get("points", [])
	var lines: Array = data.get("lines", [])
	if points.is_empty() and lines.is_empty():
		return
	var mesh:= ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for row in points:
		var p:= _ground(float(row[2]), float(row[3]))
		var c: Color = COLORS.get(str(row[1]), Color.MAGENTA)

		_line(mesh, p + Vector3( - 0.6, 0.15, 0), p + Vector3(0.6, 0.15, 0), c)
		_line(mesh, p + Vector3(0, 0.15, - 0.6), p + Vector3(0, 0.15, 0.6), c)
	for row in lines:
		var a:= _ground(float(row[2]), float(row[3]))
		var b:= _ground(float(row[4]), float(row[5]))
		var c: Color = COLORS.get(str(row[1]), Color.MAGENTA)
		_line(mesh, a, b, c)
	mesh.surface_end()
	var node:= MeshInstance3D.new()
	node.name = "OSM_marking_review_" + key
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	active[key] = node
