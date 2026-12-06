extends RefCounted

const GRAPH:= "res://assets/police_stage7/graph.json"
const CELL:= 64.0
var game: Node3D
var graph:= AStar3D.new()
var components: Array = []
var cells: Dictionary = {}
var route:= PackedInt64Array()
var cursor:= 0
var retry:= 0.0
var replan:= 0.0
var lost:= 0.0
var stopped:= 0.0
var reverse_time:= 0.0
var pending_time:= 0.0
var last_seen:= Vector3.ZERO
var contact:= false
var status:= "SPOKÓJ"
var initialized:= false
var active_crime:= false
var collision_frames: Dictionary = {}
var build_data: Dictionary = {}
var build_point:= 0
var build_edge:= 0
var ready:= false
var goal_id:= -1
var penalized:= -1

func _init(owner: Node3D) -> void :
	game = owner

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

func _load_graph() -> bool:
	if ready: return true
	if not initialized:
		initialized = true
		var data = JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
		if not data is Dictionary: return false
		build_data = data
		components = data.get("components", [])
		if components.size() != data.get("points", []).size():
			build_data.clear()
			return false
		graph.reserve_space(components.size())
	if build_data.is_empty(): return false
	var points: Array = build_data.points
	var edges: Array = build_data.edges

	var end:= mini(build_point + 1600, points.size())
	for i in range(build_point, end):
		var p:= Vector3(float(points[i][0]), 0, float(points[i][1]))
		graph.add_point(i, p)
		var cell:= _cell(p)
		if not cells.has(cell): cells[cell] = []
		cells[cell].append(i)
	build_point = end
	if build_point < points.size(): return false
	end = mini(build_edge + 2000, edges.size())
	for i in range(build_edge, end):
		var edge: Array = edges[i]
		graph.connect_points(int(edge[0]), int(edge[1]), true)
	build_edge = end
	if build_edge < edges.size(): return false
	build_data.clear()
	ready = graph.get_point_count() > 0
	return ready

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _near(p: Vector3, radius: float) -> Array:
	var result: Array = []
	var c:= _cell(p)
	var rings:= ceili(radius / CELL)
	for x in range( - rings, rings + 1):
		for z in range( - rings, rings + 1):
			for id in cells.get(c + Vector2i(x, z), []):
				if _flat(p, graph.get_point_position(id)) <= radius: result.append(id)
	return result

func _nearest(p: Vector3, component: int = -1) -> int:
	var best:= -1
	var distance:= 32.0
	for id in _near(p, 32.0):
		if component >= 0 and int(components[id]) != component: continue
		var d:= _flat(p, graph.get_point_position(id))
		if d < distance:
			distance = d
			best = id
	return best

func _loaded(p: Vector3) -> bool:
	var world = game.roads_r10029
	return is_instance_valid(world) and world.has_tile(p)

func _ray(a: Vector3, b: Vector3, mask: int = 3) -> Dictionary:
	var q:= PhysicsRayQueryParameters3D.create(a, b, mask)
	q.exclude = [game.police.get_rid()]
	return game.get_world_3d().direct_space_state.intersect_ray(q)

func _ground(p: Vector3, reference_y: float) -> Dictionary:
	if not _loaded(p): return {}

	var top:= Vector3(p.x, reference_y + 5.0, p.z)
	var hit:= _ray(top, top - Vector3(0, 12, 0), 1)
	if hit.is_empty() or hit.normal.y < 0.65: return {}
	var collider = hit.collider
	if not is_instance_valid(collider): return {}
	if not str(collider.name).begins_with("RoadPhysics"):
		if not game.terrain_r4.is_ancestor_of(collider) or not game.roads_r10029.has_road_at(p): return {}
	return hit

func _clear(p: Vector3, yaw: float) -> bool:
	var query:= PhysicsShapeQueryParameters3D.new()
	var shape:= BoxShape3D.new()
	shape.size = Vector3(2.35, 1.35, 5.25)
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 0.94, 0))
	query.collision_mask = 3
	query.exclude = [game.police.get_rid()]
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _off_camera(p: Vector3) -> bool:
	var cam: Camera3D = game.camera
	if not is_instance_valid(cam): return false
	if cam.global_position.distance_to(p) < 65.0: return false

	for offset in [Vector3.ZERO, Vector3(3, 2, 3), Vector3(-3, 2, -3), Vector3(-3, 2, 3), Vector3(3, 2, -3)]:
		if cam.is_position_in_frustum(p + offset): return false
	return true

func report_collision(collider: Object, normal_speed: float) -> void :
	if not is_instance_valid(collider) or not collider is CollisionObject3D: return
	if (int(collider.collision_layer) & 2) == 0: return
	var id:= collider.get_instance_id()
	var now:= Engine.get_physics_frames()
	var previous: int = collision_frames.get(id, -100000)
	collision_frames[id] = now
	var gap:= maxi(1, roundi(Engine.physics_ticks_per_second * 0.65))
	if collision_frames.size() > 128:
		for k in collision_frames.keys():
			if now - int(collision_frames[k]) > Engine.physics_ticks_per_second * 10: collision_frames.erase(k)
	if normal_speed >= 6.0 and now - previous > gap:
		game.report_crime("Mocna kolizja z samochodem")

func report(reason: String) -> void :
	if game.wanted_level == 0: reset()
	game.wanted_level = mini(game.wanted_level + 1, 3)
	game.wanted_escape_time = 0.0
	game.catch_timer = 0.0
	last_seen = game.active_player().global_position
	lost = 0.0
	pending_time = 0.0
	active_crime = true
	status = "ZGŁOSZENIE" if not game.police.visible else "POŚCIG"
	game._message(reason + " — zgłoszenie policji", 4.0)

func reset() -> void :
	if penalized >= 0 and graph.has_point(penalized): graph.set_point_weight_scale(penalized, 1.0)
	penalized = -1
	route.clear()
	cursor = 0
	retry = 0.0
	replan = 0.0
	lost = 0.0
	stopped = 0.0
	reverse_time = 0.0
	pending_time = 0.0
	active_crime = false
	contact = false
	goal_id = -1
	status = "SPOKÓJ"
	game.catch_timer = 0.0
	game.wanted_escape_time = 0.0
	game._set_police_active(false)

func _spawn(target: Vector3) -> bool:
	var goal:= _nearest(target)
	if goal < 0: return false
	var candidates: Array = []
	for id in _near(target, 150.0):
		if int(components[id]) != int(components[goal]): continue
		var p:= graph.get_point_position(id)
		var distance:= _flat(p, target)
		if distance < 75.0 or not _loaded(p): continue
		if not _off_camera(Vector3(p.x, target.y, p.z)): continue
		candidates.append([absf(distance - 105.0), id])
	candidates.sort_custom( func(a, b): return a[0] < b[0])
	for i in range(mini(12, candidates.size())):
		var id: int = candidates[i][1]
		var path:= graph.get_id_path(id, goal)
		if path.size() < 2: continue
		var length:= 0.0
		var ready:= true
		for j in range(path.size() - 1):
			var a:= graph.get_point_position(path[j])
			var b:= graph.get_point_position(path[j + 1])
			length += _flat(a, b)
			if length > 350.0 or not _loaded(a) or not _loaded(b):
				ready = false
				break
		if not ready: continue
		var p:= graph.get_point_position(id)
		var hit:= _ground(p, target.y)
		if hit.is_empty(): continue
		p.y = float(hit.position.y) + 0.08
		var direction:= graph.get_point_position(path[1]) - p
		var yaw:= atan2( - direction.x, - direction.z)
		if not _off_camera(p) or not _clear(p, yaw): continue
		game.police.global_position = p
		game.police.rotation.y = yaw
		game._set_police_active(true)
		route = path
		goal_id = goal
		cursor = 1
		game._update_nearby_lamps()
		return true
	return false

func _sees(target: Vector3) -> bool:
	var p: Vector3 = game.police.global_position
	if p.distance_to(target) > 85.0: return false
	var hit:= _ray(p + Vector3(0, 1.45, 0), target + Vector3(0, 1.0, 0))
	return hit.is_empty() or hit.get("collider") == game.active_player()

func _plan(target: Vector3) -> void :
	var start:= _nearest(game.police.global_position)
	if start < 0: return
	var goal:= _nearest(target, int(components[start]))
	if goal < 0:
		route.clear()
		return
	if goal == goal_id and cursor < route.size() and penalized < 0: return
	var path:= graph.get_id_path(start, goal)
	if path.is_empty(): return

	route = path
	goal_id = goal
	if penalized >= 0:
		graph.set_point_weight_scale(penalized, 1.0)
		penalized = -1
	cursor = 0 if _flat(game.police.global_position, graph.get_point_position(start)) > 3.0 else 1

func _drive(delta: float) -> void :
	var car: CharacterBody3D = game.police
	var p:= car.global_position
	if not _loaded(p):
		game.police_speed = 0.0
		car.velocity = Vector3.ZERO
		return
	while cursor < route.size() and _flat(p, graph.get_point_position(route[cursor])) < 2.8:
		cursor += 1
	var wish:= 0.0
	var steer:= 0.0
	var target: Vector3 = p
	if cursor < route.size():
		target = graph.get_point_position(route[cursor])
		if _loaded(target) and _loaded(p):
			var d:= target - p
			var yaw:= atan2( - d.x, - d.z)
			steer = wrapf(yaw - car.rotation.y, - PI, PI)
			var next_yaw:= car.rotation.y + clampf(steer, - delta * 1.65, delta * 1.65)
			if _clear(p, next_yaw): car.rotation.y = next_yaw
			wish = (22.0 + 2.5 * game.wanted_level) * float(car.get_node("VehicleDamage").power_factor())
			wish *= clampf(1.0 - absf(steer) / 1.4, 0.0, 1.0)
			if absf(steer) > 0.55: wish = minf(wish, 5.5)
			if cursor + 1 < route.size():
				var next:= graph.get_point_position(route[cursor + 1]) - target
				var angle:= absf(wrapf(atan2( - next.x, - next.z) - yaw, - PI, PI))
				if angle > 0.45 and _flat(p, target) < 12.0: wish = minf(wish, 6.0)
			if cursor == route.size() - 1: wish = minf(wish, maxf(0.0, _flat(p, target) * 0.85))
	var forward:= - car.global_basis.z.normalized()
	var hit:= _ray(p + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0) + forward * (4.0 + maxf(game.police_speed, 0.0) * 0.65))
	if not hit.is_empty(): wish = minf(wish, maxf(0.0, (p.distance_to(hit.position) - 3.4) * 1.3))
	var player_distance:= p.distance_to(game.active_player().global_position)
	if player_distance < 7.0 and contact: wish = minf(wish, maxf(0.0, (player_distance - 4.0) * 1.5))
	if reverse_time > 0.0:
		reverse_time -= delta
		wish = -2.0 if _ray(p + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0) - forward * 5.0).is_empty() else 0.0
	var old: float = game.police_speed
	game.police_speed = move_toward(old, wish, delta * (10.0 if wish < old else 5.0))
	car.velocity = forward * game.police_speed + Vector3(0, -2, 0)
	var attempted:= car.velocity
	car.move_and_slide()
	car.get_node("VehicleDamage").collect_contacts(attempted)
	var actual:= Vector2(car.get_real_velocity().x, car.get_real_velocity().z).length()
	car.get_node("VehicleDetails").update_motion(delta, actual, - clampf(steer, -1.0, 1.0), wish < old or wish == 0.0)
	if cursor < route.size() and actual < 0.6 and player_distance > 9.0:
		stopped += delta
	else: stopped = 0.0
	if stopped > 3.0:
		stopped = 0.0
		reverse_time = 0.8
		if penalized >= 0: graph.set_point_weight_scale(penalized, 1.0)
		if cursor < route.size():
			penalized = route[cursor]
			graph.set_point_weight_scale(penalized, 8.0)
		replan = 0.0

func tick(delta: float) -> void :
	if game.wanted_level <= 0:
		if active_crime or game.police.visible: reset()
		return
	var target: Vector3 = game.active_player().global_position
	if not game.police.visible:
		pending_time += delta
		retry -= delta
		var graph_ready:= _load_graph()
		if retry <= 0.0 and graph_ready:
			retry = 1.0
			if _spawn(target):
				status = "POŚCIG"
				last_seen = target
				lost = 0.0
				pending_time = 0.0
				return
		status = "PATROL W DRODZE"

		if pending_time >= 25.0:
			game.wanted_level -= 1
			pending_time = 0.0
			if game.wanted_level == 0:
				reset()
				game._message("Poszukiwania zakończone")
		return
	contact = _sees(target)
	if contact:
		last_seen = target
		lost = 0.0
	else: lost += delta
	replan -= delta
	if replan <= 0.0 and reverse_time <= 0.0:
		replan = 0.85
		_plan(last_seen)
	_drive(delta)
	var distance: float = game.police.global_position.distance_to(target)
	var player_speed: float = game.active_player().get_real_velocity().length()
	var police_velocity: Vector3 = game.police.get_real_velocity()
	var relative: float = (police_velocity - game.active_player().get_real_velocity()).length()
	if contact and distance < 6.0 and player_speed < 2.0 and relative < 2.5:
		game.catch_timer += delta
	else: game.catch_timer = 0.0
	if game.catch_timer >= 4.0:
		reset()
		game._busted()
		return
	if game.catch_timer > 0.0: status = "ZATRZYMANIE %d s" % ceili(4.0 - game.catch_timer)
	elif contact: status = "POŚCIG"
	else: status = "SZUKAJĄ CIĘ"
	if (lost > 4.0 and distance > 55.0) or lost > 20.0:
		game.wanted_escape_time += delta
		status = "UCIECZKA %d s" % maxi(0, ceili(12.0 - game.wanted_escape_time))
		if game.wanted_escape_time >= 12.0:
			game.wanted_level -= 1
			game.wanted_escape_time = 0.0
			if game.wanted_level == 0:
				reset()
				game._message("Udało się zgubić policję")
	else: game.wanted_escape_time = 0.0

	if game.police.visible and not _loaded(game.police.global_position):
		if _off_camera(game.police.global_position):
			game._set_police_active(false)
			pending_time = 0.0
			retry = 1.0
