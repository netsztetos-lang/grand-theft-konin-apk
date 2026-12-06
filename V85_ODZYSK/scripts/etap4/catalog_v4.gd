extends Node3D
const Models = preload("res://scripts/etap4/models.gd")
const Wear = preload("res://scripts/etap4/details_v4.gd")
func _ready() -> void :
	var m:= Models.new()
	m.part(self, Vector3(17, 0.16, 10), Vector3(0, - 0.085, 0), m.material("v4_lab_ground", Color("777675")))
	for i in range(Wear.KINDS.size()):
		var k: String = Wear.KINDS[i]
		var pos:= Vector3((i % 4) * 4.0 - 6.0, 0, floori(float(i) / 4.0) * 4.0 - 2.0)
		var n: Node3D = m.make(k, 1.4, 0.7, true)
		if k in Wear.MOUNTED:
			m.part(self, Vector3(1.7, 1.0, 0.2), pos + Vector3(0, 0.5, - 0.1), m.material("v4_lab_wall", Color("b0a89b")))
			pos.y = 0.5
		n.position = pos
		add_child(n)
		var label:= Label3D.new()
		label.text = k
		label.position = Vector3(pos.x, 0.16, pos.z + 1.15)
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
	cam.position = Vector3(6, 10, 12)
	cam.look_at(Vector3.ZERO)
	cam.current = true
