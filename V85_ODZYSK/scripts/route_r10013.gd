extends Node3D

const FILE:= "res://assets/route_r10013.json"
var data: Dictionary
var batches: Dictionary = {}
var mats: Dictionary = {}
var street_collision: StaticBody3D

func _ready() -> void :
	data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_build()

func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _surface(st: SurfaceTool, label: String, mat: Material, collision: bool = false) -> void :
	if mat is BaseMaterial3D and mat.normal_enabled:
		st.generate_tangents()
	var mesh:= st.commit()
	var n:= MeshInstance3D.new()
	n.name = label
	n.mesh = mesh
	n.material_override = mat
	add_child(n)
	if not collision: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if collision: n.create_trimesh_collision()

func _point(p: Array, height: float) -> Vector3:
	return Vector3(float(p[0]), height, - float(p[1]))

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void :
	var n:= (c - a).cross(b - a).normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x, p.z) * 0.38)
		st.add_vertex(p)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void :
	_tri(st, a, b, c)
	_tri(st, a, c, d)

func _strip(st: SurfaceTool, a: Vector3, b: Vector3, left: float, right: float, y: float) -> void :
	var side:= Vector3.RIGHT
	a.y = y
	b.y = y
	_quad(st, a + side * left, b + side * left, b + side * right, a + side * right)

func _add_road_transition(terrain: Node3D, edge: Vector3, direction: float) -> void :


	var near_left:= edge - Vector3.RIGHT * 4.0
	var near_right:= edge + Vector3.RIGHT * 4.0


	var ramp_length:= 8.0 if direction < 0.0 else 2.0
	var taper:= 0.4 if direction < 0.0 else 0.0
	var far_left:= near_left + Vector3(taper, 0, direction * ramp_length)
	var far_right:= near_right + Vector3( - taper, 0, direction * ramp_length)
	far_left.y = terrain.riverbed_at(far_left.x, far_left.z)
	far_right.y = terrain.riverbed_at(far_right.x, far_right.z)
	var surface:= SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if direction > 0.0:
		_quad(surface, far_left, near_left, near_right, far_right)
	else:
		_quad(surface, near_left, far_left, far_right, near_right)
	var body:= StaticBody3D.new()
	body.name = "Przejście jezdni na most"
	var collision:= CollisionShape3D.new()
	collision.shape = surface.commit().create_trimesh_shape()
	body.add_child(collision)
	add_child(body)

func _solid_street_part(center: Vector3, size: Vector3) -> void :
	var helper = preload("res://scripts/infrastructure_collision_r10021.gd")
	if street_collision == null:
		street_collision = helper.body_for(self, "R10021 słupy i słupki mostu")
	helper.add_box(street_collision, Transform3D(Basis.IDENTITY, center), size)

func _box(kind: String, center: Vector3, size: Vector3, angle: float = 0.0) -> void :
	if not batches.has(kind): batches[kind] = []
	batches[kind].append(Transform3D(Basis(Vector3.UP, angle).scaled_local(size), center))

func _beam(kind: String, a: Vector3, b: Vector3, width: float, height: float) -> void :
	var d:= b - a
	var basis:= Basis.looking_at(d.normalized(), Vector3.UP).scaled_local(Vector3(width, height, d.length()))
	if not batches.has(kind): batches[kind] = []
	batches[kind].append(Transform3D(basis, (a + b) * 0.5))

func _flush() -> void :
	for kind in batches:
		var primitive: Mesh
		if kind == "grass":
			primitive = _grass_mesh()
		elif kind == "ball":
			var sphere:= SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 8
			sphere.rings = 4
			primitive = sphere
		else:
			var box:= BoxMesh.new()
			box.size = Vector3.ONE
			primitive = box
		if primitive is PrimitiveMesh:
			primitive.material = mats[kind]
		else:
			primitive.surface_set_material(0, mats[kind])
		var mm:= MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = primitive
		mm.instance_count = batches[kind].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i, batches[kind][i])
		var inst:= MultiMeshInstance3D.new()
		inst.name = "Most_" + kind
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(inst)

func _grass_mesh() -> ArrayMesh:
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(7):
		var angle:= float(j) * 2.39996
		var right:= Vector3(cos(angle), 0, sin(angle))
		var base:= Vector3(cos(angle) * 0.21, - 0.5, sin(angle) * 0.21)
		var tip:= base + Vector3(cos(angle) * 0.24, 0.78 + float(j % 3) * 0.1, sin(angle) * 0.24)
		for point in [base - right * 0.055, base + right * 0.055, tip]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.57, 0.65, 0.38) if point.y < 0.0 else Color(0.87, 0.9, 0.6))
			st.add_vertex(point)
	return st.commit()

func _paving(c: Color, tex: Texture2D, normal: Texture2D) -> StandardMaterial3D:
	var m:= _mat(c, tex)
	m.normal_enabled = true
	m.normal_texture = normal
	m.normal_scale = 0.65
	return m

func _build() -> void :
	mats = {"gold": _mat(Color("d8b36b")), "black": _mat(Color("30332f")), "ball": _mat(Color("d8b36b")), "orange": _mat(Color("be843c")), "concrete": _mat(Color(0.98, 0.98, 0.98), preload("res://assets/r10014/concrete.png")), "glass": _mat(Color("d9d4b8")), "grass": _mat(Color("677d3e"))}
	mats["grass"].vertex_color_use_as_albedo = true
	mats["grass"].albedo_color = Color(0.72, 0.8, 0.52)
	var water:= SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vs: Array = data.water_triangles
	for i in range(0, vs.size(), 3):
		var a:= _point(vs[i], data.water_height)
		var b:= _point(vs[i + 1], data.water_height)
		var c:= _point(vs[i + 2], data.water_height)
		if (c - a).cross(b - a).y < 0.0: _tri(water, a, c, b)
		else: _tri(water, a, b, c)
	var water_mat:= ShaderMaterial.new()
	water_mat.shader = preload("res://scripts/river_r10014.gdshader")
	_surface(water, "Warta - przybliżony obrys", water_mat)
	var road:= SurfaceTool.new()
	var walk:= SurfaceTool.new()
	var deck:= SurfaceTool.new()
	var fascia:= SurfaceTool.new()
	for st in [road, walk, deck, fascia]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = data.deck
	var game = get_parent().get_parent()
	var terrain = game.terrain_r4
	var guard:= StaticBody3D.new()
	guard.name = "Kolizja zewnętrznych balustrad mostu"
	add_child(guard)
	for i in range(pts.size() - 1):
		var a:= _point(pts[i], 0.045)
		var b:= _point(pts[i + 1], 0.045)
		var v:= (b - a).normalized()
		var side:= Vector3.RIGHT
		_strip(road, a, b, -4.0, 4.0, 0.045)

		_strip(walk, a, b, -5.6, -4.0, 0.1)
		_strip(walk, a, b, 4.0, 5.6, 0.1)
		_strip(deck, a, b, -5.6, 5.6, - 0.65)
		for sign_side in [-1.0, 1.0]:
			var outer_a:= a + side * 5.6 * float(sign_side)
			var outer_b:= b + side * 5.6 * float(sign_side)
			_quad(fascia, outer_a + Vector3(0, 0.055, 0), outer_b + Vector3(0, 0.055, 0), outer_b - Vector3(0, 0.695, 0), outer_a - Vector3(0, 0.695, 0))
			var curb_a:= a + side * 4.0 * float(sign_side)
			var curb_b:= b + side * 4.0 * float(sign_side)
			_quad(fascia, curb_a, curb_b, curb_b + Vector3(0, 0.055, 0), curb_a + Vector3(0, 0.055, 0))
			var edge_a: Vector3 = a + side * 5.52 * float(sign_side)
			var edge_b: Vector3 = b + side * 5.52 * float(sign_side)
			_beam("orange", edge_a - Vector3(0, 0.27, 0), edge_b - Vector3(0, 0.27, 0), 0.24, 0.6)
			_beam("black", edge_a + Vector3(0, 0.96, 0), edge_b + Vector3(0, 0.96, 0), 0.09, 0.075)
			_beam("black", edge_a + Vector3(0, 0.25, 0), edge_b + Vector3(0, 0.25, 0), 0.055, 0.055)
			var barrier_shape:= BoxShape3D.new()
			barrier_shape.size = Vector3(0.2, 1.1, a.distance_to(b) + 0.03)
			var barrier:= CollisionShape3D.new()
			barrier.shape = barrier_shape
			barrier.transform = Transform3D(Basis.looking_at(v, Vector3.UP), (edge_a + edge_b) * 0.5 + Vector3(0, 0.52, 0))
			guard.add_child(barrier)

			if i % 2 == 0:
				_box("gold", edge_a + Vector3(0, 0.52, 0), Vector3(0.34, 1.04, 0.34))
				_box("gold", edge_a + Vector3(0, 1.08, 0), Vector3(0.43, 0.11, 0.43))
				_box("ball", edge_a + Vector3(0, 1.23, 0), Vector3(0.23, 0.23, 0.23))
			for j in range(1, 8):
				if j == 4 and i % 2 == 1: continue
				_box("black", edge_a.lerp(edge_b, float(j) / 8.0) + Vector3(0, 0.59, 0), Vector3(0.045, 0.76, 0.045))
			if i % 2 == 0:
				var p: Vector3 = a + side * 4.12 * float(sign_side)
				_box("black", p + Vector3(0, 0.37, 0), Vector3(0.12, 0.62, 0.12))
				_solid_street_part(p + Vector3(0, 0.37, 0), Vector3(0.12, 0.62, 0.12))
				_box("black", p + Vector3(0, 0.72, 0), Vector3(0.19, 0.12, 0.19))

		if i in [3, 16, 29, 42]:
			var p:= a + side * (-5.16 if i % 2 else 5.16)
			_box("black", p + Vector3(0, 2.25, 0), Vector3(0.13, 4.5, 0.13))
			_solid_street_part(p + Vector3(0, 2.25, 0), Vector3(0.13, 4.5, 0.13))
			_solid_street_part(p + Vector3(0, 0.32, 0), Vector3(0.32, 0.55, 0.32))
			_box("black", p + Vector3(0, 0.32, 0), Vector3(0.32, 0.55, 0.32))
			_box("glass", p + Vector3(0, 4.55, 0), Vector3(0.32, 0.42, 0.32))
			_box("black", p + Vector3(0, 4.84, 0), Vector3(0.43, 0.12, 0.43))

		if i in [9, 22, 35]:
			var h:= - 0.65 - float(terrain.riverbed_at(a.x, a.z))
			_box("concrete", a + Vector3(0, - 0.65 - h * 0.5, 0), Vector3(9.7, maxf(h, 0.3), 1.6), atan2(v.x, v.z))
	_add_road_transition(terrain, _point(pts.front(), 0.045), 1.0)
	_add_road_transition(terrain, _point(pts.back(), 0.045), -1.0)
	_surface(road, "Most Toruński - bruk", _paving(Color(0.94, 0.94, 0.91), preload("res://assets/r10014/granite.png"), preload("res://assets/r10014/granite_normal.png")), true)
	_surface(walk, "Most Toruński - czerwone chodniki", _paving(Color(0.96, 0.72, 0.68), preload("res://assets/r10014/red_pavers.png"), preload("res://assets/r10014/red_pavers_normal.png")), true)
	_surface(deck, "Most Toruński - spód płyty", mats.concrete)
	_surface(fascia, "Most Toruński - krawężniki i boki płyty", mats.concrete)

	for t in data.tufts:
		var p:= Vector3(float(t[0]), terrain.height_at(float(t[0]), - float(t[1])), - float(t[1]))
		var h:= float(t[2])
		var angle:= float(t[3])
		_box("grass", p + Vector3(0, h * 0.5 - 0.025, 0), Vector3(0.65, h, 0.65), angle)
	_flush()
