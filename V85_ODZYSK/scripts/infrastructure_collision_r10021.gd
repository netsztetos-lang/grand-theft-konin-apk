extends RefCounted

static func body_for(parent: Node3D, label: String) -> StaticBody3D:
	var body:= StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	return body

static func add_box(body: StaticBody3D, pose: Transform3D, size: Vector3) -> void :
	if minf(size.x, minf(size.y, size.z)) <= 0.001:
		return
	var shape:= BoxShape3D.new()
	shape.size = size
	var node:= CollisionShape3D.new()
	node.shape = shape
	node.transform = pose
	body.add_child(node)

static func primitive_batch(parent: Node3D, mesh: Mesh, transforms: Array, label: String) -> void :
	if transforms.is_empty(): return
	var body:= body_for(parent, label)
	for item in transforms:
		var pose: Transform3D = item
		var scale:= pose.basis.get_scale().abs()
		var clean:= Transform3D(pose.basis.orthonormalized(), pose.origin)
		if mesh is CylinderMesh:
			var shape:= CylinderShape3D.new()
			shape.radius = maxf(mesh.top_radius, mesh.bottom_radius) * maxf(scale.x, scale.z)
			shape.height = mesh.height * scale.y
			var collider:= CollisionShape3D.new()
			collider.shape = shape
			collider.transform = clean
			body.add_child(collider)
		elif mesh is BoxMesh:
			add_box(body, clean, mesh.size * scale)

static func central(parent: Node3D) -> void :
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10021_static_colliders.json"))
	if not rows is Array: return
	var body:= body_for(parent, "R10021 central infrastructure")
	for row in rows:
		var p: Array = row.center
		var s: Array = row.size
		add_box(body, Transform3D(Basis.IDENTITY, Vector3(p[0], p[1], p[2])), Vector3(s[0], s[1], s[2]))
