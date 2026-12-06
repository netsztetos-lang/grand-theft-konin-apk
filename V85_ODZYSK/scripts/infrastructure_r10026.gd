extends Node3D

const ROOT:= "res://assets/r10026/"
const SIZE:= 256.0
const COLORS:= {"lamp": Color(1.0, 0.76, 0.15), "signal": Color(1.0, 0.16, 0.12), "crossing": Color(0.2, 0.8, 1.0), "traffic_sign_or_rule": Color(1.0, 0.46, 0.74), "public_transport": Color(0.65, 0.5, 1.0), "shelter": Color(0.65, 0.5, 1.0), "bench": Color(0.84, 0.6, 0.35), "waste": Color(0.64, 0.7, 0.76), "barrier": Color(0.8, 0.62, 0.56), "kerb": Color(0.95, 0.9, 0.75), "traffic_calming": Color(1.0, 0.54, 0.25), "greenery": Color(0.2, 0.85, 0.42), "railway": Color(0.8, 0.8, 0.8), "hydrant": Color(0.95, 0.3, 0.3), "power": Color(0.63, 0.53, 0.74), "street_furniture": Color(0.7, 0.82, 0.86), "entrance": Color(0.62, 0.85, 0.9), "pedestrian_cycle": Color(0.25, 0.65, 0.72), "explicit_defect_tag": Color(1.0, 0.05, 0.05)}
var game: Node3D
var enabled:= false
var keys: Dictionary = {}
var active: Dictionary = {}
var pending: Array[String] = []
var timer:= 0.0
var mat:= StandardMaterial3D.new()

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if data is Dictionary:
		for key in data.get("keys", []):
			keys[str(key)] = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	set_process(false)

func set_enabled(value: bool) -> void :
	enabled = value
	set_process(value)
	timer = 0.0
	if not value:
		pending.clear()
		for n in active.values():
			n.queue_free()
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
		var key: String = pending.pop_front()
		_load_tile(key)

func _ground(x: float, north: float) -> Vector3:
	var z:= - north
	return Vector3(x, game.terrain_r4.riverbed_at(x, z) + 0.16, z)

func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Color) -> void :
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(a)
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(b)

func _load_tile(key: String) -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "tiles/" + key + ".json"))
	if not data is Dictionary:
		return
	var points: Array = data.get("points", []).filter( func(row): return str(row[1]) != "crossing")
	var lines: Array = data.get("lines", []).filter( func(row): return str(row[1]) != "crossing")
	if points.is_empty() and lines.is_empty():
		return
	var mesh:= ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for row in points:
		var p:= _ground(float(row[2]), float(row[3]))
		var color: Color = COLORS.get(str(row[1]), Color.WHITE)

		_line(mesh, p, p + Vector3.UP * 2.0, color)
		_line(mesh, p + Vector3( - 0.25, 0.25, 0), p + Vector3(0.25, 0.25, 0), color)
		_line(mesh, p + Vector3(0, 0.25, - 0.25), p + Vector3(0, 0.25, 0.25), color)
	for row in lines:
		var a:= _ground(float(row[2]), float(row[3]))
		var b:= _ground(float(row[4]), float(row[5]))
		var color: Color = COLORS.get(str(row[1]), Color.WHITE)
		_line(mesh, a, b, color)
	mesh.surface_end()
	var node:= MeshInstance3D.new()
	node.name = "OSM_infra_markers_" + key
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	active[key] = node
