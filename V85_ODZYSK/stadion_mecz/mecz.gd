extends Node3D

const CENTER := Vector3(-1234.04764, 0, 28.67842)
const DIR := "res://stadion_mecz/"
const CLOCK_SCALE := 9.0
var match_root: Node3D
var catalog: MeshLibrary
var mesh_by_name := {}
var frames: Array
var players: Array[MeshInstance3D] = []
var groups: Array[MultiMeshInstance3D] = []
var referee: MeshInstance3D
var ball: MeshInstance3D
var board: Label3D
var chant: AudioStreamPlayer3D
var cheer: AudioStreamPlayer3D
var step := 1
var elapsed := 0.0
var clock := 0.0
var refresh_time := 0.0
var pose_time := 0.0
var pulse := -1
var mirror := 1.0
var home_goals := 0
var away_goals := 0
var label_cache := ""
var disabled := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = CENTER
	rotation.y = deg_to_rad(-62.024458)

func _process(delta: float) -> void:
	if disabled:
		return
	refresh_time -= delta
	if refresh_time <= 0.0:
		refresh_time = .5
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.global_position.distance_to(CENTER) > 400.0:
			if is_instance_valid(match_root):
				unload_match()
			return
		if not is_instance_valid(match_root) and cam.global_position.distance_to(CENTER) < 325.0:
			create_match()
	if is_instance_valid(match_root):
		advance(delta)

func avatar(key: String) -> Mesh:
	return mesh_by_name[key]

func actor() -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match_root.add_child(obj)
	return obj

func create_match() -> void:
	var layout = JSON.parse_string(FileAccess.get_file_as_string(DIR+"match.json"))
	catalog = load(DIR+"players.res") as MeshLibrary
	if catalog == null or not layout is Dictionary:
		disabled = true
		push_error("Stadion: brak danych meczu")
		return
	frames = layout.frames
	for id in catalog.get_item_list():
		var mesh := catalog.get_item_mesh(id)
		for surface in range(mesh.get_surface_count()):
			var material := mesh.surface_get_material(surface) as StandardMaterial3D
			if material:
				material.vertex_color_use_as_albedo = true
		mesh_by_name[catalog.get_item_name(id)] = mesh
	match_root = Node3D.new()
	match_root.name = "Gornik_KKS"
	add_child(match_root)
	for k in range(22):
		players.append(actor())
	referee = actor()
	ball = actor()
	ball.mesh = avatar("football")
	make_stand(layout.crowd)
	make_board()
	chant = audio("doping", true, 1)
	cheer = audio("reakcja", false, 2)
	chant.play(fmod(clock, chant.stream.get_length()))
	pulse = -1
	label_cache = ""
	update_actors()

func unload_match() -> void:
	match_root.queue_free()
	match_root = null
	players.clear()
	groups.clear()
	mesh_by_name.clear()
	catalog = null
	frames = []

func audio(file: String, loop: bool, volume: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	var stream := AudioStreamOggVorbis.load_from_file(DIR+file+".ogg")
	stream.loop = loop
	voice.stream = stream
	voice.position = Vector3(0,2.1,40)
	voice.unit_size = 34.0
	voice.max_distance = 290
	voice.volume_db = volume
	voice.max_db = 0.0
	match_root.add_child(voice)
	return voice

func make_stand(seats: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1042
	for k in range(6):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = avatar("fan_%d_0" % k)
		var count := ceili((seats.size()-k)/6.0)
		mm.instance_count = count
		for i in range(count):
			var seat: Array = seats[i*6+k]
			var basis_fan := Basis(Vector3.UP,rng.randf_range(-.24,.24)).scaled(Vector3.ONE*rng.randf_range(.89,1.08))
			# Feet are on the terrace just in front of each measured seat top.
			mm.set_instance_transform(i,Transform3D(basis_fan,Vector3(seat[0],seat[1]-.31,seat[2]-.16)))
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match_root.add_child(group)
		groups.append(group)

func make_board() -> void:
	var panel := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(12.5,2.8,.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#142332")
	slab.material = mat
	panel.mesh = slab
	panel.position = Vector3(48,3,-38)
	match_root.add_child(panel)
	for u in [-4.6,4.6]:
		var post := MeshInstance3D.new()
		var column := BoxMesh.new()
		column.size = Vector3(.16,2,.16)
		column.material = mat
		post.mesh = column
		post.position = panel.position + Vector3(u,-2.1,0)
		match_root.add_child(post)
	board = Label3D.new()
	board.pixel_size = .008
	board.font_size = 65
	board.outline_size = 0
	board.modulate = Color("#f0f3db")
	board.position = panel.position + Vector3(0,0,.112)
	match_root.add_child(board)

func advance(delta: float) -> void:
	clock += delta
	pose_time += delta
	elapsed += delta
	while elapsed >= float(frames[step].duration):
		elapsed -= float(frames[step].duration)
		var event: String = frames[step].kind
		if event == "home_goal":
			home_goals += 1
			cheer.volume_db = 2
			cheer.play()
		elif event == "away_goal":
			away_goals += 1
			cheer.volume_db = -6
			cheer.play()
		step += 1
		if step == frames.size():
			step = 1
			if clock * CLOCK_SCALE >= 5400.0:
				clock = 0.0
				home_goals = 0
				away_goals = 0
	update_actors()

func xyz(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2])*mirror)

func face(obj: Node3D, d: Vector3) -> void:
	if d.x*d.x+d.z*d.z > .002:
		obj.rotation.y = atan2(-d.x,-d.z)

func update_actors() -> void:
	var a: Dictionary = frames[step-1]
	var b: Dictionary = frames[step]
	var t := clampf(elapsed / float(b.duration),0,1)
	var new_pose := floori(pose_time*6.4)
	var do_pose := new_pose != pulse
	var origin := xyz(a.ball)
	var target := xyz(b.ball)
	var flight := t
	if b.kind == "reset":
		# Allow the goal to register, then return the ball to the centre spot.
		flight = smoothstep(.30,.87,t)
	elif b.kind not in ["carry","tackle"]:
		# Let the ball-carrier settle before playing a brisk pass.
		var speed: float = 24.0 if b.kind.ends_with("goal") else 17.0
		var share := clampf(origin.distance_to(target)/(speed*float(b.duration)),.22,1)
		flight = clampf((t-1+share)/share,0,1)
	var ball_at := origin.lerp(target,flight)
	var loft := .06
	if b.kind=="cross": loft = 2.5
	elif b.kind=="save" or b.kind.ends_with("goal"): loft = .96
	elif b.kind=="pass": loft = .26
	ball_at.y += .116 + sin(PI*flight)*loft
	ball.position = ball_at
	ball.rotation.z = -fmod(ball_at.x/.112,TAU)
	for k in range(22):
		var from := xyz(a.players[k])
		var to := xyz(b.players[k])
		# The previous carrier holds position during the pass wind-up.
		var progress := t
		if k==int(a.owner) and b.kind not in ["carry","tackle","reset"]:
			progress = flight
		var obj := players[k]
		obj.position = from.lerp(to,progress)
		var motion := to-from
		face(obj,motion if motion.length_squared()>.8 else ball_at-obj.position)
		if do_pose:
			var kit := 0 if k<11 else 1
			if k == 0: kit = 2
			if k == 11: kit = 3
			var stride := (new_pose + k) % 6 if motion.length_squared()>.55 else 0
			obj.mesh = avatar("kit_%d_%d" % [kit,stride])
	referee.position = Vector3(ball_at.x*.52,.015,ball_at.z*.45-8.0)
	face(referee,ball_at-referee.position)
	if do_pose:
		referee.mesh = avatar("kit_4_%d" % (new_pose%6))
		pulse = new_pose
		for k in groups.size():
			var phase := floori(pose_time/(.245 if k%2 else .49)) + k
			groups[k].multimesh.mesh = avatar("fan_%d_%d" % [k,phase%3])
	var live := "GOL!" if b.kind=="reset" and t<.44 else "%02d′" % mini(90,1+int(clock*CLOCK_SCALE/60))
	var title := "GÓRNIK KONIN   %d : %d   KKS KALISZ\n%s" % [home_goals,away_goals,live]
	if title!=label_cache:
		board.text=title
		label_cache=title
