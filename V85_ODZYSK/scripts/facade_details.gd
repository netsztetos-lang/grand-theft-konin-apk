extends Node3D



var masonry: Array = []
var wood: Array = []
var glass: Array = []
var iron: Array = []
var greenery: Array = []
var blossoms: Array = []

func _ready() -> void :

	_build_front(Vector3(-7.5, 0, 25.1), Vector3(-5.4, 0, 6.5), 6, "sowa")
	_build_front(Vector3(4.5, 0, -27.3), Vector3(8.7, 0, -8.6), 7, "mtbs")
	_build_hall_front()
	_build_tower_relief()
	_batch("Gzymsy, parapety i balkony 3D", masonry, 0.86)
	_batch("Drewniana stolarka 3D", wood, 0.8)
	_batch("Szyby i witryny 3D", glass, 0.23)
	_batch("Balustrady, okucia i rynny 3D", iron, 0.55)
	_batch("Zieleń w skrzynkach 3D", greenery, 0.95)
	_batch("Kwiaty na balkonach 3D", blossoms, 0.9)

func _add(group: Array, tangent: Vector3, normal: Vector3, center: Vector3, size: Vector3, color: Color) -> void :
	group.append([Transform3D(Basis(tangent * size.x, Vector3.UP * size.y, normal * size.z), center), color])

func _build_front(a: Vector3, b: Vector3, count: int, style: String) -> void :
	var axis: Vector3 = (b - a).normalized()
	var normal: Vector3 = axis.cross(Vector3.UP).normalized()
	var length: float = a.distance_to(b)
	var cream:= Color("d7c8aa")
	var frame:= Color("d9d2bd") if style == "mtbs" else Color("594b3c")
	var pane:= Color("617887")

	for item in [[0.24, 0.32, 0.16], [3.2, 0.18, 0.18], [7.5, 0.22, 0.24], [7.72, 0.12, 0.33]]:
		_add(masonry, axis, normal, (a + b) * 0.5 + Vector3(0, item[0], 0) + normal * 0.12, Vector3(length, item[1], item[2]), cream)
	for end in [0.03, 0.97]:
		var p: Vector3 = a.lerp(b, end) + normal * 0.19
		_add(iron, axis, normal, p + Vector3(0, 3.82, 0), Vector3(0.095, 7.5, 0.095), Color("5b5c56"))
	for i in range(count):
		var point: Vector3 = a.lerp(b, (float(i) + 0.5) / count)
		_window(point, axis, normal, 4.04, 6.06, 1.25, frame, pane)
		if style == "sowa":
			if i % 3 == 1:
				_door(point, axis, normal)
			else:
				_window(point, axis, normal, 0.46, 2.65, 1.55, frame, Color("455e69"))
		elif i < count - 1:
			_window(point, axis, normal, 0.48, 2.7, 1.6, frame, Color("506875"))

		_add(masonry, axis, normal, point + normal * 0.19 + Vector3(0, 6.13, 0), Vector3(1.47, 0.11, 0.25), cream)
		_add(masonry, axis, normal, point + normal * 0.2 + Vector3(0, 3.99, 0), Vector3(1.48, 0.12, 0.3), cream)
		if style == "sowa" and (i == 1 or i == 4):
			_balcony(point, axis, normal)

func _window(point: Vector3, axis: Vector3, normal: Vector3, bottom: float, top: float, width: float, frame: Color, pane: Color) -> void :
	var mid: float = (bottom + top) * 0.5
	var height: float = top - bottom
	_add(glass, axis, normal, point + normal * 0.105 + Vector3(0, mid, 0), Vector3(width, height, 0.06), pane)
	for side in [-1.0, 1.0]:
		_add(wood, axis, normal, point + axis * (side * width * 0.5) + normal * 0.16 + Vector3(0, mid, 0), Vector3(0.075, height + 0.1, 0.1), frame)
	for y in [bottom, top, bottom + height * 0.64]:
		_add(wood, axis, normal, point + normal * 0.16 + Vector3(0, y, 0), Vector3(width + 0.1, 0.075, 0.1), frame)
	_add(wood, axis, normal, point + normal * 0.17 + Vector3(0, mid, 0), Vector3(0.052, height, 0.1), frame)

	_add(glass, axis, normal, point + axis * ( - width * 0.3) + normal * 0.145 + Vector3(0, mid + 0.05, 0), Vector3(0.045, height * 0.78, 0.012), Color("9caeb3"))

func _door(point: Vector3, axis: Vector3, normal: Vector3) -> void :
	_add(wood, axis, normal, point + normal * 0.11 + Vector3(0, 1.32, 0), Vector3(1.03, 2.58, 0.07), Color("49372d"))
	for side in [ - 0.34, 0.34]:
		_add(wood, axis, normal, point + axis * side + normal * 0.17 + Vector3(0, 1.28, 0), Vector3(0.035, 2.25, 0.08), Color("a28a70"))
	for h in [0.42, 1.15, 1.9, 2.36]:
		_add(wood, axis, normal, point + normal * 0.17 + Vector3(0, h, 0), Vector3(0.72, 0.04, 0.08), Color("a28a70"))
	_add(iron, axis, normal, point + axis * 0.3 + normal * 0.22 + Vector3(0, 1.1, 0), Vector3(0.06, 0.08, 0.07), Color("d4b461"))

func _balcony(point: Vector3, axis: Vector3, normal: Vector3) -> void :
	var base: Vector3 = point + normal * 0.49 + Vector3(0, 3.91, 0)
	_add(masonry, axis, normal, base, Vector3(1.85, 0.16, 0.8), Color("b3a58d"))
	var front: Vector3 = point + normal * 0.85
	for h in [4.06, 4.86]:
		_add(iron, axis, normal, front + Vector3(0, h, 0), Vector3(1.78, 0.045, 0.05), Color("303d3d"))
	for i in range(11):
		_add(iron, axis, normal, front + axis * ( - 0.85 + float(i) * 0.17) + Vector3(0, 4.46, 0), Vector3(0.035, 0.78, 0.045), Color("303d3d"))

	_add(wood, axis, normal, front + Vector3(0, 4.95, 0), Vector3(1.32, 0.2, 0.22), Color("684435"))
	_add(greenery, axis, normal, front + Vector3(0, 5.1, 0), Vector3(1.3, 0.14, 0.25), Color("517343"))
	var colors:= [Color("cf4b52"), Color("e695a2"), Color("e8d780")]
	for i in range(9):
		_add(blossoms, axis, normal, front + axis * ( - 0.6 + float(i) * 0.15) + Vector3(0, 5.18, 0), Vector3(0.1, 0.09, 0.1), colors[i % colors.size()])

func _build_hall_front() -> void :
	var a:= Vector3(-11.6, 0, -91.6)
	var b:= Vector3( - 0.8, 0, -89.9)
	var axis:= (b - a).normalized()
	var normal:= axis.cross(Vector3.UP).normalized()
	var width:= a.distance_to(b)
	var center:= (a + b) * 0.5
	for h in [3.2, 7.42, 7.72]:
		_add(masonry, axis, normal, center + normal * 0.22 + Vector3(0, h, 0), Vector3(width, 0.15, 0.28), Color("e1d2b6"))

	_door(center, axis, normal)
	var balcony:= center + normal * 0.2
	_add(masonry, axis, normal, balcony + normal * 0.5 + Vector3(0, 3.53, 0), Vector3(2.3, 0.18, 0.9), Color("d2c2a7"))
	for i in range(13):
		_add(iron, axis, normal, balcony + axis * (-1.03 + float(i) * 0.172) + normal * 0.91 + Vector3(0, 3.96, 0), Vector3(0.035, 0.75, 0.045), Color("333b39"))
	_add(iron, axis, normal, balcony + normal * 0.91 + Vector3(0, 4.33, 0), Vector3(2.1, 0.06, 0.06), Color("333b39"))
	for side in [-1.0, 1.0]:
		for step in range(5):
			_add(iron, axis, normal, balcony + axis * side * 1.04 + normal * (0.25 + float(step) * 0.16) + Vector3(0, 3.96, 0), Vector3(0.04, 0.75, 0.04), Color("333b39"))
		_add(iron, axis, normal, balcony + axis * side * 1.04 + normal * 0.58 + Vector3(0, 4.33, 0), Vector3(0.055, 0.055, 0.69), Color("333b39"))
		_add(masonry, axis, normal, center + axis * side * 0.66 + normal * 0.24 + Vector3(0, 1.35, 0), Vector3(0.16, 2.77, 0.25), Color("d1c2a8"))
	_add(masonry, axis, normal, center + normal * 0.27 + Vector3(0, 2.78, 0), Vector3(1.64, 0.18, 0.28), Color("d1c2a8"))

func _build_tower_relief() -> void :

	var center:= Vector3(-6.2, 0, -96.2)
	var stone:= Color("b8aa91")
	for h in [10.26, 10.43, 13.98, 14.12]:
		_add(masonry, Vector3.RIGHT, Vector3.BACK, center + Vector3(0, h, 0), Vector3(3.19, 0.1, 3.19), stone)
	for x in [-1.46, 1.46]:
		for z in [-1.46, 1.46]:
			_add(masonry, Vector3.RIGHT, Vector3.BACK, center + Vector3(x, 12.23, z), Vector3(0.16, 3.45, 0.16), stone)

	for sign in [-1.0, 1.0]:
		var n:= Vector3(sign, 0, 0)
		var a:= Vector3.UP.cross(n)
		var c:= center + n * 1.52 + Vector3(0, 12.16, 0)
		_add(wood, a, n, c, Vector3(0.83, 1.48, 0.055), Color("41433d"))
		for k in range(9):
			_add(iron, a, n, c + n * 0.045 + Vector3(0, - 0.58 + float(k) * 0.145, 0), Vector3(0.71, 0.055, 0.07), Color("77776a"))
		for side in [-1.0, 1.0]:
			_add(masonry, a, n, c + a * side * 0.48, Vector3(0.1, 1.67, 0.12), stone)
		_add(masonry, a, n, c + Vector3(0, 0.82, 0), Vector3(1.05, 0.14, 0.16), stone)
		_add(masonry, a, n, c - Vector3(0, 0.82, 0), Vector3(1.06, 0.12, 0.19), stone)

func _batch(label: String, values: Array, roughness: float) -> void :
	if values.is_empty():
		return
	var material:= StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = roughness
	var box:= BoxMesh.new()
	box.size = Vector3.ONE
	box.material = material
	var multi:= MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = box
	multi.instance_count = values.size()
	for i in range(values.size()):
		multi.set_instance_transform(i, values[i][0])
		multi.set_instance_color(i, values[i][1])
	var node:= MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
