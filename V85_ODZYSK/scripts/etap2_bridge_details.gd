extends Node3D

@export var bridge_id: String = "172143427_0"
@export var candidate_deck: bool = false
@export var test_collision: bool = false

var isolated_test_context: bool = false
@export var show_support_previews: bool = false
@export_range(0.0, 5.0, 0.1) var end_clearance_m: float = 1.5
@export var enable_rail_collision_in_preview: bool = true
var body: StaticBody3D
var batches: Dictionary = {}
var mats: Dictionary = {}
func _ready() -> void :
	var records = JSON.parse_string(FileAccess.get_file_as_string("res://assets/etap2/bridges.json"))
	if not records is Array: return
	for r in records:
		if str(r.id) != bridge_id: continue
		if bool(r.get("preview_blocked", false)):
			push_warning("ETAP2: invalid cross-section; bridge preview blocked: " + bridge_id)
			return
		if not candidate_deck and r.mode != "details_existing_prototype": return

		if test_collision and ( not candidate_deck or not isolated_test_context):
			push_warning("ETAP2: collision requires explicit isolated test context; ignoring test_collision")
			test_collision = false
		_build(r)
		return
func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
func _box(kind: String, p: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY, solid: bool = false) -> void :
	if kind != "collision":
		if not batches.has(kind): batches[kind] = []
		batches[kind].append(Transform3D(basis.scaled_local(size), p))
	if solid and body != null:
		var shape:= BoxShape3D.new()
		shape.size = size
		var c:= CollisionShape3D.new()
		c.shape = shape
		c.transform = Transform3D(basis, p)
		body.add_child(c)
func _beam(kind: String, a: Vector3, b: Vector3, w: float, hh: float, solid: bool = false) -> void :
	var d:= b - a
	if d.length() < 0.01: return
	_box(kind, (a + b) * 0.5, Vector3(w, hh, d.length() + 0.015), Basis.looking_at(d.normalized(), Vector3.UP), solid)
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void :
	for tri in [[a, b, c], [a, c, d]]:
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		if n.y < 0.0:
			var tmp: Vector3 = tri[1]
			tri[1] = tri[2]
			tri[2] = tmp
			n = - n
		for v in tri:
			st.set_normal(n)
			st.set_uv(Vector2(v.x, v.z) * 0.35)
			st.add_vertex(v)
func _build(r: Dictionary) -> void :
	if candidate_deck and test_collision:
		body = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
	for key in ["steel", "concrete", "reflector", "deck", "fascia", "joint"]:
		var m:= StandardMaterial3D.new()
		m.albedo_color = {"steel": Color(0.37, 0.41, 0.42), "concrete": Color(0.48, 0.46, 0.42), "reflector": Color(0.83, 0.78, 0.62), "deck": Color(0.23, 0.24, 0.25), "fascia": Color(0.29, 0.3, 0.29), "joint": Color(0.12, 0.13, 0.14)}[key]
		m.roughness = 0.9 if key != "steel" else 0.55
		m.metallic = 0.5 if key == "steel" else 0.0
		mats[key] = m
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples: Array = r.samples
	var last_post:= -100.0
	var last_pier:= -100.0
	var length_m:= float(r.length_m)
	var clearance_end:= minf(end_clearance_m, length_m * 0.2)
	for i in range(samples.size() - 1):
		var a: Dictionary = samples[i]
		var b: Dictionary = samples[i + 1]
		var ca:= _v(a.center)
		var cb:= _v(b.center)
		var la:= _v(a.left)
		var lb:= _v(b.left)
		var ra:= _v(a.right)
		var rb:= _v(b.right)
		if candidate_deck: _quad(st, la, lb, rb, ra)

		for side in [-1, 1]:
			var e1:= la if side == -1 else ra
			var e2:= lb if side == -1 else rb
			_beam("fascia", e1 - Vector3.UP * 0.24, e2 - Vector3.UP * 0.24, 0.18, 0.38)

			var segment_start:= float(a.s)
			var segment_end:= float(b.s)
			var begin:= maxf(segment_start, clearance_end)
			var finish:= minf(segment_end, length_m - clearance_end)
			if finish - begin < 0.03: continue
			var f0: float = (begin - segment_start) / (segment_end - segment_start)
			var f1: float = (finish - segment_start) / (segment_end - segment_start)
			var edge0:= e1.lerp(e2, f0)
			var edge1:= e1.lerp(e2, f1)
			var outward: Vector3 = (edge0 - ca.lerp(cb, f0)).slide(Vector3.UP).normalized()
			edge0 += outward * 0.16
			edge1 += outward * 0.16
			_beam("concrete", edge0 - Vector3.UP * 0.08, edge1 - Vector3.UP * 0.08, 0.26, 0.23)
			_beam("steel", edge0 + Vector3.UP * 0.95, edge1 + Vector3.UP * 0.95, 0.1, 0.13)
			_beam("steel", edge0 + Vector3.UP * 0.48, edge1 + Vector3.UP * 0.48, 0.08, 0.14)
			if begin - last_post >= 2.8:
				_box("steel", edge0 + Vector3.UP * 0.49, Vector3(0.12, 0.98, 0.12))
				_box("reflector", edge0 - outward * 0.07 + Vector3.UP * 0.83, Vector3(0.12, 0.1, 0.12))
			if body != null and enable_rail_collision_in_preview:
				_beam("collision", edge0 + Vector3.UP * 0.48, edge1 + Vector3.UP * 0.48, 0.16, 0.96, true)
		if maxf(float(a.s), clearance_end) - last_post >= 2.8 and float(b.s) > clearance_end and float(a.s) < length_m - clearance_end:
			last_post = maxf(float(a.s), clearance_end)

		var clearance:= ca.y - float(a.ground_y) - 0.42
		if show_support_previews and float(a.s) > 5.0 and length_m - float(a.s) > 5.0 and clearance > 0.35 and float(a.s) - last_pier > 18.0:
			var dir: Vector3 = (cb - ca).slide(Vector3.UP).normalized()
			if dir.length_squared() > 0.5:
				_box("concrete", Vector3(ca.x, float(a.ground_y) + clearance * 0.5, ca.z), Vector3(maxf(0.65, float(r.width_m) * 0.58), clearance, 1.15), Basis.looking_at(dir, Vector3.UP))
				_beam("concrete", la - Vector3.UP * 0.4, ra - Vector3.UP * 0.4, 0.65, 0.27)
				last_pier = float(a.s)

		if candidate_deck and i in [1, samples.size() - 3]:
			_beam("joint", la + Vector3.UP * 0.007, ra + Vector3.UP * 0.007, 0.055, 0.01)
	if candidate_deck:
		var deck:= st.commit()
		if deck != null:
			var n:= MeshInstance3D.new()
			n.mesh = deck
			n.material_override = mats.deck
			add_child(n)
			if body != null:
				var c:= CollisionShape3D.new()
				c.shape = deck.create_trimesh_shape()
				body.add_child(c)
	for kind in batches:
		var primitive:= BoxMesh.new()
		primitive.size = Vector3.ONE
		primitive.material = mats[kind]
		var mm:= MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = primitive
		mm.instance_count = batches[kind].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i, batches[kind][i])
		var n:= MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(n)
