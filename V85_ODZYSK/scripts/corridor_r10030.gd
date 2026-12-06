extends Node3D

const ROOT:= "res://assets/r10030/"
const SIZE:= 256.0
var game: Node3D
var keys: Dictionary = {}
var active: Dictionary = {}
var pending: Array[String] = []
var cell:= Vector2i(99999, 99999)
var meshes: Dictionary = {}
var materials: Dictionary = {}

@export var enable_new_collisions:= false

func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _box_mesh(size: Vector3, mat: Material) -> BoxMesh:
	var m:= BoxMesh.new()
	m.size = size
	m.material = mat
	return m

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if not data is Dictionary:
		set_process(false)
		push_error("R10030 missing manifest")
		return
	for key in data.get("keys", []): keys[str(key)] = true
	materials["parking"] = _mat(Color(0.7, 0.71, 0.7), preload("res://assets/r10014/asphalt.png"))
	materials["grass"] = _mat(Color(0.39, 0.48, 0.25), preload("res://assets/r10014/soil.png"))
	materials["wood"] = _mat(Color(0.3, 0.39, 0.23), preload("res://assets/r10014/soil.png"))
	materials["wall"] = _mat(Color(0.68, 0.65, 0.59), preload("res://assets/r10014/plaster.png"))
	materials["roof"] = _mat(Color(0.35, 0.34, 0.31))
	var trunk:= CylinderMesh.new()
	trunk.height = 1.0
	trunk.top_radius = 0.31
	trunk.bottom_radius = 0.5
	trunk.radial_segments = 8
	trunk.material = _mat(Color("6a5340"))
	meshes["trunk"] = trunk
	var crown:= SphereMesh.new()
	crown.radius = 0.5
	crown.height = 1.0
	crown.radial_segments = 12
	crown.rings = 6
	var leaf:= _mat(Color(0.63, 0.77, 0.5), preload("res://assets/tree_canopy.jpg"))
	leaf.vertex_color_use_as_albedo = true
	crown.material = leaf
	meshes["crown"] = crown
	var metal:= _mat(Color(0.42, 0.44, 0.44))
	var pole:= CylinderMesh.new()
	pole.height = 1.0
	pole.top_radius = 0.36
	pole.bottom_radius = 0.5
	pole.radial_segments = 8
	pole.material = metal
	meshes["pole"] = pole
	meshes["arm"] = _box_mesh(Vector3.ONE, metal)
	meshes["lamp"] = _box_mesh(Vector3.ONE, _mat(Color(0.76, 0.77, 0.68)))
	meshes["bench_wood"] = _box_mesh(Vector3.ONE, _mat(Color("826347")))
	meshes["bench_metal"] = _box_mesh(Vector3.ONE, metal)
	meshes["fence"] = _box_mesh(Vector3.ONE, _mat(Color(0.32, 0.33, 0.31)))
	meshes["wall"] = _box_mesh(Vector3.ONE, materials["wall"])
	meshes["guard_rail"] = _box_mesh(Vector3.ONE, metal)
	meshes["hedge"] = _box_mesh(Vector3.ONE, _mat(Color(0.29, 0.4, 0.23), preload("res://assets/tree_canopy.jpg")))

var load_timer:= 0.0
func _process(_delta: float) -> void :
	load_timer -= _delta
	if not is_instance_valid(game) or not is_instance_valid(game.car): return
	var p: Vector3 = game.active_player().global_position
	var next:= Vector2i(floori(p.x / SIZE), floori( - p.z / SIZE))
	if next != cell:
		cell = next
		var wanted: Dictionary = {}
		pending.clear()
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var k:= "%d_%d" % [cell.x + d.x, cell.y + d.y]
			if keys.has(k):
				wanted[k] = true
				if not active.has(k): pending.append(k)
		for k in active.keys():
			if not wanted.has(k):
				var old: Node3D = active[k]
				remove_child(old)
				old.queue_free()
				active.erase(k)
	if not pending.is_empty() and load_timer <= 0.0:
		load_timer = 0.2 if OS.has_feature("mobile") else 0.05
		_load(pending.pop_front())

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, game.terrain_r4.height_at(x, z), z)

func _surface(root: Node3D, label: String, values: Array, mat: Material, roof: bool = false) -> void :
	if values.is_empty() or values.size() % 9 != 0: return
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, values.size(), 9):
		var a:= Vector3(values[i], values[i + 1], values[i + 2])
		var b:= Vector3(values[i + 3], values[i + 4], values[i + 5])
		var c:= Vector3(values[i + 6], values[i + 7], values[i + 8])
		var normal:= (c - a).cross(b - a)
		if normal.length_squared() < 1e-12: continue
		if roof and normal.y < 0:
			var swap:= b
			b = c
			c = swap
			normal = - normal
		for v in [a, b, c]:
			st.set_normal(normal.normalized())
			st.set_uv(Vector2(v.x, v.z) * 0.35 if roof else Vector2(v.x + v.z, v.y) * 0.35)
			st.add_vertex(v)
	var mesh:= st.commit()
	if mesh == null or mesh.get_surface_count() == 0: return
	var node:= MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	if roof: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func _append(batch: Dictionary, kind: String, p: Vector3, scale: Vector3, angle: float = 0.0, tint: Color = Color.WHITE) -> void :
	if not batch.has(kind): batch[kind] = []
	batch[kind].append([Transform3D(Basis(Vector3.UP, angle).scaled_local(scale), p), tint])

func _load(k: String) -> void :
	if active.has(k): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "tiles/" + k + ".json"))
	if not data is Dictionary: return
	var root:= Node3D.new()
	root.name = "Korytarz_R10030_" + k
	var surfaces: Dictionary = data.get("surfaces", {})
	for name in surfaces.keys(): _surface(root, str(name), surfaces[name], materials[name], true)
	var batch: Dictionary = {}
	var solids:= StaticBody3D.new()
	solids.name = "R10030 mapped trunk and pole collisions"
	solids.collision_layer = 1
	solids.collision_mask = 0
	for r in data.get("objects", []):
		var p:= _ground(float(r.x), float(r.z))
		var h:= float(r.height)
		var kind:= str(r.kind)
		var rng:= RandomNumberGenerator.new()
		rng.seed = hash(str(r.id))
		match kind:
			"building":
				_surface(root, "Building walls", r.walls, materials["wall"])
				_surface(root, "Building roof", r.roof, materials["roof"], true)
			"tree":
				var stem:= h * 0.65
				var diameter:= clampf(h * 0.044, 0.16, 0.5)
				_append(batch, "trunk", p + Vector3.UP * stem * 0.5, Vector3(diameter, stem, diameter))
				var width:= h * rng.randf_range(0.44, 0.67)
				var angle:= rng.randf_range(0, TAU)
				var tint:= Color(rng.randf_range(0.73, 0.94), rng.randf_range(0.78, 1.0), rng.randf_range(0.68, 0.89))
				for j in range(5):
					var a:= angle + TAU * float(j) / 4.0
					var offset:= Vector3(cos(a), 0, sin(a)) * width * 0.2 if j < 4 else Vector3.ZERO
					var c:= p + offset + Vector3.UP * h * (0.7 if j < 4 else 0.84)
					_append(batch, "crown", c, Vector3(width * 0.65, h * 0.4, width * 0.65), a, tint)
				if enable_new_collisions: _cylinder(solids, p, diameter * 0.5, stem)
			"lamp":
				_append(batch, "pole", p + Vector3.UP * h * 0.5, Vector3(0.14, h, 0.14))

				_append(batch, "lamp", p + Vector3.UP * h, Vector3(0.25, 0.15, 0.4))
				if enable_new_collisions: _cylinder(solids, p, 0.07, h)
			"bench":

				_append(batch, "bench_wood", p + Vector3.UP * 0.45, Vector3(1.6, 0.09, 0.43))
				_append(batch, "bench_wood", p + Vector3(0, 0.76, 0.19), Vector3(1.6, 0.29, 0.07))
				for x in [ - 0.61, 0.61]: _append(batch, "bench_metal", p + Vector3(x, 0.23, 0), Vector3(0.08, 0.46, 0.38))
			"fence", "wall", "guard_rail", "hedge":
				var a:= _ground(float(r.a[0]), float(r.a[1]))
				var b:= _ground(float(r.b[0]), float(r.b[1]))
				var direction:= b - a
				var length:= Vector2(direction.x, direction.z).length()
				if length < 0.1: continue
				var angle:= atan2( - direction.z, direction.x)
				var mid:= (a + b) * 0.5
				if kind == "fence":
					for level in [0.2, 0.88]: _append(batch, kind, mid + Vector3.UP * h * level, Vector3(length, 0.045, 0.045), angle)
					var segments:= maxi(1, ceili(length / 2.0))
					for j in range(segments + 1):
						var pt:= a.lerp(b, float(j) / float(segments))
						_append(batch, kind, pt + Vector3.UP * h * 0.5, Vector3(0.055, h, 0.055))
				else:
					var width:= 0.55 if kind == "hedge" else (0.12 if kind == "guard_rail" else 0.22)
					var bh:= 0.22 if kind == "guard_rail" else h
					_append(batch, kind, mid + Vector3.UP * (h if kind == "guard_rail" else h * 0.5), Vector3(length, bh, width), angle)
	for kind in batch.keys():
		var mm:= MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[kind]
		var rows: Array = batch[kind]
		mm.instance_count = rows.size()
		for i in range(rows.size()):
			mm.set_instance_transform(i, rows[i][0])
			mm.set_instance_color(i, rows[i][1])
		var inst:= MultiMeshInstance3D.new()
		inst.name = str(kind)
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inst)
	if solids.get_child_count() > 0: root.add_child(solids)
	else: solids.free()
	add_child(root)
	active[k] = root

func _cylinder(body: StaticBody3D, p: Vector3, r: float, h: float) -> void :
	var shape:= CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	var n:= CollisionShape3D.new()
	n.shape = shape
	n.position = p + Vector3.UP * h * 0.5
	body.add_child(n)
