extends RefCounted

const ROOT:= "res://assets/most200_r10023/"
var replacements: Dictionary = {}

func _init() -> void :
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "buildings.json"))
	if parsed is Dictionary:
		replacements = parsed

func try_build(key: String, index: int, entry, parent: Node3D, terrain) -> bool:
	var row = replacements.get(key, {}).get(str(index), null)
	if not row is Dictionary or entry != row.get("expected_entry"):
		return false
	var model = ResourceLoader.load(ROOT + str(row["model"]))
	var collision = ResourceLoader.load(ROOT + str(row["collision"]))
	if not model is PackedScene or not collision is PackedScene:
		return false
	var visible_model = model.instantiate()
	var collision_model = collision.instantiate()
	if not visible_model is Node3D or not collision_model is Node3D:
		visible_model.free()
		collision_model.free()
		return false
	var shapes:= _make_colliders(collision_model)
	if shapes == 0:
		visible_model.free()
		collision_model.free()
		return false
	var root:= Node3D.new()
	root.name = str(row["id"])
	var p: Array = row["position"]
	root.position = Vector3(float(p[0]), terrain.height_at(float(p[0]), float(p[2])) + 0.025, float(p[2]))
	root.add_child(visible_model)
	root.add_child(collision_model)
	collision_model.visible = false
	parent.add_child(root)
	return true

func _make_colliders(node: Node) -> int:
	var count:= 0
	for child in node.get_children():
		count += _make_colliders(child)
	var mesh_instance:= node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		var shape: ConcavePolygonShape3D = mesh_instance.mesh.create_trimesh_shape()
		if shape != null:
			shape.backface_collision = true
			var body:= StaticBody3D.new()
			var collider:= CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			node.add_child(body)
			count += 1
	return count
