extends Node3D

const FRONT = preload("res://assets/konin_pkp_025.glb")

func _ready() -> void :
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pkp_station_local.json"))
	var origin: Array = data["origin"]
	var model: Node3D = FRONT.instantiate()
	model.name = "Dworzec PKP Konin - zespol 0.25"
	add_child(model)
	model.position = Vector3(float(origin[0]), 0.0, float(origin[2]))
	_collision("Bryla PKP - kolizja zewnetrzna", data["station_collision"], float(data["station_height_estimated"]))
	for key in data["retail_buildings_024"]:
		var retail: Dictionary = data["retail_buildings_024"][key]
		_collision("Kolizja galerii " + str(key), retail["triangles"], float(retail["height"]))


func _p(p: Array, h: float) -> Vector3:
	return Vector3(float(p[0]), h, - float(p[1]))

func _mat(color: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = tex
	m.roughness = 0.88
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _collision(label: String, triangles: Array, h: float) -> void :
	var body:= StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for triangle in triangles:
		var points:= PackedVector3Array()
		var center:= Vector3.ZERO
		for p in triangle:
			center += _p(p, 0.0) / 3.0
		for p in triangle:
			points.append(_p(p, 0.0) - center)
			points.append(_p(p, h) - center)
		var shape:= ConvexPolygonShape3D.new()
		shape.points = points
		var c:= CollisionShape3D.new()
		c.shape = shape
		c.position = center
		body.add_child(c)

func _mesh_vertex(st: SurfaceTool, p: Vector3, normal: Vector3, uv: Vector2) -> void :
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(p)

func _finish(st: SurfaceTool, label: String, mat: Material) -> void :
	var mesh:= st.commit()
	if mesh == null or mesh.get_surface_count() == 0: return
	var inst:= MeshInstance3D.new()
	inst.name = label
	inst.mesh = mesh
	inst.material_override = mat
	add_child(inst)

func _paving(kind: String, points: Array) -> void :
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var is_walk:= kind.contains("walk") or kind.contains("pedestrian")
	var h:= 0.03
	if is_walk: h = 0.065
	for p in points:
		var v:= _p(p, h)
		_mesh_vertex(st, v, Vector3.UP, Vector2(v.x, v.z) * 0.42)
	var tex: Texture2D = preload("res://assets/asphalt_01.jpg")
	if is_walk or kind.contains("paving"): tex = preload("res://assets/sidewalk_rose.jpg")
	elif kind.contains("sett"): tex = preload("res://assets/cobblestone_pavement.jpg")
	_finish(st, "PKP nawierzchnia " + kind, _mat(Color(0.87, 0.87, 0.85), tex))
