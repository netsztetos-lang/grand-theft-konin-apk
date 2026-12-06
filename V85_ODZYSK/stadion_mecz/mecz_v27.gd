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
# V23: optional nearby models. The original catalogue remains fallback.
const V23_MAX_PLAYERS := 7
var v23_players := {}
var v23_pose_indices := {}
var v23_fans := {}
var v23_selected := {}
var v23_crowd_near := false
var v23_attempted := false
# V26A: distance-driven gait and existing kick/save blend shapes.
var v26_gait_phase: Array[float] = []
var v26_pose_dt := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = CENTER
	rotation.y = deg_to_rad(-62.024458)
	v26_gait_phase.resize(23)
	v26_gait_phase.fill(0.0)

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
			v23_refresh(cam)
			v24_refresh_shadows(cam)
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
	v26_pose_dt = 0.0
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
	v23_players.clear()
	v23_pose_indices.clear()
	v23_fans.clear()
	v23_selected.clear()
	v23_crowd_near = false
	v23_attempted = false
	v26_pose_dt = 0.0
	v26_gait_phase.fill(0.0)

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
	v26_pose_dt = delta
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
		if v23_selected.has(k):
			var speed := Vector2(motion.x,motion.z).length() / maxf(float(b.duration),.01)
			var action := 0
			var action_weight := 0.0
			if k == int(a.owner) and b.kind in ["pass","cross","home_goal","away_goal"]:
				action = 7
				action_weight = maxf(0.0,1.0-absf(flight-.12)/.20)*smoothstep(.15,.55,t)
			if k in [0,11] and b.kind == "save":
				var keeper := 0 if target.distance_squared_to(xyz(b.players[0])) < target.distance_squared_to(xyz(b.players[11])) else 11
				if k == keeper:
					action = 8
					action_weight = sin(PI*clampf((flight-.15)/.85,0.0,1.0))
			v26_pose(obj,k,speed,action,action_weight)
		elif do_pose or obj.mesh == v23_players.get(k):
			var kit := 0 if k<11 else 1
			if k == 0: kit = 2
			if k == 11: kit = 3
			var stride := (new_pose + k) % 6 if motion.length_squared()>.55 else 0
			obj.mesh = avatar("kit_%d_%d" % [kit,stride])
	referee.position = Vector3(ball_at.x*.52,.015,ball_at.z*.45-8.0)
	face(referee,ball_at-referee.position)
	if v23_selected.has(22):
		v26_pose(referee,22,Vector2(target.x-origin.x,target.z-origin.z).length()*.48/maxf(float(b.duration),.01),0,0.0)
	elif do_pose or referee.mesh == v23_players.get(22):
		referee.mesh = avatar("kit_4_%d" % (new_pose%6))
	if do_pose:
		pulse = new_pose
		for k in groups.size():
			var phase := floori((pose_time + float(k)*.37)/(.63 + float(k%3)*.21)) + k
			var key := "fan_%d_%d" % [k,phase%3]
			groups[k].multimesh.mesh = v23_fans[key] if v23_crowd_near and v23_fans.has(key) else avatar(key)
	var live := "GOL!" if b.kind=="reset" and t<.44 else "%02d′" % mini(90,1+int(clock*CLOCK_SCALE/60))
	var title := "GÓRNIK KONIN   %d : %d   KKS KALISZ\n%s" % [home_goals,away_goals,live]
	if title!=label_cache:
		board.text=title
		label_cache=title

# Imported GLBs are local res:// assets, not remote update code.
func v23_catalog(path: String) -> Dictionary:
	var found := {}
	var scene := _load_glb_scene(path, FileAccess.get_file_as_bytes(path))
	if scene == null: return found
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part != null and part.mesh is ArrayMesh: found[String(part.name)] = part.mesh
	scene.free()
	return found

func v23_load() -> void:
	v23_attempted = true
	var imported := v23_catalog(DIR+"players_v23.glb")
	for k in range(23):
		var mesh := imported.get("player_%02d_morph" % k) as ArrayMesh
		var expected := 8 if k in [0,11] else 7
		if mesh == null or mesh.get_blend_shape_count() != expected:
			continue
		var indices := PackedInt32Array()
		for pose in range(1,expected+1):
			var idx := -1
			for i in range(mesh.get_blend_shape_count()):
				if String(mesh.get_blend_shape_name(i)) == "pose_%d" % pose:
					idx = i
			if idx < 0:
				break
			indices.append(idx)
		if indices.size() == expected:
			v23_players[k] = mesh
			v23_pose_indices[k] = indices
	var imported_fans := v23_catalog(DIR+"fans_v23_light.glb")
	for k in range(6):
		for p in range(3):
			var key := "fan_%d_%d" % [k,p]
			if imported_fans.has(key):
				v23_fans[key] = imported_fans[key]

func v23_refresh(cam: Camera3D) -> void:
	if cam == null or not is_instance_valid(match_root):
		return
	if not v23_attempted and cam.global_position.distance_to(global_position) < 110.0:
		v23_load()
	var next := {}
	var candidates: Array = []
	for k in range(23):
		if not v23_players.has(k):
			continue
		var obj := referee if k == 22 else players[k]
		if not is_instance_valid(obj):
			continue
		var distance := cam.global_position.distance_to(obj.global_position)
		if distance < (34.0 if v23_selected.has(k) else 28.0):
			candidates.append([distance,k])
	candidates.sort_custom(func(a,b): return a[0] < b[0])
	for i in range(mini(V23_MAX_PLAYERS,candidates.size())):
		next[candidates[i][1]] = true
	var crowd_near := cam.global_position.distance_to(to_global(Vector3(0,1,40))) < (45.0 if v23_crowd_near else 35.0)
	if next != v23_selected or crowd_near != v23_crowd_near:
		pulse = -1
	v23_selected = next
	v23_crowd_near = crowd_near

func v26_pose(obj: MeshInstance3D,k: int,speed: float,action: int,action_weight: float) -> void:
	var mesh: ArrayMesh = v23_players[k]
	var order: PackedInt32Array = v23_pose_indices[k]
	if obj.mesh != mesh:
		obj.mesh = mesh
	# Existing morph gait samples: 1–6, kick 7, keeper save 8.
	var gait_weight := smoothstep(.18,1.7,speed)
	var hz := clampf(speed/.55,0.0,10.5)
	v26_gait_phase[k] = fposmod(v26_gait_phase[k]+v26_pose_dt*hz,6.0)
	var cycle := v26_gait_phase[k]
	var a := floori(cycle)
	var b := (a+1)%6
	var w := cycle-float(a)
	var act := clampf(action_weight,0.0,1.0) if action > 6 and action <= order.size() else 0.0
	for i in range(order.size()):
		var weight := 0.0
		if i == a:
			weight = (1.0-w)*gait_weight*(1.0-act)
		elif i == b:
			weight = w*gait_weight*(1.0-act)
		elif i == action-1:
			weight = act
		obj.set_blend_shape_value(order[i],weight)

# V24: optional, explicitly enabled by the world integration after applying light.
var v24_shadow_enabled := false
var v24_max_casters := 8
var v24_actor_range := 32.0

func v24_set_shadow_budget(enabled: bool, max_casters: int = 8, distance: float = 32.0) -> void:
	v24_shadow_enabled = enabled
	v24_max_casters = clampi(max_casters, 0, 8)
	v24_actor_range = clampf(distance, 0.0, 40.0)
	v24_refresh_shadows(get_viewport().get_camera_3d())

func v24_refresh_shadows(cam: Camera3D) -> void:
	if not is_instance_valid(match_root):
		return
	var actors: Array[MeshInstance3D] = []
	for obj in players:
		if is_instance_valid(obj):
			actors.append(obj)
	if is_instance_valid(referee):
		actors.append(referee)
	if is_instance_valid(ball):
		actors.append(ball)
	var candidates: Array = []
	for obj in actors:
		var was_on := obj.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if v24_shadow_enabled and is_instance_valid(cam):
			var d := cam.global_position.distance_to(obj.global_position)
			if d < v24_actor_range + (4.0 if was_on else 0.0):
				candidates.append([d, obj])
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	for i in range(mini(v24_max_casters, candidates.size())):
		var obj := candidates[i][1] as MeshInstance3D
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Crowd remains OFF until a device benchmark justifies casting shadows.


func _load_glb_scene(path: String, data: PackedByteArray) -> Node3D:
	# Read raw GLB bytes in exported APK/PCK; keep embedded textures.
	if not data.is_empty():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if state.has_method("set_handle_binary_image_mode"):
			state.call("set_handle_binary_image_mode", 3)
		elif state.has_method("set_handle_binary_image"):
			state.call("set_handle_binary_image", 3)
		if doc.append_from_buffer(data, path.get_base_dir(), state) == OK:
			var generated := doc.generate_scene(state)
			if generated is Node3D:
				return generated as Node3D
			if generated != null:
				generated.free()
		# Try the file API separately with a fresh state.
		doc = GLTFDocument.new()
		state = GLTFState.new()
		if state.has_method("set_handle_binary_image_mode"):
			state.call("set_handle_binary_image_mode", 3)
		elif state.has_method("set_handle_binary_image"):
			state.call("set_handle_binary_image", 3)
		if doc.append_from_file(path, state, 0, path.get_base_dir()) == OK:
			var generated := doc.generate_scene(state)
			if generated is Node3D:
				return generated as Node3D
			if generated != null:
				generated.free()
	# Imported scene fallback for a future normal Godot export.
	if ResourceLoader.exists(path, "PackedScene"):
		var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
		if packed != null:
			var instance := packed.instantiate()
			if instance is Node3D:
				return instance as Node3D
			if instance != null:
				instance.free()
	return null
