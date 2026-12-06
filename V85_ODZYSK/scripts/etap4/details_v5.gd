extends RefCounted

const FLAT:= ["heritage_paving", "stone_border"]
const SOLID:= ["heritage_lamp", "heritage_bollard", "ornamental_fence", "stone_stairs", "stair_rail", "stone_seat"]
const KINDS:= FLAT + SOLID
const COBBLE = preload("res://assets/etap4_infrastructure/detail/v5_cobble.png")
const STONE = preload("res://assets/etap4_infrastructure/detail/v5_stone.png")
const Details = preload("res://scripts/etap4/details_v3.gd")

static func beam(m, root: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> void :
	var d:= b - a
	if d.length() < 0.001: return
	var n: MeshInstance3D = m.part(root, Vector3(thick, d.length(), thick), (a + b) * 0.5, mat)
	var up:= d.normalized()
	var reference_axis:= Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.95 else Vector3.FORWARD
	var z:= reference_axis.cross(up).normalized()
	var x:= up.cross(z).normalized()
	n.basis = Basis(x, up, z)

static func build(m, root: Node3D, kind: String, length: float, width: float, physics: bool, variant: String) -> void :
	var iron: StandardMaterial3D = m.material("v5_cast_iron", Color("303737"))
	iron.metallic = 0.55
	iron.roughness = 0.68
	var edge: StandardMaterial3D = m.material("v5_edge", Color("545953"))
	var stone: StandardMaterial3D = m.material("v5_stone", Color("d4cfc3"))
	stone.albedo_texture = STONE
	var l:= clampf(length, 0.6, 4.0)
	var w:= clampf(width, 0.6, 3.0)
	match kind:
		"heritage_paving", "stone_border":
			Details.surface(m, root, "v5_" + kind, COBBLE if kind == "heritage_paving" else STONE, length, width, 0.011)
		"heritage_lamp":
			m.cylinder(root, 0.17, 0.1, Vector3(0, 0.05, 0), iron)
			m.cylinder(root, 0.12, 0.48, Vector3(0, 0.34, 0), iron)
			for y in [0.12, 0.58, 0.72, 2.96, 3.13]: m.cylinder(root, 0.083, 0.045, Vector3(0, y, 0), edge)
			m.cylinder(root, 0.052, 2.55, Vector3(0, 1.875, 0), iron)
			m.cylinder(root, 0.16, 0.08, Vector3(0, 3.17, 0), iron)
			m.part(root, Vector3(0.27, 0.4, 0.27), Vector3(0, 3.41, 0), Details.lamp_material(m, true))
			for x in [-1, 1]:
				for z in [-1, 1]: beam(m, root, Vector3(x * 0.14, 3.21, z * 0.14), Vector3(x * 0.18, 3.64, z * 0.18), 0.025, iron)
			m.part(root, Vector3(0.4, 0.055, 0.4), Vector3(0, 3.65, 0), iron)
			m.cylinder(root, 0.15, 0.13, Vector3(0, 3.72, 0), iron)
			m.cylinder(root, 0.045, 0.1, Vector3(0, 3.82, 0), edge)
			if physics: m.collider(root, Vector3(0.34, 3.15, 0.34), Vector3(0, 1.575, 0))
		"heritage_bollard":
			m.cylinder(root, 0.12, 0.07, Vector3(0, 0.035, 0), iron)
			m.cylinder(root, 0.074, 0.73, Vector3(0, 0.435, 0), iron)
			for y in [0.13, 0.23, 0.7, 0.79]: m.cylinder(root, 0.09, 0.04, Vector3(0, y, 0), edge)
			m.cylinder(root, 0.068, 0.07, Vector3(0, 0.835, 0), iron)
			if physics: m.collider(root, Vector3(0.24, 0.87, 0.24), Vector3(0, 0.435, 0))
		"ornamental_fence":
			for y in [0.21, 0.86]: m.part(root, Vector3(l, 0.045, 0.045), Vector3(0, y, 0), iron)
			var count:= maxi(2, ceili(l / 0.16))
			for i in range(count + 1):
				var x:= - l * 0.5 + l * float(i) / count
				m.part(root, Vector3(0.027, 0.91, 0.027), Vector3(x, 0.48, 0), iron)
				var fin: MeshInstance3D = m.part(root, Vector3(0.055, 0.055, 0.035), Vector3(x, 0.965, 0), edge)
				fin.rotation.z = PI * 0.25
			for x in [ - l * 0.5, l * 0.5]: m.cylinder(root, 0.065, 1.0, Vector3(x, 0.5, 0), iron)
			if physics: m.collider(root, Vector3(l + 0.13, 1.0, 0.13), Vector3(0, 0.5, 0))
		"stone_stairs":

			var depth:= clampf(width, 0.9, 1.5) / 3.0
			for i in range(3):
				var h:= 0.15 * float(i + 1)
				var z:= depth * (1 - i)
				m.part(root, Vector3(l, h, depth), Vector3(0, h * 0.5, z), stone)
				m.part(root, Vector3(l, 0.025, 0.045), Vector3(0, h - 0.0125, z + depth * 0.5 - 0.0225), edge)
				if physics: m.collider(root, Vector3(l, h, depth), Vector3(0, h * 0.5, z))
		"stair_rail":

			var rise:= 0.45 if variant == "rise_45cm" else 0.0
			for i in range(3):
				var t:= float(i) * 0.5
				var x:= - l * 0.5 + l * t
				m.cylinder(root, 0.035, 0.94, Vector3(x, 0.47 + rise * t, 0), iron)
				if physics: m.collider(root, Vector3(0.08, 0.94, 0.08), Vector3(x, 0.47 + rise * t, 0))
			beam(m, root, Vector3( - l * 0.5, 0.94, 0), Vector3(l * 0.5, 0.94 + rise, 0), 0.055, iron)

			if physics:
				var a:= Vector3( - l * 0.5, 0.94, 0)
				var b:= Vector3(l * 0.5, 0.94 + rise, 0)
				m.collider(root, Vector3((b - a).length(), 0.07, 0.07), (a + b) * 0.5)
				root.get_child(root.get_child_count() - 1).rotation.z = atan2(rise, l)
		"stone_seat":
			w = clampf(width, 0.45, 0.65)
			for x in [ - l * 0.31, l * 0.31]: m.part(root, Vector3(0.24, 0.39, w * 0.75), Vector3(x, 0.195, 0), stone)
			m.part(root, Vector3(l, 0.09, w), Vector3(0, 0.435, 0), stone)
			if physics: m.collider(root, Vector3(l, 0.48, w), Vector3(0, 0.24, 0))
