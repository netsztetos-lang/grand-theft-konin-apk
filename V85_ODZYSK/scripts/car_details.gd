extends Node3D
const Handling = preload("res://scripts/vehicle_handling.gd")

var wheels: Array[Node3D] = []
var wheel_rest: Array[Basis] = []
var wheel_positions: Array[Vector3] = []
var wheel_travel: Array[Vector2] = []
var far_wheel_positions: Array[Vector3] = []
var pitch_rate:= 0.0
var lean_rate:= 0.0
var heave:= Vector2.ZERO
var sprung_position:= Vector3.ZERO
var far_sprung_position:= Vector3.ZERO
var wheelbase:= 2.83
var track:= 1.59
var far_wheels: Array[Node3D] = []
var far_wheel_rest: Array[Basis] = []
var near_visual: Node3D
var far_visual: Node3D
var high_detail:= true
var front_lamps: Array[StandardMaterial3D] = []
var front_damage:= 0.0
var rear_damage:= 0.0
var rear_lamps: Array[StandardMaterial3D] = []
var indicators_left: Array[StandardMaterial3D] = []
var indicators_right: Array[StandardMaterial3D] = []
var side_left: Node3D
var side_right: Node3D
var side_target:= 0
var left_angle:= 0.0
var right_angle:= 0.0
var cargo_left: Node3D
var cargo_right: Node3D
var cargo_target:= false
var cargo_angle:= 0.0
var indicator_mode:= 0
var flash_elapsed:= 0.0
var last_flash:= -1
var lights_on:= false
var roll:= 0.0
var wheel_rolls:= {}
var turn:= 0.0
var last_brake:= -1.0
var sprung_body: Node3D
var sprung_rest:= Basis.IDENTITY
var far_sprung_body: Node3D
var far_sprung_rest:= Basis.IDENTITY
var pitch:= 0.0
var lean:= 0.0
var previous_speed:= 0.0
var have_speed:= false

func _ready() -> void :
	near_visual = get_parent().get_node("Visual") as Node3D
	far_visual = get_parent().get_node_or_null("FarVisual") as Node3D
	side_left = near_visual.find_child("SideDoor_L", true, false) as Node3D
	side_right = near_visual.find_child("SideDoor_R", true, false) as Node3D
	cargo_left = near_visual.find_child("CargoDoor_L", true, false) as Node3D
	cargo_right = near_visual.find_child("CargoDoor_R", true, false) as Node3D
	var variant: int = int(get_parent().get_meta("civilian_variant", -1))
	var profile: int = Handling.profile_index(variant)
	wheelbase = Handling.WHEELBASE[profile]
	track = Handling.TRACK[profile]

	if get_parent().name != "Radiowoz":
		sprung_body = near_visual.find_child("Body", true, false) as Node3D
		if sprung_body != null:
			sprung_rest = sprung_body.basis
			sprung_position = sprung_body.position
			if cargo_left != null and cargo_right != null:
				cargo_left.reparent(sprung_body, true)
				cargo_right.reparent(sprung_body, true)
		if far_visual != null:
			far_sprung_body = far_visual.find_child("TrafficBody", true, false) as Node3D
			if far_sprung_body == null:
				far_sprung_body = far_visual.find_child("Body", true, false) as Node3D
			if far_sprung_body != null:
				far_sprung_rest = far_sprung_body.basis
				far_sprung_position = far_sprung_body.position
	for wheel in near_visual.find_children("wheel_*", "Node3D", true, false):
		wheels.append(wheel)
		wheel_rest.append(wheel.basis)
		wheel_positions.append(wheel.position)
		wheel_travel.append(Vector2.ZERO)
	var meshes: Array[Node] = near_visual.find_children("*", "MeshInstance3D", true, false)
	if far_visual != null:
		for wheel in far_visual.find_children("wheel_*", "Node3D", true, false):
			far_wheels.append(wheel)
			far_wheel_rest.append(wheel.basis)
			far_wheel_positions.append(wheel.position)
		meshes.append_array(far_visual.find_children("*", "MeshInstance3D", true, false))
	for node in meshes:
		for i in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(i)
			if not original is StandardMaterial3D:
				continue
			var name_lower: String = original.resource_name.to_lower()
			var is_front:= name_lower.begins_with("light_front") or name_lower.begins_with("r10004_front_lens") or name_lower.begins_with("projector")
			var is_rear:= name_lower.begins_with("light_rear") or name_lower.begins_with("lamp_red_inner") or name_lower.begins_with("r10004_rear_lens")
			var is_left:= name_lower.begins_with("indicator_l")
			var is_right:= name_lower.begins_with("indicator_r")
			if not (is_front or is_rear or is_left or is_right):
				continue
			var lens: StandardMaterial3D = original.duplicate()
			lens.emission_enabled = true
			lens.emission = Color(1.0, 0.32, 0.015) if is_left or is_right else (Color(0.83, 0.91, 1.0) if is_front else Color(1.0, 0.035, 0.02))
			lens.emission_energy_multiplier = 0.0 if is_front else (0.08 if is_rear else 0.0)
			lens.roughness = 0.24
			node.set_surface_override_material(i, lens)
			if is_front:
				front_lamps.append(lens)
			elif is_rear:
				rear_lamps.append(lens)
			elif is_left:
				indicators_left.append(lens)
			else:
				indicators_right.append(lens)
	set_process(has_cargo_doors() or has_side_doors())

func has_cargo_doors() -> bool:
	return cargo_left != null and cargo_right != null

func has_side_doors() -> bool:
	return side_left != null and side_right != null

func set_side_door(side: int) -> void :
	side_target = clampi(side, -1, 1) if has_side_doors() else 0
	if side_target != 0 and far_visual != null:
		near_visual.visible = true
		far_visual.visible = false
		high_detail = true

func _process(delta: float) -> void :
	if has_cargo_doors():
		cargo_angle = move_toward(cargo_angle, 1.43 if cargo_target else 0.0, delta * 2.7)
		cargo_left.rotation.y = cargo_angle
		cargo_right.rotation.y = - cargo_angle
	if has_side_doors():
		left_angle = move_toward(left_angle, 1.1 if side_target == -1 else 0.0, delta * 3.5)
		right_angle = move_toward(right_angle, 1.1 if side_target == 1 else 0.0, delta * 3.5)

		side_left.rotation.y = - left_angle
		side_right.rotation.y = right_angle

func set_headlights(enabled: bool) -> void :
	if lights_on == enabled:
		return
	lights_on = enabled
	for lamp in front_lamps:
		lamp.emission_energy_multiplier = 1.65 * (1.0 - front_damage * 0.85) if enabled else 0.0

func set_indicator(mode: int) -> void :
	if mode == indicator_mode:
		return
	indicator_mode = mode
	flash_elapsed = 0.0
	last_flash = -1
	update_indicators(0.0)

func update_indicators(delta: float) -> void :
	flash_elapsed = fposmod(flash_elapsed + delta, 1.0)
	var flash:= indicator_mode if flash_elapsed < 0.5 else 0
	if flash == last_flash:
		return
	last_flash = flash
	for lamp in indicators_left:
		lamp.emission_energy_multiplier = 2.0 if flash == -1 or flash == 2 else 0.0
	for lamp in indicators_right:
		lamp.emission_energy_multiplier = 2.0 if flash == 1 or flash == 2 else 0.0

func update_lod(distance: float) -> void :
	if far_visual == null:
		return
	if distance > 36.0:
		cargo_target = false
	var use_near:= cargo_angle > 0.01 or cargo_target or side_target != 0 or left_angle > 0.01 or right_angle > 0.01 or distance < (43.0 if high_detail else 32.0)
	if use_near != high_detail:
		high_detail = use_near
		near_visual.visible = high_detail
		far_visual.visible = not high_detail

func _animate_wheels(nodes: Array[Node3D], rests: Array[Basis], positions: Array[Vector3], use_travel: bool) -> void :
	for i in range(nodes.size()):
		var w:= nodes[i]
		var front: bool = w.name.begins_with("wheel_F")
		var side_sign:= -1.0 if rests[i].x.x < 0.0 else 1.0
		var angle:= Handling.ackermann(turn, wheelbase, track, positions[i].x) if front else 0.0
		var corner: String = String(w.name).substr(6, 2)
		var phase: float = wheel_rolls.get(corner, roll)
		w.basis = Basis(Vector3.UP, angle) * rests[i] * Basis(Vector3.RIGHT, phase * side_sign)
		w.position = positions[i]
		if use_travel:
			w.position.y += wheel_travel[i].x

func _sample_wheel_travel(delta: float, enabled: bool) -> Vector3:

	var front_sum:= 0.0
	var rear_sum:= 0.0
	var left_sum:= 0.0
	var right_sum:= 0.0
	var body:= get_parent() as CharacterBody3D
	for i in range(wheels.size()):
		var target:= 0.0
		if enabled and body.is_on_floor():
			var hub: Vector3 = (wheels[i].get_parent() as Node3D).to_global(wheel_positions[i])
			var q:= PhysicsRayQueryParameters3D.create(hub + Vector3.UP * 0.15, hub - Vector3.UP * 0.58, 1, [body.get_rid()])
			var hit:= get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and hit.normal.y > 0.7:
				target = clampf(float(hit.position.y) - hub.y + 0.334, - 0.09, 0.09)
		wheel_travel[i] = Handling.damped_spring(wheel_travel[i].x, wheel_travel[i].y, target, 18.0, delta)
		var travel:= wheel_travel[i].x
		if wheels[i].name.begins_with("wheel_F"):
			front_sum += travel * 0.5
		else:
			rear_sum += travel * 0.5
		if wheel_positions[i].x > 0.0:
			right_sum += travel * 0.5
		else:
			left_sum += travel * 0.5
	return Vector3((rear_sum - front_sum) / wheelbase, (left_sum - right_sum) / track, (front_sum + rear_sum) * 0.5)

func update_motion(delta: float, velocity_mps: float, steering: float, braking: bool, road_sampling: bool = false, explicit_angle: float = 99.0) -> void :
	update_indicators(delta)
	if absf(velocity_mps) > 0.3:
		cargo_target = false
		set_side_door(0)
	roll = fposmod(roll + velocity_mps * delta / 0.334, TAU)
	var wanted_angle:= clampf(steering, -1.0, 1.0) * 0.43 if explicit_angle == 99.0 else explicit_angle
	turn = move_toward(turn, wanted_angle, delta * 4.5) if explicit_angle == 99.0 else wanted_angle
	for i in range(wheels.size()):
		var corner: String = String(wheels[i].name).substr(6, 2)
		var factor:= Handling.wheel_speed_factor(turn, wheelbase, track, wheel_positions[i].x, wheels[i].name.begins_with("wheel_F"))
		var phase: float = wheel_rolls.get(corner, 0.0)
		wheel_rolls[corner] = fposmod(phase + velocity_mps * factor * delta / 0.334, TAU)
	var road_pose:= _sample_wheel_travel(delta, road_sampling and high_detail) if road_sampling else Vector3.ZERO
	if high_detail:
		_animate_wheels(wheels, wheel_rest, wheel_positions, road_sampling)
	else:
		_animate_wheels(far_wheels, far_wheel_rest, far_wheel_positions, false)
	var acceleration:= clampf((velocity_mps - previous_speed) / maxf(delta, 0.001), -8.0, 8.0) if have_speed else 0.0
	previous_speed = velocity_mps
	have_speed = true
	var lateral:= velocity_mps * velocity_mps * tan(turn) / wheelbase
	var p:= Handling.damped_spring(pitch, pitch_rate, clampf(road_pose.x - acceleration * 0.0035, - 0.05, 0.05), 12.0, delta)
	var l:= Handling.damped_spring(lean, lean_rate, clampf(road_pose.y - lateral * 0.006, - 0.055, 0.055), 10.0, delta)
	pitch = p.x
	pitch_rate = p.y
	lean = l.x
	lean_rate = l.y
	heave = Handling.damped_spring(heave.x, heave.y, clampf(road_pose.z, - 0.055, 0.055), 12.0, delta)
	if sprung_body != null:
		sprung_body.basis = Basis(Vector3.FORWARD, lean) * Basis(Vector3.RIGHT, pitch) * sprung_rest
		sprung_body.position = sprung_position + Vector3.UP * heave.x
	if far_sprung_body != null:
		far_sprung_body.basis = Basis(Vector3.FORWARD, lean) * Basis(Vector3.RIGHT, pitch) * far_sprung_rest
		far_sprung_body.position = far_sprung_position
	var level:= 1.25 if braking else 0.1
	if level != last_brake:
		last_brake = level
		for lens in rear_lamps:
			lens.emission_energy_multiplier = level * (1.0 - rear_damage * 0.85)


func set_damage_lamps(front: float, rear: float) -> void :
	front_damage = clampf(front, 0.0, 1.0)
	rear_damage = clampf(rear, 0.0, 1.0)
	for lamp in front_lamps:
		lamp.emission_energy_multiplier = 1.65 * (1.0 - front_damage * 0.85) if lights_on else 0.0
	for lamp in rear_lamps:
		lamp.emission_energy_multiplier = maxf(last_brake, 0.0) * (1.0 - rear_damage * 0.85)
