extends Node3D
const Models = preload("res://scripts/etap4/models.gd")
const Details = preload("res://scripts/etap4/details_v3.gd")
@export var night:= false
func _ready() -> void :
	var m:= Models.new()
	for i in range(Details.KINDS.size()):
		var k: String = Details.KINDS[i]
		var n: Node3D = m.make(k, 2.0, 1.4, true)
		n.position = Vector3((i % 4) * 3.1 - 4.65, 0, floori(float(i) / 4.0) * 3.0 - 1.5)
		add_child(n)
		var label:= Label3D.new()
		label.text = k
		label.position = n.position + Vector3(0, 0.25, 1.2)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 36
		label.pixel_size = 0.005
		add_child(label)
	for i in range(2):
		var lamp: Node3D = m.make("lamp", 2, 0.15, false, "heritage" if i == 0 else "default")
		lamp.position = Vector3(-2.5 + i * 5.0, 0, -4.0)
		add_child(lamp)
	Details.set_night(m, 1.0 if night else 0.0)
	m.part(self, Vector3(15, 0.1, 12), Vector3(0, - 0.055, 0), m.material("v3_lab_ground", Color("777675")))
	var sun:= DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 0.15 if night else 1.15
	add_child(sun)
	var cam:= Camera3D.new()
	add_child(cam)
	cam.position = Vector3(7, 10, 12)
	cam.look_at(Vector3(0, 0.6, -1))
	cam.current = true
