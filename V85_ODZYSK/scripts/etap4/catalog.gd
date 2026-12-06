extends Node3D

const Models = preload("res://scripts/etap4/models.gd")
var models:= Models.new()
func _ready() -> void :
	var kinds:= ["lamp", "bench", "bin", "bollard", "fence", "wall", "guardrail", "kerb", "sidewalk", "zebra", "stop_line", "lane_dash", "lane_solid", "yield", "stop", "bus_stop", "crossing_sign", "shelter", "signal_car", "signal_ped"]
	for i in range(kinds.size()):
		var n: Node3D = models.make(kinds[i], 3.0, 2.0 if kinds[i] in ["zebra", "sidewalk"] else 0.15, true)
		n.position = Vector3(float(i % 5) * 5.5 - 11.0, 0, float(i / 5) * 5.5 - 8.25)

		n.position.z = float(floori(float(i) / 5.0)) * 5.5 - 8.25
		add_child(n)
		var label:= Label3D.new()
		label.text = kinds[i]
		label.font_size = 40
		label.pixel_size = 0.008
		label.position = n.position + Vector3(0, 0.35, 1.8)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)
	var heritage: Node3D = models.make("lamp", 2, 0.15, true, "heritage")
	heritage.position = Vector3(-14, 0, -8.25)
	add_child(heritage)
	models.part(self, Vector3(33, 0.15, 26), Vector3(0, - 0.08, 0), models.material("ground", Color("77816f")))
	var sun:= DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var cam:= Camera3D.new()
	add_child(cam)
	cam.position = Vector3(17, 24, 28)
	cam.look_at(Vector3(0, 0, 0))
	cam.current = true
