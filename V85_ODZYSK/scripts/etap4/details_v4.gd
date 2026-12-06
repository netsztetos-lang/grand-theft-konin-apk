extends RefCounted

const FLAT:= ["asphalt_crack", "pavement_grime", "paint_wear"]
const MOUNTED:= ["wall_moss", "pole_sticker", "kerb_chip"]
const SOLID:= ["planter", "bike_rack"]
const KINDS:= FLAT + MOUNTED + SOLID
const TEX:= {
	"asphalt_crack": preload("res://assets/etap4_infrastructure/detail/v4_crack.png"), 
	"pavement_grime": preload("res://assets/etap4_infrastructure/detail/v4_grime.png"), 
	"paint_wear": preload("res://assets/etap4_infrastructure/detail/v4_paint_wear.png"), 
	"wall_moss": preload("res://assets/etap4_infrastructure/detail/v4_moss.png"), 
	"pole_sticker": preload("res://assets/etap4_infrastructure/detail/v4_pole_sticker.png"), 
	"kerb_chip": preload("res://assets/etap4_infrastructure/detail/v4_kerb_chip.png")
}
static func decal(m, root: Node3D, kind: String, length: float, width: float) -> void :
	var mat: StandardMaterial3D = m.material("v4_" + kind, Color.WHITE)
	mat.albedo_texture = TEX[kind]
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	var quad:= QuadMesh.new()
	quad.size = Vector2(clampf(length, 0.05, 4.0), clampf(width, 0.05, 3.0))
	var n:= MeshInstance3D.new()
	n.mesh = quad
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 42.0 if kind in MOUNTED else 65.0
	if kind in FLAT:
		n.rotation.x = - PI / 2.0
		n.position.y = 0.016
	else:

		n.position.z = 0.012
	root.add_child(n)

static func build(m, root: Node3D, kind: String, length: float, width: float, physics: bool, _variant: String) -> void :
	if kind in TEX:
		decal(m, root, kind, length, width)
		return
	var stone: StandardMaterial3D = m.material("v4_planter_stone", Color("999186"))
	var earth: StandardMaterial3D = m.material("v4_earth", Color("594938"))
	var leaf: StandardMaterial3D = m.material("v4_leaf", Color("596849"))
	var steel: StandardMaterial3D = m.material("v4_rack", Color("777e80"))
	steel.metallic = 0.45
	steel.roughness = 0.62
	if kind == "planter":
		var l:= clampf(length, 0.65, 2.0)
		var w:= clampf(width, 0.5, 1.0)
		m.part(root, Vector3(l, 0.07, w), Vector3(0, 0.035, 0), stone)
		for z in [-1, 1]:
			m.part(root, Vector3(l, 0.45, 0.09), Vector3(0, 0.265, z * (w / 2.0 - 0.045)), stone)
		for x in [-1, 1]:
			m.part(root, Vector3(0.09, 0.45, w - 0.18), Vector3(x * (l / 2.0 - 0.045), 0.265, 0), stone)
		m.part(root, Vector3(l - 0.18, 0.06, w - 0.18), Vector3(0, 0.43, 0), earth)
		for i in range(3):
			var shrub:= SphereMesh.new()
			shrub.radius = 0.21
			shrub.height = 0.34
			shrub.radial_segments = 8
			shrub.rings = 4
			var n:= MeshInstance3D.new()
			n.mesh = shrub
			n.material_override = leaf
			n.position = Vector3((i - 1) * l * 0.24, 0.59, 0)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(n)
		if physics: m.collider(root, Vector3(l, 0.5, w), Vector3(0, 0.25, 0))
	elif kind == "bike_rack":

		for x in [ - 0.38, 0.38]:
			m.cylinder(root, 0.035, 0.73, Vector3(x, 0.365, 0), steel)
			m.cylinder(root, 0.07, 0.012, Vector3(x, 0.006, 0), steel)
			if physics: m.collider(root, Vector3(0.075, 0.73, 0.075), Vector3(x, 0.365, 0))
		m.part(root, Vector3(0.83, 0.07, 0.07), Vector3(0, 0.755, 0), steel)
		if physics: m.collider(root, Vector3(0.83, 0.07, 0.07), Vector3(0, 0.755, 0))
