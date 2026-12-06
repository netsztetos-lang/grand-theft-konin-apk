extends RefCounted

const KINDS:= ["manhole", "drain", "granite_surface", "asphalt_patch", "kerb_ramp", "street_plate", "utility_box", "tactile_paving"]
const GRANITE = preload("res://assets/etap4_infrastructure/detail/granite.png")
const ASPHALT = preload("res://assets/etap4_infrastructure/detail/asphalt_patch.png")
const IRON = preload("res://assets/etap4_infrastructure/detail/iron.png")

static func lamp_material(m, heritage: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = m.material("lamp_glass" if heritage else "led_diffuser", Color("e3dcb9") if heritage else Color("dfddd3"))
	if not mat.emission_enabled: mat.emission_energy_multiplier = 0.0
	mat.emission_enabled = true
	mat.emission = Color("ffcb86") if heritage else Color("e4efff")

	return mat

static func set_night(m, amount: float) -> void :
	for heritage in [true, false]:
		var mat: StandardMaterial3D = lamp_material(m, heritage)
		mat.emission_energy_multiplier = clampf(amount, 0.0, 1.0) * 1.25

static func surface(m, root: Node3D, key: String, texture: Texture2D, l: float, w: float, y: float) -> void :
	var mat: StandardMaterial3D = m.material(key, Color.WHITE)
	mat.albedo_texture = texture

	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2((v.x + 1.0) * l / 2.0, (v.y + 1.0) * w / 2.0))
		st.add_vertex(Vector3(v.x * l / 2.0, y, v.y * w / 2.0))
	var n:= MeshInstance3D.new()
	n.mesh = st.commit()

	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)

static func build(m, root: Node3D, kind: String, length: float, width: float, physics: bool) -> void :
	var dark: StandardMaterial3D = m.material("v3_dark", Color("303236"))
	var iron: StandardMaterial3D = m.material("v3_iron", Color("555457"))
	iron.albedo_texture = IRON
	var rim: StandardMaterial3D = m.material("v3_rim", Color("777576"))
	var stone: StandardMaterial3D = m.material("v3_stone", Color("aaa69c"))
	match kind:
		"manhole":
			m.cylinder(root, 0.35, 0.006, Vector3(0, 0.004, 0), rim)
			m.cylinder(root, 0.315, 0.006, Vector3(0, 0.009, 0), iron)
			for i in range(-3, 4):
				var x:= float(i) * 0.07
				var span:= sqrt(0.285 * 0.285 - x * x) * 2.0
				m.part(root, Vector3(0.012, 0.003, span), Vector3(x, 0.013, 0), rim)
			for x in [ - 0.15, 0.15]: m.part(root, Vector3(0.065, 0.003, 0.022), Vector3(x, 0.014, 0), dark)
		"drain":
			m.part(root, Vector3(0.5, 0.006, 0.32), Vector3(0, 0.004, 0), rim)
			m.part(root, Vector3(0.45, 0.004, 0.27), Vector3(0, 0.008, 0), dark)
			for i in range(9): m.part(root, Vector3(0.025, 0.004, 0.25), Vector3( - 0.2 + float(i) * 0.05, 0.012, 0), iron)
		"granite_surface", "asphalt_patch":
			surface(m, root, kind, GRANITE if kind == "granite_surface" else ASPHALT, length, width, 0.008)
		"tactile_paving":
			var yellow: StandardMaterial3D = m.material("v3_tactile", Color("b8a05b"))
			m.part(root, Vector3(0.6, 0.006, 0.6), Vector3(0, 0.004, 0), yellow)
			for x in range(6):
				for z in range(6): m.cylinder(root, 0.018, 0.005, Vector3( - 0.25 + x * 0.1, 0.01, - 0.25 + z * 0.1), yellow)
		"kerb_ramp":

			var l:= clampf(length, 0.6, 3.0)
			var w:= clampf(width, 0.6, 3.0)
			var a:= Vector3( - l / 2, 0, - w / 2)
			var b:= Vector3(l / 2, 0, - w / 2)
			var c:= Vector3(l / 2, 0, w / 2)
			var d:= Vector3( - l / 2, 0, w / 2)
			var e:= d + Vector3.UP * 0.12
			var f:= c + Vector3.UP * 0.12
			var st:= SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var vertices: Array[Vector3] = [a, e, f, a, f, b, a, b, c, a, c, d, d, c, f, d, f, e, a, d, e, b, f, c]

			for i in range(0, vertices.size(), 3):
				var normal:= (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i]).normalized()
				for index in [i, i + 2, i + 1]:
					st.set_normal(normal)
					st.add_vertex(vertices[index])
			var mesh:= MeshInstance3D.new()
			mesh.mesh = st.commit()
			mesh.material_override = stone
			root.add_child(mesh)
			if physics:
				var body:= StaticBody3D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var shape:= ConvexPolygonShape3D.new()
				shape.points = PackedVector3Array([a, b, c, d, e, f])
				var col:= CollisionShape3D.new()
				col.shape = shape
				body.add_child(col)
				root.add_child(body)
		"street_plate":
			var blue: StandardMaterial3D = m.material("v3_plate", Color("1f4f83"))
			m.part(root, Vector3(0.78, 0.22, 0.025), Vector3(0, 2.25, 0), rim)
			m.part(root, Vector3(0.75, 0.19, 0.012), Vector3(0, 2.25, 0.017), blue)
			for x in [ - 0.35, 0.35]: m.part(root, Vector3(0.014, 0.014, 0.008), Vector3(x, 2.25, 0.027), rim)

			var label:= Label3D.new()
			label.name = "StreetName"
			label.text = "NAZWA ULICY"
			label.font_size = 40
			label.pixel_size = 0.002
			label.modulate = Color.WHITE
			label.outline_size = 0
			label.position = Vector3(0, 2.25, 0.028)
			root.add_child(label)
		"utility_box":
			var grey: StandardMaterial3D = m.material("v3_box", Color("8c9390"))
			m.part(root, Vector3(0.62, 0.1, 0.39), Vector3(0, 0.05, 0), stone)
			m.part(root, Vector3(0.56, 0.88, 0.34), Vector3(0, 0.54, 0), grey)
			m.part(root, Vector3(0.58, 0.035, 0.36), Vector3(0, 0.998, 0), rim)
			m.part(root, Vector3(0.49, 0.8, 0.015), Vector3(0, 0.54, 0.178), grey)
			m.part(root, Vector3(0.025, 0.075, 0.014), Vector3(0.19, 0.57, 0.19), dark)
			for i in range(5): m.part(root, Vector3(0.2, 0.012, 0.008), Vector3( - 0.06, 0.8 - i * 0.025, 0.19), dark)
			if physics: m.collider(root, Vector3(0.62, 1.02, 0.39), Vector3(0, 0.51, 0))
