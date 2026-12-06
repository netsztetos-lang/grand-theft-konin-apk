extends Node3D


var approaches: Array = []
var lamps: Dictionary = {}
var clock:= 0.0
var terrain: Node

func _mat(c: Color) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.68
	return m

func _part(p: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> void :
	var n:= MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 145.0
	p.add_child(n)

func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/street_coverage.json"))
	if not data is Dictionary:
		return
	var pole:= CylinderMesh.new()
	pole.top_radius = 0.065
	pole.bottom_radius = 0.085
	pole.height = 3.65
	pole.radial_segments = 8
	var body:= BoxMesh.new()
	body.size = Vector3(0.35, 0.99, 0.25)
	var lens:= SphereMesh.new()
	lens.radius = 0.103
	lens.height = 0.206
	lens.radial_segments = 10
	lens.rings = 5
	var pole_mat:= _mat(Color("60666a"))
	var body_mat:= _mat(Color("181f23"))
	var visor:= BoxMesh.new()
	visor.size = Vector3(0.23, 0.05, 0.22)
	var paint:= _mat(Color("e2e0d7"))
	var strip:= BoxMesh.new()
	strip.size = Vector3.ONE
	for offset in range(3):
		for phase in range(2):
			var colors: Array = []
			for c in [Color("eb3326"), Color("ffbb22"), Color("27d65d")]:
				var m:= _mat(c * 0.15)
				m.emission_enabled = true
				m.emission = c
				m.emission_energy_multiplier = 0.0
				colors.append(m)
			lamps[Vector2i(offset, phase)] = colors
	for s in data["signals"]:
		var phase:= int(s[6])
		var offset:= int(s[7])
		var direction:= Vector3(s[2], 0, - s[3]).normalized()
		var center:= Vector3(s[0], 0, - s[1])
		approaches.append({"center": center, "direction": direction, "phase": phase, "offset": offset, "width": float(s[8])})
		var head:= Node3D.new()
		head.position = Vector3(s[4], terrain.height_at(s[4], - s[5]) if terrain != null else 0.0, - s[5])
		head.rotation.y = atan2(direction.x, direction.z)
		add_child(head)
		_part(head, pole, Vector3(0, 1.825, 0), pole_mat)
		preload("res://scripts/infrastructure_collision_r10021.gd").primitive_batch(head, pole, [Transform3D(Basis.IDENTITY, Vector3(0, 1.825, 0))], "R10021 sygnalizator")
		_part(head, body, Vector3(0, 3.38, 0), body_mat)
		for i in range(3):
			_part(head, lens, Vector3(0, 3.66 - i * 0.28, 0.154), lamps[Vector2i(offset, phase)][i])
			_part(head, visor, Vector3(0, 3.78 - i * 0.28, 0.205), body_mat)

		var marking:= Node3D.new()
		var side:= Vector3.UP.cross(direction)
		marking.position = center + direction * 5.7 - side * float(s[8]) * 0.25 + Vector3.UP * 0.035
		if terrain != null:
			marking.position.y += terrain.height_at(marking.position.x, marking.position.z)
		marking.rotation.y = head.rotation.y
		marking.scale = Vector3(float(s[8]) * 0.45, 0.012, 0.3)
		add_child(marking)
		_part(marking, strip, Vector3.ZERO, paint)
	update_lamps(0.0)

func _active(offset: int, phase: int) -> int:
	var t:= fposmod(clock + float(offset) * 7.0, 28.0)
	if phase == 1:
		t = fposmod(t + 14.0, 28.0)
	return 2 if t < 10.0 else 1 if t < 12.0 else 0

func update_lamps(value: float) -> void :
	clock = value
	for k in lamps:
		var active:= _active(k.x, k.y)
		for i in range(3):
			var m: StandardMaterial3D = lamps[k][i]
			m.albedo_color = m.emission if i == active else m.emission * 0.15
			m.emission_energy_multiplier = 1.1 if i == active else 0.0

func must_stop(pos: Vector3, forward: Vector3) -> bool:
	for a in approaches:
		var diff: Vector3 = pos - a.center
		diff.y = 0.0
		if diff.length_squared() > 225.0:
			continue
		var d: Vector3 = a.direction
		var along:= diff.dot(d)
		var lateral:= (diff - d * along).length()
		if along > 3.5 and along < 14.0 and lateral < float(a.width) * 0.5 + 0.4 and forward.dot(d) < - 0.65 and _active(a.offset, a.phase) != 2:
			return true
	return false
