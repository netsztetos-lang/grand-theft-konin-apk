extends RefCounted


var materials: Dictionary = {}
var meshes: Dictionary = {}
const FACE_TEXTURES = {
	"d6": preload("res://assets/etap4_infrastructure/detail/d6.png"), 
	"d15": preload("res://assets/etap4_infrastructure/detail/d15.png"), 
	"ped_red": preload("res://assets/etap4_infrastructure/detail/ped_red.png"), 
	"ped_green": preload("res://assets/etap4_infrastructure/detail/ped_green.png")
}

func material(key: String, color: Color) -> StandardMaterial3D:
	if not materials.has(key):
		var m:= StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.82
		if key in ["metal", "galvanized", "bolt", "frame"]:
			m.metallic = 0.35
			m.roughness = 0.53
		materials[key] = m
	return materials[key]

func box_mesh(size: Vector3) -> BoxMesh:
	var key:= str(size)
	if not meshes.has(key):
		var m:= BoxMesh.new()
		m.size = size
		meshes[key] = m
	return meshes[key]

func part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n:= MeshInstance3D.new()
	n.mesh = box_mesh(size)
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> void :
	var key:= "cyl:%s:%s" % [radius, height]
	if not meshes.has(key):
		var m:= CylinderMesh.new()
		m.top_radius = radius
		m.bottom_radius = radius
		m.height = height
		m.radial_segments = 8
		meshes[key] = m
	var n:= MeshInstance3D.new()
	n.mesh = meshes[key]
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)

func collider(parent: Node3D, size: Vector3, pos: Vector3) -> void :
	var body:= StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var c:= CollisionShape3D.new()
	var shape:= BoxShape3D.new()
	shape.size = size
	c.shape = shape
	body.position = pos
	body.add_child(c)
	parent.add_child(body)

func plaque(parent: Node3D, sides: int, radius: float, y: float, z: float, mat: Material, start: float) -> void :
	var s:= SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(sides):
		var a:= start + TAU * float(i) / float(sides)
		var b:= start + TAU * float(i + 1) / float(sides)
		for v in [Vector3(0, y, z), Vector3(cos(b) * radius, y + sin(b) * radius, z), Vector3(cos(a) * radius, y + sin(a) * radius, z)]:
			s.set_normal(Vector3(0, 0, 1))
			s.add_vertex(v)
	var n:= MeshInstance3D.new()
	n.mesh = s.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)

func text_label(parent: Node3D, value: String, pos: Vector3, color: Color, font_px: int = 64) -> void :
	var l:= Label3D.new()
	l.text = value
	l.font_size = font_px
	l.pixel_size = 0.003
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)

func lamp_lens(parent: Node3D, pos: Vector3, color: Color) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = color * 0.15
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.0
	var key:= "lens"
	if not meshes.has(key):
		var sphere:= SphereMesh.new()
		sphere.radius = 0.085
		sphere.height = 0.17
		sphere.radial_segments = 10
		sphere.rings = 5
		meshes[key] = sphere
	var n:= MeshInstance3D.new()
	n.mesh = meshes[key]
	n.material_override = m
	n.position = pos
	n.scale.z = 0.3
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return m

const Heritage = preload("res://scripts/etap4/details_v5.gd")
const Wear = preload("res://scripts/etap4/details_v4.gd")
const Details = preload("res://scripts/etap4/details_v3.gd")

func make(kind: String, length: float = 2.0, width: float = 3.5, physics: bool = false, variant: String = "default") -> Node3D:
	var root:= Node3D.new()
	if kind in Heritage.KINDS:
		Heritage.build(self, root, kind, length, width, physics, variant)
		batch_repeated(root)
		return root
	if kind in Wear.KINDS:
		Wear.build(self, root, kind, length, width, physics, variant)
		batch_repeated(root)
		return root
	if kind in Details.KINDS:
		Details.build(self, root, kind, length, width, physics)
		batch_repeated(root)
		return root
	var metal:= material("metal", Color("596369"))
	var dark:= material("dark", Color("222a2e"))
	var white:= material("white", Color("eeeae1"))
	var concrete:= material("concrete", Color("a3a29b"))
	var wood:= material("wood", Color("795638"))
	var red:= material("red", Color("b82428"))
	var blue:= material("blue", Color("185c9c"))
	var zinc:= material("galvanized", Color("90999c"))
	var bolt:= material("bolt", Color("4a5050"))
	var frame:= material("frame", Color("373f42"))
	var timber_edge:= material("timber_edge", Color("906b49"))
	match kind:
		"lamp":
			var heritage:= variant == "heritage"
			var h:= 3.8 if heritage else 5.8
			var pole:= dark if heritage else zinc
			cylinder(root, 0.14, 0.12, Vector3(0, 0.06, 0), pole)
			cylinder(root, 0.105, 0.52, Vector3(0, 0.3, 0), pole)
			cylinder(root, 0.058, h - 0.4, Vector3(0, (h + 0.4) / 2, 0), pole)
			part(root, Vector3(0.065, 0.19, 0.014), Vector3(0, 0.67, 0.06), bolt)
			if heritage:
				cylinder(root, 0.19, 0.07, Vector3(0, h - 0.23, 0), dark)
				part(root, Vector3(0.25, 0.36, 0.25), Vector3(0, h, 0), Details.lamp_material(self, true))
				for x in [ - 0.13, 0.13]:
					for z in [ - 0.13, 0.13]: part(root, Vector3(0.025, 0.38, 0.025), Vector3(x, h, z), dark)
				cylinder(root, 0.2, 0.07, Vector3(0, h + 0.21, 0), dark)
				cylinder(root, 0.05, 0.1, Vector3(0, h + 0.29, 0), dark)
			else:
				var arm:= part(root, Vector3(0.085, 0.085, 1.05), Vector3(0, h - 0.14, 0.48), pole)
				arm.rotation.x = deg_to_rad(-12.0)
				part(root, Vector3(0.3, 0.12, 0.58), Vector3(0, h - 0.03, 1.01), dark)
				part(root, Vector3(0.25, 0.022, 0.47), Vector3(0, h - 0.1, 1.01), Details.lamp_material(self, false))
				for z in [0.87, 1.01, 1.15]: part(root, Vector3(0.18, 0.005, 0.012), Vector3(0, h - 0.114, z), white)
			if physics: collider(root, Vector3(0.28, h, 0.28), Vector3(0, h / 2, 0))
		"bench":
			for x in [ - 0.66, 0.66]:
				part(root, Vector3(0.09, 0.45, 0.44), Vector3(x, 0.225, 0), metal)
				part(root, Vector3(0.07, 0.46, 0.07), Vector3(x, 0.68, - 0.19), metal)
				part(root, Vector3(0.12, 0.035, 0.2), Vector3(x, 0.018, 0), bolt)
				part(root, Vector3(0.05, 0.07, 0.45), Vector3(x, 0.67, 0), dark)
				part(root, Vector3(0.05, 0.2, 0.05), Vector3(x, 0.57, 0.17), dark)
			for i in range(4):
				part(root, Vector3(1.65, 0.045, 0.092), Vector3(0, 0.47, - 0.15 + float(i) * 0.1), wood if i % 2 == 0 else timber_edge)
				for x in [ - 0.66, 0.66]: cylinder(root, 0.012, 0.008, Vector3(x, 0.497, - 0.15 + float(i) * 0.1), bolt)
			for i in range(3):
				part(root, Vector3(1.65, 0.1, 0.045), Vector3(0, 0.62 + float(i) * 0.12, - 0.22), wood if i % 2 == 0 else timber_edge)
			if physics: collider(root, Vector3(1.65, 0.89, 0.52), Vector3(0, 0.445, 0))
		"bin":
			cylinder(root, 0.21, 0.7, Vector3(0, 0.35, 0), metal)
			cylinder(root, 0.23, 0.055, Vector3(0, 0.72, 0), dark)
			cylinder(root, 0.22, 0.07, Vector3(0, 0.035, 0), dark)

			part(root, Vector3(0.26, 0.15, 0.035), Vector3(0, 0.6, 0.199), dark)
			part(root, Vector3(0.29, 0.035, 0.065), Vector3(0, 0.685, 0.204), zinc)
			for j in range(12):
				var angle:= TAU * float(j) / 12.0
				var rib:= part(root, Vector3(0.028, 0.42, 0.019), Vector3(sin(angle) * 0.208, 0.29, cos(angle) * 0.208), frame)
				rib.rotation.y = angle
			if physics: collider(root, Vector3(0.46, 0.75, 0.46), Vector3(0, 0.375, 0))
		"bollard":
			cylinder(root, 0.07, 0.85, Vector3(0, 0.425, 0), dark)
			cylinder(root, 0.075, 0.09, Vector3(0, 0.7, 0), white)
			cylinder(root, 0.1, 0.035, Vector3(0, 0.018, 0), zinc)
			cylinder(root, 0.079, 0.035, Vector3(0, 0.845, 0), metal)
			if physics: collider(root, Vector3(0.16, 0.85, 0.16), Vector3(0, 0.425, 0))
		"fence", "guardrail", "wall", "kerb":
			var h:= 1.15 if kind == "fence" else 0.78 if kind == "guardrail" else 1.3 if kind == "wall" else 0.12
			var depth:= 0.1 if kind == "fence" else 0.17 if kind == "guardrail" else 0.24 if kind == "wall" else 0.15
			if kind == "wall" or kind == "kerb":
				part(root, Vector3(length, h, depth), Vector3(0, h / 2, 0), concrete)
				part(root, Vector3(length, 0.025, depth + 0.025), Vector3(0, h - 0.012, 0), material("stone_top", Color("b8b4aa")))
				var seams:= mini(20, maxi(1, floori(length / 0.85)))
				for j in range(1, seams):
					part(root, Vector3(0.009, h - 0.025, 0.003), Vector3( - length / 2 + length * float(j) / float(seams), h / 2, depth / 2 + 0.002), material("stone_joint", Color("74736c")))
			else:
				for x in [ - length / 2, length / 2]:
					part(root, Vector3(0.075, h, 0.075), Vector3(x, h / 2, 0), metal)
				if kind == "fence":
					for yy in [0.18, h - 0.08]:
						part(root, Vector3(length, 0.05, 0.05), Vector3(0, yy, 0), metal)
					for j in range(1, ceili(length / 0.16)):
						part(root, Vector3(0.025, h - 0.15, 0.025), Vector3( - length / 2 + length * float(j) / float(ceili(length / 0.16)), h / 2, 0), metal)
				else:
					for yy in [h - 0.065, h - 0.215]: part(root, Vector3(length, 0.075, 0.12), Vector3(0, yy, 0.035), zinc)
					part(root, Vector3(length, 0.1, 0.045), Vector3(0, h - 0.14, 0), metal)
					for x in [ - length / 2, length / 2]:
						part(root, Vector3(0.15, 0.06, 0.12), Vector3(x, h - 0.14, 0.1), bolt)
						part(root, Vector3(0.075, 0.04, 0.008), Vector3(x, h - 0.08, 0.103), white)
			if physics: collider(root, Vector3(length, h, depth), Vector3(0, h / 2, 0))
		"sidewalk":
			part(root, Vector3(length, 0.1, width), Vector3(0, 0.05, 0), concrete)
			var slabs:= mini(30, maxi(1, ceili(length / 0.5)))
			for i in range(1, slabs): part(root, Vector3(0.009, 0.002, width), Vector3( - length / 2 + length * float(i) / float(slabs), 0.101, 0), material("slab_joint", Color("77756d")))
			var rows:= mini(8, maxi(1, ceili(width / 0.5)))
			for i in range(1, rows): part(root, Vector3(length, 0.002, 0.009), Vector3(0, 0.102, - width / 2 + width * float(i) / float(rows)), material("slab_joint", Color("77756d")))
			if physics: collider(root, Vector3(length, 0.1, width), Vector3(0, 0.05, 0))
		"zebra":

			var n:= maxi(2, floori(length / 0.85))
			for i in range(n):
				part(root, Vector3(minf(0.5, length / float(n) * 0.65), 0.006, width), Vector3( - length / 2 + length * (float(i) + 0.5) / float(n), 0.014, 0), white)
		"stop_line", "lane_dash", "lane_solid":
			if kind == "lane_dash":
				var n:= maxi(1, ceili(length / 5.0))
				for i in range(n):
					part(root, Vector3(minf(2.0, length / float(n) * 0.5), 0.006, width), Vector3( - length / 2 + length * (float(i) + 0.5) / float(n), 0.014, 0), white)
			else: part(root, Vector3(length, 0.006, width), Vector3(0, 0.014, 0), white)
		"yield", "stop", "bus_stop", "crossing_sign":
			cylinder(root, 0.035, 2.5, Vector3(0, 1.25, 0), zinc)
			cylinder(root, 0.038, 0.025, Vector3(0, 2.5, 0), dark)
			for yy in [2.22, 2.5]: part(root, Vector3(0.12, 0.035, 0.085), Vector3(0, yy, - 0.018), bolt)
			if kind == "yield":
				plaque(root, 3, 0.424, 2.36, 0.05, zinc, - PI / 2)
				plaque(root, 3, 0.42, 2.36, 0.055, red, - PI / 2)
				plaque(root, 3, 0.33, 2.36, 0.057, material("yield_yellow", Color("f6cf36")), - PI / 2)
			elif kind == "stop":
				plaque(root, 8, 0.354, 2.36, 0.05, zinc, PI / 8)
				plaque(root, 8, 0.35, 2.36, 0.055, white, PI / 8)
				plaque(root, 8, 0.32, 2.36, 0.057, red, PI / 8)
				text_label(root, "STOP", Vector3(0, 2.36, 0.06), Color.WHITE, 36)
			else:
				part(root, Vector3(0.52, 0.52, 0.036), Vector3(0, 2.36, 0), zinc)
				face(root, "d15" if kind == "bus_stop" else "d6", Vector2(0.51, 0.51), Vector3(0, 2.36, 0.019))
			if physics: collider(root, Vector3(0.09, 2.5, 0.09), Vector3(0, 1.25, 0))
		"shelter":
			for x in [-1.4, 1.4]:
				for z in [ - 0.7, 0.7]:
					part(root, Vector3(0.09, 2.3, 0.09), Vector3(x, 1.15, z), metal)
					if physics: collider(root, Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, z))
			var glass:= material("shelter_panel", Color(0.66, 0.8, 0.83, 0.3))
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.24
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			part(root, Vector3(2.8, 1.85, 0.055), Vector3(0, 1.1, - 0.7), glass)
			part(root, Vector3(3.1, 0.1, 1.65), Vector3(0, 2.33, 0), dark)
			for x in [-1.4, 1.4]:
				part(root, Vector3(0.045, 1.85, 1.38), Vector3(x, 1.12, 0), glass)
				for yy in [0.25, 2.08]: part(root, Vector3(0.07, 0.045, 1.4), Vector3(x, yy, 0), frame)

				if physics: collider(root, Vector3(0.07, 1.85, 1.35), Vector3(x, 1.12, 0))
			for yy in [0.25, 2.08]: part(root, Vector3(2.8, 0.045, 0.07), Vector3(0, yy, - 0.7), frame)
			part(root, Vector3(3.12, 0.08, 0.08), Vector3(0, 2.29, 0.82), zinc)
			part(root, Vector3(0.4, 0.58, 0.035), Vector3(1.1, 1.44, - 0.66), white)
			for i in range(6): part(root, Vector3(0.3, 0.012, 0.006), Vector3(1.1, 1.63 - float(i) * 0.065, - 0.638), dark)
			for x in [ - 0.8, 0.8]: part(root, Vector3(0.07, 0.42, 0.32), Vector3(x, 0.21, - 0.43), frame)
			part(root, Vector3(2.1, 0.1, 0.42), Vector3(0, 0.47, - 0.43), wood)
			if physics:
				collider(root, Vector3(2.8, 1.85, 0.07), Vector3(0, 1.1, - 0.7))
				collider(root, Vector3(2.1, 0.48, 0.42), Vector3(0, 0.24, - 0.43))
		"signal_car", "signal_ped":
			var ped:= kind == "signal_ped"
			var h:= 2.45 if ped else 3.55
			var colors:= [Color("ef3434"), Color("25d75c")] if ped else [Color("ef3434"), Color("ffc03b"), Color("25d75c")]
			cylinder(root, 0.06, h, Vector3(0, h / 2, 0), zinc)
			cylinder(root, 0.11, 0.08, Vector3(0, 0.04, 0), metal)
			part(root, Vector3(0.18, 0.09, 0.16), Vector3(0, h - 0.62, - 0.09), frame)
			part(root, Vector3(0.18, 0.09, 0.16), Vector3(0, h + 0.16, - 0.09), frame)
			part(root, Vector3(0.3, 0.29 * colors.size() + 0.06, 0.22), Vector3(0, h - 0.14, 0), dark)
			var lenses: Array = []
			for i in range(colors.size()):
				var yy:= h - 0.14 + (0.5 * float(colors.size() - 1) - float(i)) * 0.26
				if ped:
					var icon_mat:= face(root, "ped_red" if i == 0 else "ped_green", Vector2(0.18, 0.18), Vector3(0, yy, 0.133), true)
					icon_mat.emission_enabled = true
					icon_mat.emission = colors[i]
					icon_mat.emission_texture = icon_mat.albedo_texture
					lenses.append(icon_mat)
				else:
					lenses.append(lamp_lens(root, Vector3(0, yy, 0.13), colors[i]))

				part(root, Vector3(0.23, 0.028, 0.2), Vector3(0, yy + 0.108, 0.2), dark)
				for x in [ - 0.108, 0.108]: part(root, Vector3(0.024, 0.12, 0.18), Vector3(x, yy + 0.045, 0.19), dark)
			root.set_meta("lenses", lenses)
			set_signal(root, "red")
			if physics: collider(root, Vector3(0.15, h, 0.15), Vector3(0, h / 2, 0))
	if kind not in ["signal_car", "signal_ped"]: batch_repeated(root)
	return root

func set_signal(root: Node3D, state: String) -> void :
	var lenses: Array = root.get_meta("lenses", [])
	for i in range(lenses.size()):
		var m: StandardMaterial3D = lenses[i]
		var on:= (i == 0 and state in ["red", "red_amber"]) or (i == lenses.size() - 1 and state == "green") or (lenses.size() == 3 and i == 1 and state in ["amber", "red_amber"])
		m.albedo_color = m.emission if on else m.emission * 0.15
		m.emission_energy_multiplier = 1.1 if on else 0.0


func face(parent: Node3D, key: String, size: Vector2, pos: Vector3, dynamic: bool = false) -> StandardMaterial3D:
	var tex: Texture2D = FACE_TEXTURES[key]
	var mat: StandardMaterial3D
	if dynamic:
		mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
	else:
		mat = material("face_" + key, Color.WHITE)
	mat.albedo_texture = tex
	mat.roughness = 0.72
	var mesh_key:= "quad:" + str(size)
	if not meshes.has(mesh_key):
		var quad:= QuadMesh.new()
		quad.size = size
		meshes[mesh_key] = quad
	var n:= MeshInstance3D.new()
	n.mesh = meshes[mesh_key]
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return mat

func batch_repeated(root: Node3D) -> void :


	var groups: Dictionary = {}
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh != null and child.material_override != null:
			var key:= str(child.mesh.get_instance_id()) + ":" + str(child.material_override.get_instance_id())
			if not groups.has(key): groups[key] = []
			groups[key].append(child)
	for group in groups.values():
		if group.size() < 3: continue
		var first: MeshInstance3D = group[0]
		var mm:= MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = group.size()
		var node:= MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = first.material_override
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(group.size()):
			var child: MeshInstance3D = group[i]
			mm.set_instance_transform(i, child.transform)
			root.remove_child(child)
			child.free()
		root.add_child(node)
