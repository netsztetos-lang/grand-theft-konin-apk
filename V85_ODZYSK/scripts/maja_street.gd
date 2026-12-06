extends Node3D


var walls: Array = []
var frames: Array = []
var glass: Array = []
var iron: Array = []
var masonry: Array = []
var roofs: Array = []
var pavement: Array = []
var sidewalk: Array = []
var ground_metal: Array = []
var shop_detail: Array = []
var reference_frontages:= 0

func _ready() -> void :
	_make_square()
	_make_sidewalks()
	_make_ground_details()
	_house_30()
	_house_26()
	_house_24()
	_house_15()
	_make_statue()
	_make_dormer()
	_install_ratusz_v3()
	_batch("Elewacje kamienic 3 Maja", walls, 0.95, preload("res://assets/r10014/plaster.png"), preload("res://assets/r10014/plaster_normal.png"))
	_batch("Ramy okien i drzwi kamienic", frames, 0.72)
	_batch("Szyby kamienic", glass, 0.25)
	_batch("Balustrady i okucia kamienic", iron, 0.57)
	_batch("Gzymsy i bonie kamienic", masonry, 0.88)
	_batch("Dach lukarny 3 Maja 26", roofs, 0.92, preload("res://assets/roof_tile_handmade.jpg"))
	_batch("Krawężniki 3 Maja", pavement, 0.92)
	_batch("Faktura chodników 3 Maja", sidewalk, 0.96, preload("res://assets/r10014/red_pavers.png"), preload("res://assets/r10014/granite_normal.png"))
	_batch("Kratki i pokrywy w nawierzchni", ground_metal, 0.87)
	_batch("Detale witryny 3 Maja 30", shop_detail, 0.86)

func _install_ratusz_v3() -> void :
	var city:= get_parent().get_node_or_null("RealGeometry_Konin")
	var parts: Array[Node3D] = []
	if city != null:
		for part_name in ["TownHallTowerBase", "TownHallTower", "TownHallTowerRoof", "TownHallSpire", "TownHallClock", "ClockHand long", "ClockHand short"]:
			var part:= city.find_child(part_name, true, false) as Node3D
			if part != null:
				parts.append(part)
	var use_v3:= parts.size() == 7
	var detail: Node3D
	if use_v3:
		detail = preload("res://assets/ratusz_detail_v3.glb").instantiate() as Node3D
		for part in parts:
			part.visible = false
	else:
		push_warning("ETAP 3: tower names differ; preserving existing tower and V2 facade")
		detail = preload("res://assets/ratusz_detail_v2.glb").instantiate() as Node3D
	detail.name = "Ratusz - elewacja V3" if use_v3 else "Ratusz - elewacja V2"
	add_child(detail)

func _add(dst: Array, axis: Vector3, normal: Vector3, center: Vector3, size: Vector3, color: Color) -> void :
	dst.append([Transform3D(Basis(axis * size.x, Vector3.UP * size.y, normal * size.z), center), color])

func _front(a: Vector3, b: Vector3, height: float, color: Color) -> Dictionary:
	var axis:= (b - a).normalized()
	var normal:= axis.cross(Vector3.UP).normalized()
	var length:= a.distance_to(b)
	var center:= (a + b) * 0.5

	_add(walls, axis, normal, center + normal * 0.2 + Vector3(0, height * 0.5, 0), Vector3(length, height, 0.12), color)
	_add(masonry, axis, normal, center + normal * 0.29 + Vector3(0, 0.24, 0), Vector3(length, 0.48, 0.14), Color("5e5a54"))
	for h in [3.32, height - 0.24, height - 0.05]:
		_add(masonry, axis, normal, center + normal * 0.32 + Vector3(0, h, 0), Vector3(length, 0.12, 0.23), Color("e1d9c7"))

	_add(masonry, axis, normal, center + normal * 0.38 + Vector3(0, height - 0.36, 0), Vector3(length, 0.045, 0.1), color.darkened(0.21))
	_add(masonry, axis, normal, center + normal * 0.39 + Vector3(0, height - 0.14, 0), Vector3(length, 0.055, 0.16), color.lightened(0.2))

	for u in [0.025, 0.975]:
		_add(iron, axis, normal, a.lerp(b, u) + normal * 0.38 + Vector3(0, height * 0.48, 0), Vector3(0.075, height * 0.94, 0.075), Color("74716a"))
	reference_frontages += 1
	return {"a": a, "b": b, "axis": axis, "normal": normal, "length": length}

func _point(f: Dictionary, u: float) -> Vector3:
	return f.a.lerp(f.b, clampf(u, 0.0, 1.0))

func _window(f: Dictionary, u: float, bottom: float, height: float, width: float, wood_color: Color, trim_color: Color) -> void :
	var p: Vector3 = _point(f, u)
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	var center: Vector3 = p + Vector3(0, bottom + height * 0.5, 0)
	_add(glass, a, n, center + n * 0.31, Vector3(width, height, 0.065), Color("516878"))
	for sign in [-1.0, 1.0]:
		_add(frames, a, n, center + a * sign * width * 0.5 + n * 0.36, Vector3(0.075, height + 0.12, 0.12), wood_color)
	for y in [bottom, bottom + height, bottom + height * 0.64]:
		_add(frames, a, n, p + Vector3(0, y, 0) + n * 0.36, Vector3(width + 0.1, 0.075, 0.12), wood_color)
	_add(frames, a, n, center + n * 0.37, Vector3(0.055, height, 0.12), wood_color)
	_add(masonry, a, n, p + Vector3(0, bottom - 0.05, 0) + n * 0.36, Vector3(width + 0.25, 0.11, 0.29), trim_color)
	_add(masonry, a, n, p + Vector3(0, bottom - 0.115, 0) + n * 0.45, Vector3(width + 0.2, 0.035, 0.085), trim_color.darkened(0.18))
	_add(masonry, a, n, p + Vector3(0, bottom + height + 0.07, 0) + n * 0.33, Vector3(width + 0.2, 0.12, 0.19), trim_color)

	_add(masonry, a, n, p + Vector3(0, bottom - 0.015, 0) + n * 0.48, Vector3(width + 0.21, 0.022, 0.09), trim_color.darkened(0.27))
	_add(frames, a, n, center + a * 0.1 + n * 0.44 + Vector3.UP * 0.04, Vector3(0.028, 0.115, 0.033), Color("a49b88"))
	for edge in [-1.0, 1.0]:
		_add(masonry, a, n, center + a * edge * (width * 0.5 + 0.1) + n * 0.36, Vector3(0.04, height + 0.06, 0.05), trim_color.darkened(0.15))

	_add(glass, a, n, center + a * ( - width * 0.31) + n * 0.352, Vector3(0.045, height * 0.82, 0.012), Color("9ab1bd"))

	if int(round(u * 100.0)) % 3 != 0:
		_add(glass, a, n, center + a * (width * 0.39) + n * 0.347, Vector3(width * 0.16, height * 0.85, 0.01), Color("8d9998"))
	_add(frames, a, n, center + a * ( - width * 0.5 + 0.06) + n * 0.325, Vector3(0.045, height * 0.9, 0.07), Color("342f2c"))

func _door(f: Dictionary, u: float, width: float = 1.15) -> void :
	var p: Vector3 = _point(f, u)
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	_add(frames, a, n, p + n * 0.3 + Vector3(0, 1.3, 0), Vector3(width, 2.6, 0.08), Color("493a30"))
	for sign in [-1.0, 1.0]:
		_add(frames, a, n, p + a * sign * (width * 0.5 - 0.05) + n * 0.37 + Vector3(0, 1.3, 0), Vector3(0.07, 2.6, 0.12), Color("cabca4"))
	for h in [0.4, 1.25, 2.25]:
		_add(frames, a, n, p + n * 0.37 + Vector3(0, h, 0), Vector3(width * 0.78, 0.05, 0.08), Color("9a826a"))
	_add(iron, a, n, p + a * (width * 0.3) + n * 0.4 + Vector3(0, 1.05, 0), Vector3(0.06, 0.1, 0.05), Color("c7aa67"))
	_add(frames, a, n, p + n * 0.38 + Vector3(0, 0.35, 0), Vector3(width * 0.8, 0.13, 0.035), Color("75604a"))
	_add(frames, a, n, p + n * 0.38 + Vector3(0, 2.52, 0), Vector3(width * 0.9, 0.045, 0.035), Color("b19a7d"))
	for h in [0.66, 1.73]:
		for side in [-1.0, 1.0]:
			_add(frames, a, n, p + a * side * width * 0.21 + n * 0.388 + Vector3.UP * float(h), Vector3(width * 0.31, 0.31, 0.022), Color("594738"))
	_add(masonry, a, n, p + n * 0.63 + Vector3(0, 0.1, 0), Vector3(width + 0.22, 0.18, 0.6), Color("a9a297"))

func _balcony(f: Dictionary, u: float, width: float, ornament: bool = true) -> void :
	var p: Vector3 = _point(f, u)
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	var back: Vector3 = p + n * 0.56
	var front: Vector3 = p + n * 1.16
	_add(masonry, a, n, back + Vector3(0, 3.63, 0), Vector3(width, 0.18, 1.04), Color("cfc8b8"))
	for h in [3.75, 4.65]:
		_add(iron, a, n, front + Vector3(0, h, 0), Vector3(width, 0.05, 0.05), Color("343b39"))
	var count:= maxi(6, roundi(width / 0.16))
	for i in range(count + 1):
		var x: float = - width * 0.5 + width * float(i) / float(count)
		_add(iron, a, n, front + a * x + Vector3(0, 4.2, 0), Vector3(0.035, 0.9, 0.035), Color("343b39"))
	for side in [-1.0, 1.0]:
		for h in [3.75, 4.65]:
			_add(iron, a, n, p + a * (side * width * 0.49) + n * 0.73 + Vector3(0, h, 0), Vector3(0.045, 0.045, 0.85), Color("343b39"))
		for depth in [0.4, 0.67, 0.94]:
			_add(iron, a, n, p + a * (side * width * 0.49) + n * depth + Vector3(0, 4.2, 0), Vector3(0.035, 0.9, 0.035), Color("343b39"))
	if ornament:
		for i in range(4):
			var x: float = - width * 0.35 + width * float(i) * 0.23
			_add(iron, a, n, front + a * x + Vector3(0, 4.2, 0), Vector3(0.12, 0.36, 0.05), Color("6c716c"))

func _label(text: String, center: Vector3, axis: Vector3, normal: Vector3, width: float, color: Color, size: int = 64) -> void :
	var label:= Label3D.new()
	label.text = text
	label.font = preload("res://assets/DejaVuSans.ttf")
	label.font_size = size
	var metrics: Vector2 = label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	label.pixel_size = width / maxf(metrics.x, 1.0)
	label.modulate = color
	label.outline_size = 0
	label.double_sided = true
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.transform = Transform3D(Basis(axis, Vector3.UP, normal), center)
	add_child(label)

func _house_30() -> void :

	var f:= _front(Vector3(-13.6, 0, -37.6), Vector3(-16.6, 0, -53.6), 8.08, Color("e5e0dc"))
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	var center: Vector3 = _point(f, 0.5)
	_add(glass, a, n, center + n * 0.3 + Vector3(0, 1.75, 0), Vector3(f.length - 0.65, 2.5, 0.07), Color("435a68"))
	for i in range(10):
		var p: Vector3 = _point(f, (float(i) + 0.5) / 10.0)
		_add(frames, a, n, p + n * 0.37 + Vector3(0, 1.75, 0), Vector3(0.085, 2.65, 0.13), Color("4d3833"))
	for h in [0.47, 1.53, 2.97]:
		_add(frames, a, n, center + n * 0.37 + Vector3(0, h, 0), Vector3(f.length - 0.6, 0.1, 0.13), Color("4d3833"))


	var stock_colors:= [Color("a9a79c"), Color("8eaa9d"), Color("b59b8e"), Color("c9b9ad"), Color("838c94")]
	for group in range(7):
		var p: Vector3 = _point(f, (float(group) + 0.5) / 7.0)
		for shelf in range(2):
			var h: float = 0.85 + float(shelf) * 0.52
			_add(shop_detail, a, n, p + n * 0.345 + Vector3(0, h, 0), Vector3(1.25, 0.045, 0.018), Color("777a77"))
			for product in range(5):
				var x: float = - 0.48 + float(product) * 0.24
				_add(shop_detail, a, n, p + a * x + n * 0.35 + Vector3(0, h + 0.13, 0), Vector3(0.12, 0.2, 0.025), stock_colors[(group + shelf + product) % stock_colors.size()])
	for i in range(6):
		_window(f, (float(i) + 0.5) / 6.0, 5.0, 1.52, 1.15, Color("483a32"), Color("e1d9cf"))

	for i in range(10):
		var bay: Vector3 = _point(f, (float(i) + 0.5) / 10.0)
		_add(frames, a, n, bay + n * 0.39 + Vector3(0, 0.61, 0), Vector3(f.length / 10.0 - 0.12, 0.15, 0.035), Color("62544b"))
	_label("ROSSMANN", center + n * 0.43 + Vector3(0, 4.07, 0), a, n, 8.9, Color("cf3c3d"), 88)

func _house_26() -> void :
	var f:= _front(Vector3(-16.6, 0, -53.6), Vector3(-19.5, 0, -67.6), 8.1, Color("cfb84c"))
	for i in range(5):
		_window(f, (float(i) + 0.5) / 5.0, 4.42, 2.0, 1.13, Color("4a3025"), Color("f3e3b4"))
	for u in [0.1, 0.31, 0.68, 0.89]:
		_window(f, u, 0.66, 2.2, 1.42, Color("543b2c"), Color("f0ddb0"))
	_door(f, 0.5, 1.22)
	_balcony(f, 0.5, 2.25)
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	for i in range(9):
		var p: Vector3 = _point(f, float(i) / 8.0)
		for h in [1.0, 1.5, 2.0, 2.5]:
			_add(masonry, a, n, p + n * 0.28 + Vector3(0, h, 0), Vector3(0.42, 0.08, 0.14), Color("e7d48c"))

	_add(masonry, a, n, _point(f, 0.5) + n * 0.42 + Vector3(0, 3.55, 0), Vector3(f.length, 0.065, 0.09), Color("b6a36a"))
	_label("26", _point(f, 0.5) + n * 0.43 + Vector3(0, 3.06, 0), a, n, 0.35, Color("493a2b"))

func _house_24() -> void :
	var f:= _front(Vector3(-20.1, 0, -73.8), Vector3(-20.7, 0, -91.7), 8.45, Color("e6e4de"))
	for i in range(7):
		_window(f, (float(i) + 0.5) / 7.0, 4.35, 1.92, 1.0, Color("523d31"), Color("e9e4d9"))
	for u in [0.12, 0.3, 0.57, 0.77, 0.93]:
		_window(f, u, 0.75, 1.93, 1.35, Color("5b493b"), Color("eee9de"))
	_door(f, 0.43, 1.1)
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal

	_add(masonry, a, n, _point(f, 0.55) + n * 0.34 + Vector3(0, 3.57, 0), Vector3(7.85, 0.54, 0.04), Color("e2ded1"))
	_label("APTEKA STARÓWKA", _point(f, 0.55) + n * 0.43 + Vector3(0, 3.57, 0), a, n, 7.6, Color("31578d"), 72)

	var corner:= _front(Vector3(-21.7, 0, -70.9), Vector3(-20.1, 0, -73.8), 8.45, Color("e6e4de"))
	_window(corner, 0.5, 4.38, 1.86, 1.03, Color("523d31"), Color("e9e4d9"))
	_balcony(corner, 0.5, 1.75)
	_door(corner, 0.5, 1.0)

func _house_15() -> void :

	var f:= _front(Vector3(-1.0, 0, -59.1), Vector3(1.1, 0, -46.4), 8.2, Color("e9e7df"))
	var a: Vector3 = f.axis
	var n: Vector3 = f.normal
	var center: Vector3 = _point(f, 0.5)
	_add(walls, a, n, center + n * 0.27 + Vector3(0, 1.67, 0), Vector3(f.length, 3.34, 0.1), Color("9c9c91"))
	for i in range(6):
		_window(f, (float(i) + 0.5) / 6.0, 4.27, 2.07, 1.12, Color("43372d"), Color("eae7dd"))
	for u in [0.12, 0.32, 0.68, 0.88]:
		_window(f, u, 0.58, 2.1, 1.4, Color("493b32"), Color("c3c0b1"))
	_door(f, 0.5, 1.12)
	_balcony(f, 0.31, 1.45)
	_balcony(f, 0.7, 1.45)

	_add(masonry, a, n, center + n * 0.36 + Vector3(0, 3.18, 0), Vector3(f.length, 0.1, 0.13), Color("b9b6aa"))

func _make_square() -> void :


	var outline:= PackedVector2Array([
		Vector2(-12.5, -37), Vector2(0.0, -37), Vector2( - 0.9, -53.6), 
		Vector2(-1.9, -61.0), Vector2(6.0, -70.0), Vector2(10.0, -82.0), 
		Vector2(8.0, -90.0), Vector2(-19.1, -90.0), Vector2(-18.6, -73.8), 
		Vector2(-17.9, -67.6), Vector2(-15.0, -53.6)])
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		var p: Vector2 = outline[index]
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x / 2.5, p.y / 2.5))
		st.add_vertex(Vector3(p.x, 0.15, p.y))
	st.generate_tangents()
	var node:= MeshInstance3D.new()
	node.name = "Brukowany plac przed ratuszem"
	node.mesh = st.commit()
	var mat:= StandardMaterial3D.new()
	mat.albedo_texture = preload("res://assets/r10014/street.png")
	mat.normal_enabled = true
	mat.normal_texture = preload("res://assets/r10014/street_normal.png")
	mat.normal_scale = 0.6
	mat.albedo_color = Color(0.88, 0.89, 0.86)
	mat.roughness = 0.92
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _strip(a: Vector3, b: Vector3, width: float, side: float) -> void :
	var axis: Vector3 = (b - a).normalized()
	var n: Vector3 = axis.cross(Vector3.UP).normalized() * side
	_add(sidewalk, axis, n, (a + b) * 0.5 + n * (width * 0.5) + Vector3(0, 0.165, 0), Vector3(a.distance_to(b), 0.03, width), Color.WHITE)
	_add(pavement, axis, n, (a + b) * 0.5 + n * width + Vector3(0, 0.18, 0), Vector3(a.distance_to(b), 0.07, 0.1), Color("99958c"))

func _make_sidewalks() -> void :

	_strip(Vector3(-13.6, 0, -37.6), Vector3(-16.6, 0, -53.6), 1.45, 1.0)
	_strip(Vector3(-16.6, 0, -53.6), Vector3(-19.5, 0, -67.6), 1.45, 1.0)
	_strip(Vector3(-20.1, 0, -73.8), Vector3(-20.7, 0, -91.7), 1.45, 1.0)
	_strip(Vector3(-1.0, 0, -59.1), Vector3(1.1, 0, -46.4), 1.3, 1.0)

func _make_ground_details() -> void :

	var iron_mat:= StandardMaterial3D.new()
	iron_mat.albedo_color = Color("595d5b")
	iron_mat.metallic = 0.35
	iron_mat.roughness = 0.86
	var cover:= CylinderMesh.new()
	cover.top_radius = 0.36
	cover.bottom_radius = 0.36
	cover.height = 0.025
	cover.radial_segments = 20
	cover.material = iron_mat
	var multi:= MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = cover
	var points:= [Vector3(-7.4, 0.17, -48), Vector3(-9.0, 0.17, -63), Vector3(-6.5, 0.17, -76)]
	multi.instance_count = points.size()
	for i in range(points.size()):
		var p: Vector3 = points[i]
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		for k in range(5):
			var z: float = (float(k) - 2.0) * 0.1
			_add(ground_metal, Vector3.RIGHT, Vector3.BACK, p + Vector3(0, 0.018, z), Vector3(0.5, 0.012, 0.022), Color("858984"))
	var node:= MultiMeshInstance3D.new()
	node.name = "Żeliwne pokrywy na bruku"
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	for p in [Vector3(-13.4, 0.19, -48.4), Vector3(-17.1, 0.19, -62.0), Vector3(-1.4, 0.19, -54.0)]:
		_add(ground_metal, Vector3.RIGHT, Vector3.BACK, p, Vector3(0.46, 0.025, 0.31), Color("575c5a"))
		for i in range(4):
			_add(ground_metal, Vector3.RIGHT, Vector3.BACK, p + Vector3((float(i) - 1.5) * 0.1, 0.016, 0), Vector3(0.025, 0.01, 0.28), Color("929690"))

func _make_statue() -> void :

	var axis:= Vector3(0.988, 0, 0.155)
	var normal:= Vector3( - 0.155, 0, 0.988)
	var center:= Vector3(-6.2, 0, -88.8)
	_add(masonry, axis, normal, center + Vector3(0, 0.65, 0), Vector3(0.84, 1.3, 0.75), Color("817c70"))
	_add(masonry, axis, normal, center + Vector3(0, 1.32, 0), Vector3(0.95, 0.1, 0.83), Color("979084"))
	_add(iron, axis, normal, center + Vector3(0, 1.57, 0), Vector3(0.58, 0.42, 0.35), Color("5c5744"))
	var head:= MeshInstance3D.new()
	var sphere:= SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.34
	sphere.radial_segments = 12
	head.mesh = sphere
	var mat:= StandardMaterial3D.new()
	mat.albedo_color = Color("5c5744")
	mat.metallic = 0.3
	mat.roughness = 0.7
	head.material_override = mat
	head.position = center + Vector3(0, 1.92, 0)
	add_child(head)

func _make_dormer() -> void :

	var axis:= Vector3( - 0.203, 0, - 0.979)
	var n:= axis.cross(Vector3.UP).normalized()
	var c:= Vector3(-18.9, 9.18, -60.0)
	_add(walls, axis, n, c, Vector3(2.35, 1.55, 0.18), Color("cfb84c"))
	_add(glass, axis, n, c + n * 0.14 + Vector3(0, 0.03, 0), Vector3(0.95, 1.05, 0.06), Color("475762"))
	for sign in [-1.0, 1.0]:
		_add(frames, axis, n, c + axis * (sign * 0.48) + n * 0.2 + Vector3(0, 0.03, 0), Vector3(0.07, 1.13, 0.07), Color("563d2e"))
	for h in [ - 0.5, 0.57]:
		_add(frames, axis, n, c + n * 0.2 + Vector3(0, h, 0), Vector3(1.02, 0.07, 0.07), Color("563d2e"))
	_add(masonry, axis, n, c + n * 0.2 + Vector3(0, 0.81, 0), Vector3(2.45, 0.1, 0.2), Color("e8d99f"))
	_add(roofs, axis, n, c + n * 0.05 + Vector3(0, 1.1, 0), Vector3(2.65, 0.14, 0.75), Color("ba704c"))

func _make_clock_details() -> void :

	var center:= Vector3(-6.2, 12.6, -94.615)
	for i in range(12):
		var angle: float = TAU * float(i) / 12.0
		var radial:= Vector3(sin(angle), cos(angle), 0)
		var tangent:= Vector3(cos(angle), - sin(angle), 0)
		var length:= 0.13 if i % 3 == 0 else 0.08
		iron.append([Transform3D(Basis(tangent * 0.035, radial * length, Vector3.BACK * 0.025), center + radial * 0.52), Color("49423b")])

	var plaque:= MeshInstance3D.new()
	var sphere:= SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	sphere.radial_segments = 12
	plaque.mesh = sphere
	plaque.position = Vector3(-6.2, 9.25, -90.34)
	plaque.scale = Vector3(1, 1, 0.3)
	var material:= StandardMaterial3D.new()
	material.albedo_color = Color("b69b61")
	material.metallic = 0.18
	material.roughness = 0.75
	plaque.material_override = material
	add_child(plaque)

func _batch(label: String, values: Array, roughness: float, texture: Texture2D = null, normal_map: Texture2D = null) -> void :
	if values.is_empty():
		return
	var material:= StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = roughness
	if texture != null:
		material.albedo_texture = texture
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3(0.5, 0.5, 0.5)
	if normal_map != null:
		material.normal_enabled = true
		material.normal_texture = normal_map
		material.normal_scale = 0.55
	var mesh:= BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = material
	var multi:= MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = values.size()
	for i in range(values.size()):
		multi.set_instance_transform(i, values[i][0])
		multi.set_instance_color(i, values[i][1])
	var node:= MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
