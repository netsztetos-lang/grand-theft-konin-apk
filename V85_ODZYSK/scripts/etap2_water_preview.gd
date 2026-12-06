extends Node3D
@export var water_id: String = ""
func _ready() -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/etap2/water_flat_preview.json"))
	if not data is Array: return
	for r in data:
		if str(r.id) != water_id: continue
		var st:= SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if r.triangles.size() < 3 or r.triangles.size() % 3 != 0: return
		for raw in r.triangles:
			var p:= Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z) * 0.2)
			st.add_vertex(p)
		var m:= MeshInstance3D.new()
		m.mesh = st.commit()
		var mat:= ShaderMaterial.new()
		mat.shader = preload("res://scripts/etap2_water.gdshader")
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		return
