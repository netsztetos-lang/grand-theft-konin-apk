extends Node3D
const Models = preload("res://scripts/etap4/models.gd")
const Heritage = preload("res://scripts/etap4/details_v5.gd")
func _ready() -> void :
	var m:= Models.new()
	m.part(self, Vector3(22, 0.18, 12), Vector3(0, - 0.09, 0), m.material("v5_catalog_ground", Color("777675")))
	for i in range(Heritage.KINDS.size()):
		var kind: String = Heritage.KINDS[i]
		var n: Node3D = m.make(kind, 2.4, 1.2, true, "rise_45cm" if kind == "stair_rail" else "default")
		n.position = Vector3((i % 4) * 5.0 - 7.5, 0, floori(float(i) / 4.0) * 5.0 - 2.5)
		add_child(n)
		var label:= Label3D.new()
		label.text = kind
		label.position = n.position + Vector3(0, 0.15, 1.8)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 32
		label.pixel_size = 0.007
		add_child(label)
	var sun:= DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var cam:= Camera3D.new()
	add_child(cam)
	cam.position = Vector3(9, 13, 16)
	cam.look_at(Vector3.ZERO)
	cam.current = true
