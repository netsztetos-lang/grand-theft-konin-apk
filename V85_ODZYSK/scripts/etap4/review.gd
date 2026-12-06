extends Node3D

const Models = preload("res://scripts/etap4/models.gd")
var game: Node3D
var models:= Models.new()
var preview: Node3D
func show_tile(key: String, kind_filter: String = "", page: int = 0) -> void :
	if not is_instance_valid(game) or not is_instance_valid(game.terrain_r4): return
	if is_instance_valid(preview): preview.queue_free()
	preview = Node3D.new()
	add_child(preview)
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/etap4_infrastructure/" + key + ".json"))
	if not raw is Array: return
	var rows: Array = raw.filter( func(r): return kind_filter.is_empty() or str(r.kind) == kind_filter)
	var offset:= maxi(0, page) * 40
	for i in range(offset, mini(offset + 40, rows.size())):
		var r: Dictionary = rows[i]
		var x:= float(r.en[0])
		var z:= - float(r.en[1])
		var y: float = game.terrain_r4.height_at(x, z)
		var node: Node3D = models.make(str(r.kind), float(r.get("length_m", 2.0)), float(r.get("width_m", 0.15)), false)
		node.position = Vector3(x, y + 0.05, z)
		node.rotation.y = deg_to_rad(float(r.yaw_deg))
		preview.add_child(node)
		var label:= Label3D.new()
		label.text = str(r.osm_id) + " / REVIEW"
		label.position = Vector3(0, 2.0, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 28
		label.pixel_size = 0.008
		node.add_child(label)
