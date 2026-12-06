extends RefCounted

var trunk: CylinderMesh
var crown: SphereMesh

func _init() -> void :
	trunk = CylinderMesh.new()
	trunk.height = 1.0
	trunk.top_radius = 0.32
	trunk.bottom_radius = 0.5
	trunk.radial_segments = 8
	trunk.rings = 1
	var bark:= StandardMaterial3D.new()
	bark.albedo_color = Color("665341")
	bark.roughness = 1.0
	bark.vertex_color_use_as_albedo = true
	trunk.material = bark
	crown = SphereMesh.new()
	crown.radius = 0.5
	crown.height = 1.0
	crown.radial_segments = 10
	crown.rings = 5
	var leaves:= StandardMaterial3D.new()
	leaves.albedo_texture = preload("res://assets/tree_canopy.jpg")
	leaves.vertex_color_use_as_albedo = true
	leaves.roughness = 0.98
	leaves.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	crown.material = leaves

func _batch(parent: Node3D, label: String, mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color]) -> void :
	if transforms.is_empty():
		return
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var node:= MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	parent.add_child(node)

func populate(key: String, parent: Node3D, terrain: Node) -> void :
	var path:= "res://assets/vegetation_r10002/" + key + ".json"
	if not FileAccess.file_exists(path):
		return
	var rows = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not rows is Array:
		return
	var trunks: Array[Transform3D] = []
	var trunk_colors: Array[Color] = []
	var crowns: Array[Transform3D] = []
	var crown_colors: Array[Color] = []
	var collision:= StaticBody3D.new()
	collision.name = "Tree trunk collision"
	var rng:= RandomNumberGenerator.new()
	rng.seed = hash(key)
	for row in rows:
		if not row is Array or row.size() != 7:
			continue
		var h:= float(row[2])
		var kind:= int(row[3])
		var p:= Vector3(float(row[0]), 0, - float(row[1]))
		p.y = terrain.height_at(p.x, p.z)
		var tint:= Color(rng.randf_range(0.72, 0.94), rng.randf_range(0.76, 0.96), rng.randf_range(0.6, 0.82))
		if kind == 2:
			var w:= float(row[6])
			crowns.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), p + Vector3.UP * h * 0.48))
			crown_colors.append(tint)
			continue
		var stem:= h * 0.62
		var diameter:= clampf(h * 0.044, 0.16, 0.42)
		trunks.append(Transform3D(Basis.from_scale(Vector3(diameter, stem, diameter)), p + Vector3.UP * stem * 0.5))
		trunk_colors.append(Color.WHITE)
		var shape:= CylinderShape3D.new()
		shape.radius = diameter * 0.5
		shape.height = stem
		var collider:= CollisionShape3D.new()
		collider.shape = shape
		collider.position = p + Vector3.UP * stem * 0.5
		collision.add_child(collider)

		var width:= float(row[6])
		var angle:= rng.randf_range(0, TAU)
		var direction:= Vector3(cos(angle), 0, sin(angle))
		for k in range(3):
			var offset:= direction * width * 0.16 * float(k - 1)
			var centre:= p + offset + Vector3.UP * (h * 0.7 if k != 1 else h * 0.8)
			var scale:= Vector3(width * 0.72, h * 0.4, width * 0.72)
			crowns.append(Transform3D(Basis.from_scale(scale), centre))
			crown_colors.append(tint.lightened(0.035 * float(k)))
	if collision.get_child_count() > 0:
		parent.add_child(collision)
	else:
		collision.free()
	_batch(parent, "R10002 tree trunks", trunk, trunks, trunk_colors)
	_batch(parent, "R10002 crowns and scrub", crown, crowns, crown_colors)
