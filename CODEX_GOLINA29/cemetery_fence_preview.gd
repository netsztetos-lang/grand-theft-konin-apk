extends Node3D
## Preview ONLY. Historical photograph (GEZ 2017) establishes appearance.
## Locations inferred from OSM boundary, not surveyed fence or gate.
## No collision bodies. Add under identity-transformed world root.
const RUNS = [
	[Vector3(-11092.384,11.059,-3851.474),Vector3(-11089.803,11.060,-3851.729),Vector3(-11087.221,11.061,-3851.985),Vector3(-11084.640,11.063,-3852.240),Vector3(-11082.058,11.064,-3852.496),Vector3(-11079.477,11.065,-3852.751),Vector3(-11076.895,11.066,-3853.006),Vector3(-11074.314,11.068,-3853.262),Vector3(-11071.732,11.069,-3853.517),Vector3(-11069.151,11.070,-3853.773),Vector3(-11066.570,11.071,-3854.028),Vector3(-11063.988,11.073,-3854.283),Vector3(-11061.407,11.074,-3854.539),Vector3(-11058.825,11.075,-3854.794)],
	[Vector3(-11053.563,11.078,-3855.315),Vector3(-11051.023,11.079,-3855.566),Vector3(-11048.483,11.080,-3855.817),Vector3(-11045.944,11.081,-3856.068),Vector3(-11043.404,11.083,-3856.320),Vector3(-11040.865,11.084,-3856.571),Vector3(-11038.325,11.085,-3856.822),Vector3(-11035.786,11.086,-3857.073),Vector3(-11033.246,11.088,-3857.325),Vector3(-11030.707,11.089,-3857.576),Vector3(-11028.167,11.090,-3857.827),Vector3(-11025.627,11.091,-3858.078)]
]
var _batches: Dictionary = {}
func _ready() -> void:
	for run in RUNS:
		for i in range(run.size()):
			var p: Vector3 = run[i]
			_box("stone", p + Vector3(0,0.08,0), Vector3(0.64,0.16,0.64))
			# Thin mortar bands and staggered brick shades.
			_box("mortar", p + Vector3(0,0.89,0), Vector3(0.49,1.48,0.49))
			for j in range(19):
				var yy: float = 0.192 + j * 0.076
				_box("brick_%d" % (j % 3), p + Vector3(0,yy,0), Vector3(0.51,0.064,0.51))
			_box("stone", p + Vector3(0,1.66,0), Vector3(0.61,0.14,0.61))
			_box("stone", p + Vector3(0,1.76,0), Vector3(0.49,0.07,0.49))
			if i + 1 >= run.size():
				continue
			var q: Vector3 = run[i+1]
			var d: Vector3 = q-p
			var yaw: float = -atan2(d.z,d.x)
			var span: float = Vector2(d.x,d.z).length() - 0.49
			var mid: Vector3 = (p+q)*0.5
			_box("stone", mid + Vector3(0,0.10,0), Vector3(span,0.20,0.30),yaw)
			for y in [0.34,1.24]:
				_box("metal", mid + Vector3(0,y,0), Vector3(span,0.035,0.045),yaw)
			var count: int = maxi(1, int(span/0.145))
			for j in range(1,count+1):
				var t: float = (0.245 + span*j/(count+1))/Vector2(d.x,d.z).length()
				var v: Vector3 = p.lerp(q,t)
				_box("metal", v + Vector3(0,0.83,0),Vector3(0.024,1.24,0.024),yaw)
				_box("metal", v + Vector3(0,1.49,0),Vector3(0.065,0.065,0.065),yaw+PI/4)
	var colors: Dictionary = {
		"stone":Color(0.56,0.52,0.43),"mortar":Color(0.54,0.49,0.41),
		"brick_0":Color(0.44,0.19,0.12),"brick_1":Color(0.52,0.24,0.15),
		"brick_2":Color(0.38,0.16,0.10),"metal":Color(0.085,0.085,0.075)
	}
	for key in _batches:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3.ONE
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = colors[key]
		material.roughness = 0.9 if key != "metal" else 0.65
		mesh.material = material
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var transforms: Array = _batches[key]
		mm.instance_count = transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i,transforms[i])
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.name = "Preview_" + key
		node.multimesh = mm
		add_child(node)
	_batches.clear()
func _box(key: String, p: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	if not _batches.has(key):
		_batches[key] = []
	var basis: Basis = Basis(Vector3.UP,yaw) * Basis.from_scale(size)
	_batches[key].append(Transform3D(basis,p))
