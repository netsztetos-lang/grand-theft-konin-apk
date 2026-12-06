extends Node3D

const RING = preload("res://assets/missions/mission08_phone.wav")
const WALK = preload("res://scripts/walk_visual.gd")
const START:= Vector3(-13.82, 0, -84.08)
const PICKUP:= Vector3(-7.4, 0, -46.0)
const SHOP:= Vector3(-13.2, 0, -45.9)
const SAFE:= Vector3(-11, 0, 46)
const SPAWNS:= [Vector3(-10, 0, -65), Vector3(-9, 0, -56), Vector3(-4, 0, -26)]
enum State{IDLE, PICKUP, BOARD, CHASE, DROP, ENDING, FAILED, DONE}
var state: State = State.IDLE
var game: Node3D
var buddy: CharacterBody3D
var pursuer: CharacterBody3D
var men: Array[CharacterBody3D] = []
var ride: CharacterBody3D
var marker: Node3D
var caption: Label3D
var subtitle:= ""
var subtitle_time:= 0.0
var elapsed:= 0.0
var escape_time:= 0.0
var caught_time:= 0.0
var away_time:= 0.0
var sample_time:= 0.0
var chase_speed:= 0.0
var trail: Array[Vector3] = []
var failure:= ""
var completed:= false
var offered:= false
var pickup_time:= 0.0
var stuck_time:= 0.0
var reverse_time:= 0.0
var ring_player: AudioStreamPlayer
var phone_cooldown:= 0.0
var pursuit_gap:= 0.0
var boarding_side:= 1.0
var seated:= false
var ending_target:= Vector3.ZERO

func _ready() -> void :
	ring_player = AudioStreamPlayer.new()
	ring_player.stream = RING
	ring_player.volume_db = -13.0
	add_child(ring_player)
	marker = Node3D.new()
	marker.name = "Mission08Waypoint"
	add_child(marker)
	var ring:= MeshInstance3D.new()
	var mesh:= TorusMesh.new()
	mesh.inner_radius = 1.8
	mesh.outer_radius = 2.0
	ring.mesh = mesh
	var mat:= StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffd05a")
	ring.material_override = mat
	ring.position.y = 0.25
	marker.add_child(ring)
	caption = Label3D.new()
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.font_size = 48
	caption.pixel_size = 0.012
	caption.outline_size = 10
	caption.position.y = 2.8
	marker.add_child(caption)
	_refresh_marker()

func distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, game.terrain_r4.height_at(p.x, p.z) + 0.12, p.z)

func goal() -> Variant:
	if seated and state in [State.BOARD, State.CHASE, State.DROP] and is_instance_valid(ride) and (game.on_foot or game.car != ride):
		return ride.global_position
	match state:
		State.IDLE: return START if not completed else null
		State.PICKUP, State.BOARD: return PICKUP
		State.DROP: return SAFE
	return null

func objective() -> String:
	match state:
		State.IDLE: return "Telefon od kumpla — odbierz" if offered and not completed else ""
		State.PICKUP: return "Wsiądź do auta i jedź pod Rossmanna" if game.on_foot else "Zatrzymaj się przy znaczniku sklepu"
		State.BOARD: return "Poczekaj, aż kumpel wsiądzie"
		State.CHASE: return "Wróć do auta z kumplem! • %d s" % ceili(12.0 - away_time) if game.on_foot or game.car != ride else "Zgub pościg • %d m" % int(pursuit_gap)
		State.DROP: return "Wróć do auta z kumplem! • %d s" % ceili(12.0 - away_time) if game.on_foot or game.car != ride else "Odwieź kumpla na starówkę"
		State.ENDING: return "Szybkie zakupy — finał"
		State.FAILED: return failure
		State.DONE: return "MISJA UKOŃCZONA — swobodna gra"
	return ""

func action_label() -> String:
	if state == State.IDLE and offered: return "ODBIERZ"
	if state == State.FAILED: return "PONÓW"
	if state == State.DONE: return "ZAMKNIJ"
	return ""

func action() -> void :
	if state == State.IDLE and offered and distance(game.active_player().global_position, START) <= 25.0 and game.wanted_level == 0:
		_begin()
	elif state == State.FAILED:
		_cleanup()
		offered = false
		_set_state(State.IDLE)
	elif state == State.DONE:
		_set_state(State.IDLE)

func cancel() -> void :
	if state in [State.PICKUP, State.BOARD, State.CHASE, State.DROP]:
		_cleanup()
		offered = false
		_set_state(State.IDLE)
		_say("Misja anulowana. Wróć do punktu startu.", 3.0)
	elif state == State.FAILED:
		_set_state(State.IDLE)

func _say(line: String, seconds: float = 4.0) -> void :
	subtitle = line
	subtitle_time = seconds

func _set_state(next: State) -> void :
	state = next
	elapsed = 0.0
	_refresh_marker()

func _refresh_marker() -> void :
	if not is_instance_valid(marker): return
	var p = goal()
	marker.visible = p != null
	if p != null:
		marker.global_position = ground(p)
		if seated and is_instance_valid(ride) and (game.on_foot or game.car != ride):
			caption.text = "WRÓĆ DO AUTA"
		else:
			caption.text = "TELEFON" if state == State.IDLE else ("ODBIÓR" if state in [State.PICKUP, State.BOARD] else "BEZPIECZNY PUNKT")

func _begin() -> void :
	_cleanup()
	ring_player.stop()
	offered = false
	buddy = _actor("Kumpel", SHOP, true)
	_set_state(State.PICKUP)
	_say("Kumpel: Masz chwilę? Podjedź pod Rossmanna.", 5.0)

func _actor(label: String, p: Vector3, bag: bool = false) -> CharacterBody3D:
	var body:= CharacterBody3D.new()
	body.name = label
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = 0.45
	var shape:= CollisionShape3D.new()
	var capsule:= CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var visual = WALK.new()
	visual.name = "WalkerVisual"
	body.add_child(visual)
	if bag:
		var prop:= MeshInstance3D.new()
		var box:= BoxMesh.new()
		box.size = Vector3(0.26, 0.32, 0.18)
		prop.mesh = box
		var material:= StandardMaterial3D.new()
		material.albedo_color = Color("c4a47b")
		prop.material_override = material
		prop.position = Vector3(0.3, 0.75, - 0.1)
		for x in [ - 0.065, 0.065]:
			var handle:= MeshInstance3D.new()
			var h:= TorusMesh.new()
			h.inner_radius = 0.047
			h.outer_radius = 0.058
			handle.mesh = h
			handle.rotation.x = PI / 2
			handle.position = Vector3(x, 0.17, 0)
			handle.material_override = material
			prop.add_child(handle)
		body.add_child(prop)
	add_child(body)
	body.global_position = ground(p)
	return body

func _walk(body: CharacterBody3D, target: Vector3, delta: float) -> bool:
	if not is_instance_valid(body): return false
	var d:= target - body.global_position
	d.y = 0
	var moving:= d.length() > 0.55
	if moving:
		body.rotation.y = lerp_angle(body.rotation.y, atan2( - d.x, - d.z), minf(delta * 8, 1))
	body.velocity = d.normalized() * 1.8 if moving else Vector3.ZERO
	body.velocity.y = -2
	body.move_and_slide()
	body.get_node("WalkerVisual").set_walk(0, moving, false)
	return not moving

func _stopped() -> bool:
	return not game.on_foot and game.access_time < 0 and absf(game.speed) < 0.5 and game.car.get_real_velocity().length() < 1.0

func _side_target(body: CharacterBody3D, side: float) -> Vector3:
	return body.global_position + body.global_transform.basis * Vector3(1.75 * side, 0, - 0.3)

func _clear_actor(p: Vector3) -> bool:
	var q:= PhysicsShapeQueryParameters3D.new()
	var shape:= CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.65
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, ground(p) + Vector3(0, 0.92, 0))
	q.collision_mask = 3
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _clear_car(p: Vector3, yaw: float) -> bool:
	var query:= PhysicsShapeQueryParameters3D.new()
	var shape:= BoxShape3D.new()
	shape.size = Vector3(2.2, 1.35, 5.1)
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw), ground(p) + Vector3(0, 0.9, 0))
	query.collision_mask = 3
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _spawn_pursuer() -> bool:
	for p in SPAWNS:
		if distance(p, ride.global_position) < 12: continue
		var d: Vector3 = PICKUP - p
		var yaw:= atan2( - d.x, - d.z)
		if not _clear_car(p, yaw): continue
		var basis:= Basis(Vector3.UP, yaw)
		if not _clear_actor(p + basis * Vector3(1.9, 0, 0)): continue
		if not _clear_actor(p + basis * Vector3(-1.9, 0, 0)): continue
		pursuer = game._vehicle("Misja08_CzarneAuto", game.CIVILIAN_SCENES[0], ground(p), 0)
		pursuer.rotation.y = yaw
		game._paint_traffic_car(pursuer.get_node("Visual"), Color("151719"))

		for i in range(2):
			var offset: Vector3 = pursuer.global_transform.basis * Vector3(1.9 if i == 0 else -1.9, 0, 0)
			men.append(_actor("Nieznajomy%d" % i, p + offset))
		return true
	return false

func _destroyed(body: CharacterBody3D) -> bool:
	if not is_instance_valid(body): return true
	if body.get_meta("destroyed", false) or body.global_position.y < -10.0: return true
	var damage = body.get_node_or_null("VehicleDamage")
	if damage == null: return false
	var total:= 0.0
	for value in damage.damage: total += float(value)

	return total >= 3.2

func _follow(delta: float) -> void :
	if not is_instance_valid(pursuer): return
	var target: Vector3 = ride.global_position
	sample_time += delta
	if sample_time >= 0.35:
		sample_time = 0
		if trail.is_empty() or distance(trail.back(), target) > 2.0:
			trail.append(target)
		if trail.size() > 180: trail.pop_front()
	while not trail.is_empty() and distance(pursuer.global_position, trail[0]) < 3.0:
		trail.pop_front()
	if not trail.is_empty(): target = trail[0]
	var d:= target - pursuer.global_position
	d.y = 0
	var yaw:= atan2( - d.x, - d.z)
	var turn:= absf(angle_difference(pursuer.rotation.y, yaw))
	if d.length() > 1.0: pursuer.rotation.y = lerp_angle(pursuer.rotation.y, yaw, minf(1, delta * 1.6))
	var gap:= distance(pursuer.global_position, ride.global_position)
	var desired:= 0.0 if d.length() < 2.5 else lerpf(7.5, 13.0, clampf((gap - 7.0) / 28.0, 0, 1)) * clampf(1.0 - turn * 0.6, 0.15, 1.0)
	if reverse_time > 0.0:
		reverse_time = maxf(0, reverse_time - delta)
		desired = -2.7
	chase_speed = move_toward(chase_speed, desired, delta * (12.0 if reverse_time > 0.0 else 5.0))
	var forward:= - pursuer.global_transform.basis.z
	pursuer.velocity = forward * chase_speed + Vector3(0, -2, 0)
	var attempted:= pursuer.velocity
	pursuer.move_and_slide()
	pursuer.get_node("VehicleDamage").collect_contacts(attempted)
	pursuer.get_node("VehicleDetails").update_motion(delta, pursuer.get_real_velocity().length(), 0.0, desired < chase_speed)
	var blocked:= false
	for i in range(pursuer.get_slide_collision_count()):
		if absf(pursuer.get_slide_collision(i).get_normal().y) < 0.4:
			chase_speed *= 0.65
			blocked = true
	if reverse_time <= 0.0 and desired > 2.0 and (blocked or pursuer.get_real_velocity().length() < 0.7):
		stuck_time += delta
	else:
		stuck_time = 0.0
	if stuck_time > 1.3:
		stuck_time = 0.0
		reverse_time = 1.2

		if trail.size() > 1: trail.pop_front()

func tick(delta: float) -> void :
	if not is_instance_valid(game) or game.finished: return
	subtitle_time = maxf(0, subtitle_time - delta)
	elapsed += delta
	if state in [State.BOARD, State.CHASE, State.DROP]: _refresh_marker()
	if state == State.IDLE:
		if completed: return
		var near: bool = distance(game.active_player().global_position, START) <= 25.0 and game.wanted_level == 0
		phone_cooldown = maxf(0.0, phone_cooldown - delta)
		if near and not offered:
			_say("Połączenie przychodzące • Kumpel", 3.0)
			if phone_cooldown <= 0.0:
				ring_player.play()
				phone_cooldown = 8.0
		if not near: ring_player.stop()
		offered = near
		return
	if state in [State.FAILED, State.DONE]: return
	if state in [State.PICKUP, State.BOARD] and not seated:
		pickup_time += delta
	if state == State.PICKUP:
		if pickup_time > 180: fail("Nie dotarłeś na czas.");return
		if _stopped() and distance(game.car.global_position, PICKUP) < 6.0:
			ride = game.car
			boarding_side = 1.0
			if not _clear_actor(_side_target(ride, 1.0)):
				boarding_side = -1.0
				if not _clear_actor(_side_target(ride, -1.0)):
					_say("Kumpel: Stań kawałek dalej, nie mam dojścia.", 2.0)
					return
			_set_state(State.BOARD)
			_say("Kumpel: Jestem. Poczekaj, już idę.")
		return
	if state == State.BOARD:
		if _destroyed(ride): fail("Samochód nie nadaje się do jazdy.");return
		if buddy.visible and (game.on_foot or game.car != ride or not _stopped() or distance(ride.global_position, PICKUP) > 8):
			_set_state(State.PICKUP)
			return
		if not seated and pickup_time > 180.0: fail("Nie dotarłeś na czas.");return
		if seated and not game.on_foot and game.car == ride: away_time = 0.0
		elif seated:
			away_time += delta
			if away_time >= 12.0: fail("Zostawiłeś kumpla w samochodzie.");return
		if buddy.visible:
			if _walk(buddy, _side_target(ride, boarding_side), delta):
				seated = true
				buddy.visible = false
				buddy.collision_mask = 0
				_say("Kumpel: Dobra, mam wszystko. Zaraz…")
				elapsed = 0
				return
			if elapsed > 15: fail("Kumpel nie może dojść do auta.")
			return
		if not is_instance_valid(pursuer):
			if not _spawn_pursuer():
				if elapsed > 8: fail("Brak miejsca na samochód fabularny.")
				return
			elapsed = 0
		for man in men:
			if is_instance_valid(man) and man.visible: _walk(man, SHOP, delta)
		if elapsed >= 3.0:

			for man in men:
				if is_instance_valid(man) and distance(man.global_position, SHOP) < 1.0:
					man.hide()
			trail.clear()
			trail.append(ride.global_position)
			_set_state(State.CHASE)
			_say("Kumpel: Dobra… Jedziemy. Teraz.")
		return
	if state in [State.CHASE, State.DROP]:
		if _destroyed(ride): fail("Auto z kumplem zostało zniszczone.");return
		if game.on_foot or game.car != ride:
			away_time += delta
			if away_time >= 12.0: fail("Zostawiłeś kumpla w samochodzie.");return
		else: away_time = 0
	if state == State.CHASE:
		if elapsed > 120: fail("Nie udało się zgubić pościgu.");return
		for man in men:
			if is_instance_valid(man) and man.visible and _walk(man, SHOP, delta): man.hide()
		_follow(delta)
		var gap: float = distance(pursuer.global_position, ride.global_position) if is_instance_valid(pursuer) else 999.0
		pursuit_gap = gap
		caught_time = caught_time + delta if gap < 4.2 else maxf(0.0, caught_time - delta * 2.0)
		if caught_time >= 5: fail("Czarne auto cię dopadło.");return
		escape_time = minf(7.0, escape_time + delta) if gap > 36.0 and not game.on_foot and game.car == ride else maxf(0.0, escape_time - delta * 2.0)
		if _destroyed(pursuer) or (elapsed >= 8.0 and escape_time >= 7.0):
			_remove_pursuer()
			_set_state(State.DROP)
			_say("Kumpel: Chyba odpuścili. Wracamy na starówkę.")
	elif state == State.DROP:
		if elapsed > 180: fail("Nie odstawiłeś kumpla na czas.");return
		if game.car == ride and _stopped() and distance(ride.global_position, SAFE) < 9 and game.wanted_level == 0:
			var exit_point:= _side_target(ride, 1.0)
			if not _clear_actor(exit_point): exit_point = _side_target(ride, -1.0)
			if not _clear_actor(exit_point):
				_say("Kumpel: Podjedź trochę, nie mam jak wysiąść.", 2.0)
				return
			buddy.global_position = ground(exit_point)
			ending_target = buddy.global_position + (buddy.global_position - ride.global_position).normalized() * 2.2
			buddy.visible = true
			buddy.collision_mask = 1
			_set_state(State.ENDING)
			_say("Kumpel: Dzięki. Czekaj, co ja tu mam?", 3.0)
	elif state == State.ENDING:
		if elapsed < 2.0: _walk(buddy, ending_target, delta)
		if elapsed >= 3.0 and elapsed - delta < 3.0:
			_say("Kumpel: Czekaj… To nie moja torba!", 4.0)
		if elapsed >= 7.0:
			_cleanup()
			completed = true
			_set_state(State.DONE)
			_say("MISJA UKOŃCZONA: Szybkie zakupy", 5.0)

func _remove_pursuer() -> void :
	if is_instance_valid(pursuer):
		pursuer.collision_layer = 0
		pursuer.collision_mask = 0
		pursuer.queue_free()
	pursuer = null
	for man in men:
		if is_instance_valid(man): man.queue_free()
	men.clear()

func _cleanup() -> void :
	_remove_pursuer()
	if is_instance_valid(buddy):
		buddy.collision_layer = 0
		buddy.collision_mask = 0
		buddy.queue_free()
	buddy = null
	ride = null
	trail.clear()
	escape_time = 0
	caught_time = 0
	away_time = 0
	sample_time = 0
	chase_speed = 0
	pickup_time = 0.0
	stuck_time = 0.0
	reverse_time = 0.0
	pursuit_gap = 0.0
	seated = false
	if is_instance_valid(ring_player): ring_player.stop()

func fail(reason: String) -> void :
	if state in [State.IDLE, State.FAILED, State.DONE]: return
	_cleanup()
	failure = reason
	_set_state(State.FAILED)
	_say("MISJA NIEUDANA: " + reason, 5.0)
