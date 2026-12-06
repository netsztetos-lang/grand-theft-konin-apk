extends Node3D





const FRONT_LEFT:= Vector3(15.0, 0, -296.7)
const FRONT_RIGHT:= Vector3(41.6, 0, -295.5)
var facade_window_count:= 0
var skylight_count:= 0

func _ready() -> void :
	_build_facade()

func _box(items: Array, center: Vector3, axis: Vector3, normal: Vector3, size: Vector3) -> void :
	items.append(Transform3D(Basis(axis * size.x, Vector3.UP * size.y, normal * size.z), center))

func _batch(items: Array, name: String, color: Color, roughness: float = 0.85) -> void :
	if items.is_empty(): return
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	var box:= BoxMesh.new()
	box.size = Vector3.ONE
	box.material = material
	var multimesh:= MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = items.size()
	for i in range(items.size()):
		multimesh.set_instance_transform(i, items[i])
	var instance:= MultiMeshInstance3D.new()
	instance.name = name
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(instance)

func _build_facade() -> void :
	var axis:= (FRONT_RIGHT - FRONT_LEFT).normalized()
	var normal:= axis.cross(Vector3.UP).normalized()
	var width:= FRONT_LEFT.distance_to(FRONT_RIGHT)
	var midpoint:= FRONT_LEFT.lerp(FRONT_RIGHT, 0.5)
	var plaster: Array = []
	var mortar: Array = []
	var glass: Array = []
	var white_frames: Array = []
	var dark: Array = []
	var lintel_stones: Array = []
	var flowers: Array = []
	var red: Array = []
	var flag_white: Array = []
	var skylights: Array = []

	_box(plaster, midpoint + normal * 0.045 + Vector3.UP * 0.5, axis, normal, Vector3(width, 0.95, 0.08))
	for row in range(9):
		var h:= 1.0 + float(row) * 0.45
		_box(mortar, midpoint + normal * 0.055 + Vector3.UP * h, axis, normal, Vector3(width, 0.022, 0.025))
		for joint in range(27):
			var u: float = float(joint) + (0.5 if row % 2 else 0.0)
			if u > width - 0.05: continue
			_box(mortar, FRONT_LEFT + axis * u + normal * 0.055 + Vector3.UP * (h + 0.225), axis, normal, Vector3(0.018, 0.43, 0.025))
	for h in [4.8, 5.02, 9.64, 9.85]:
		_box(plaster, midpoint + normal * 0.11 + Vector3.UP * float(h), axis, normal, Vector3(width, 0.11, 0.2))

	for i in range(9):
		var u: float = (float(i) + 0.5) * width / 9.0
		var point:= FRONT_LEFT + axis * u
		for floor_index in range(2):
			if floor_index == 0 and i == 4: continue
			var y:= 2.35 if floor_index == 0 else 7.2
			var wh:= 1.9 if floor_index == 0 else 2.1
			var ww:= 1.36
			var center:= point + normal * 0.09 + Vector3.UP * y
			_box(plaster, center, axis, normal, Vector3(ww + 0.3, wh + 0.28, 0.1))
			_box(glass, center + normal * 0.07, axis, normal, Vector3(ww, wh, 0.08))
			for side in [-1.0, 1.0]:
				_box(white_frames, center + normal * 0.12 + axis * (float(side) * ww * 0.5), axis, normal, Vector3(0.08, wh, 0.075))
				_box(white_frames, center + normal * 0.12 + Vector3.UP * (float(side) * wh * 0.5), axis, normal, Vector3(ww, 0.08, 0.075))
			_box(white_frames, center + normal * 0.125, axis, normal, Vector3(0.055, wh, 0.08))
			_box(white_frames, center + normal * 0.125 + Vector3.UP * 0.08, axis, normal, Vector3(ww, 0.055, 0.08))
			_box(plaster, center + normal * 0.12 - Vector3.UP * (wh * 0.5 + 0.12), axis, normal, Vector3(ww + 0.42, 0.12, 0.32))
			_box(dark, center + normal * 0.24 - Vector3.UP * (wh * 0.5 + 0.16), axis, normal, Vector3(ww + 0.36, 0.025, 0.1))
			for side in [-1.0, 1.0]:
				_box(lintel_stones, center + axis * float(side) * (ww * 0.5 + 0.13) + normal * 0.145, axis, normal, Vector3(0.075, wh + 0.16, 0.065))
			if floor_index == 1:
				_box(plaster, center + normal * 0.11 + Vector3.UP * (wh * 0.5 + 0.17), axis, normal, Vector3(ww + 0.44, 0.15, 0.22))
				for stone in range(5):
					var offset: float = (float(stone) - 2.0) * 0.25
					_box(lintel_stones, center + axis * offset + normal * 0.16 + Vector3.UP * (wh * 0.5 + 0.29), axis, normal, Vector3(0.22, 0.18, 0.12))
			facade_window_count += 1

		if i != 4:
			_box(dark, point + normal * 0.09 + Vector3.UP * 0.52, axis, normal, Vector3(0.72, 0.26, 0.07))
			for slat in range(3):
				_box(mortar, point + normal * 0.13 + axis * (float(slat - 1) * 0.18) + Vector3.UP * 0.52, axis, normal, Vector3(0.025, 0.25, 0.05))

	var door_center:= midpoint + normal * 0.1 + Vector3.UP * 1.55
	_box(plaster, door_center, axis, normal, Vector3(2.1, 3.1, 0.1))
	_box(dark, door_center + normal * 0.07, axis, normal, Vector3(1.72, 2.82, 0.08))
	_box(plaster, midpoint + normal * 0.5 + Vector3.UP * 0.12, axis, normal, Vector3(2.35, 0.24, 0.9))
	_box(white_frames, door_center + normal * 0.13, axis, normal, Vector3(0.05, 2.65, 0.05))

	for side in [-1.0, 1.0]:
		for h in [0.65, 1.65]:
			_box(dark, midpoint + axis * float(side) * 0.42 + normal * 0.226 + Vector3.UP * float(h), axis, normal, Vector3(0.58, 0.68, 0.045))
		_box(lintel_stones, midpoint + axis * float(side) * 0.09 + normal * 0.24 + Vector3.UP * 1.1, axis, normal, Vector3(0.035, 0.12, 0.045))
	_box(white_frames, midpoint + normal * 0.23 + Vector3.UP * 2.5, axis, normal, Vector3(1.52, 0.055, 0.05))

	_box(dark, midpoint + normal * 0.58 + Vector3.UP * 4.92, axis, normal, Vector3(3.45, 0.17, 1.05))
	_box(dark, midpoint + normal * 1.08 + Vector3.UP * 5.77, axis, normal, Vector3(3.45, 0.07, 0.07))
	for i in range(10):
		var offset: float = (float(i) - 4.5) * 0.36
		_box(dark, midpoint + axis * offset + normal * 1.08 + Vector3.UP * 5.37, axis, normal, Vector3(0.045, 0.8, 0.045))
	for side in [-1.0, 1.0]:
		_box(dark, midpoint + axis * (float(side) * 1.7) + normal * 0.58 + Vector3.UP * 5.77, axis, normal, Vector3(0.07, 0.07, 1.0))
	_box(dark, midpoint + normal * 0.64 + Vector3.UP * 5.13, axis, normal, Vector3(2.55, 0.2, 0.35))
	for i in range(11):
		_box(flowers, midpoint + axis * ((float(i) - 5.0) * 0.21) + normal * 0.63 + Vector3.UP * 5.3, axis, normal, Vector3(0.15, 0.18, 0.18))
	_box(dark, midpoint + normal * 0.95 + Vector3.UP * 6.4, axis, normal, Vector3(0.055, 2.1, 0.055))
	_box(flag_white, midpoint + axis * 0.45 + normal * 0.95 + Vector3.UP * 7.15, axis, normal, Vector3(0.88, 0.3, 0.045))
	_box(red, midpoint + axis * 0.45 + normal * 0.95 + Vector3.UP * 6.85, axis, normal, Vector3(0.88, 0.3, 0.045))

	var pitch:= atan(2.7 / 6.45)
	var roof_normal:= Vector3.UP * cos(pitch) + normal * sin(pitch)
	var downhill:= normal * cos(pitch) - Vector3.UP * sin(pitch)
	for u in [3.4, 4.25, 5.1, 9.0, 9.85, 10.7, 15.8, 16.65, 17.5, 21.4, 22.25, 23.1]:
		var p:= FRONT_LEFT + axis * float(u) - normal * 2.1 + Vector3.UP * 10.94
		var b:= Basis(axis * 0.58, roof_normal * 0.065, downhill * 0.88)
		skylights.append(Transform3D(b, p))
		skylight_count += 1

	for u in [0.6, width - 0.6]:
		_box(dark, FRONT_LEFT + axis * float(u) + normal * 0.16 + Vector3.UP * 4.9, axis, normal, Vector3(0.09, 9.5, 0.09))
	for u in [4.0, 10.5, 18.0, 23.0]:
		_box(plaster, FRONT_LEFT + axis * float(u) - normal * 6.0 + Vector3.UP * 12.45, axis, normal, Vector3(0.8, 1.2, 0.68))
	_batch(plaster, "Kamienne detale urzędu", Color("b8ae98"))
	_batch(mortar, "Boniowanie fasady", Color("918778"))
	_batch(lintel_stones, "Kamienie nad oknami", Color("99968c"))
	_batch(glass, "Szyby urzędu", Color("5e777d"), 0.32)
	_batch(white_frames, "Ramy okien urzędu", Color("ebe9df"))
	_batch(dark, "Drzwi i balkon urzędu", Color("2b302e"))
	_batch(flowers, "Kwiaty na balkonie", Color("ad3e38"))
	_batch(flag_white, "Biel flagi", Color("f2f1ea"))
	_batch(red, "Czerwień flagi", Color("b7272d"))
	_batch(skylights, "Okna dachowe urzędu", Color("526a76"), 0.3)
