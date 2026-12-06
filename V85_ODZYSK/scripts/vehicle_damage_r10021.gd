extends Node3D


var damage:= PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var marks: Array[MeshInstance3D] = []
var contact_times: Dictionary = {}
var contact_strength: Dictionary = {}
var last_hit_frame:= -10000
var body: CharacterBody3D
var size:= Vector3(2.104, 1.447, 4.907)
static var anchor_cache: Dictionary = {}
var anchors: Array = []
var impact_anchor: Dictionary = {}

func _ready() -> void :
	body = get_parent() as CharacterBody3D
	size = body.get_meta("hull_size", size)
	for child in body.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			size = child.shape.size
			break
	if anchor_cache.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10021_damage_anchors.json"))
		if data is Dictionary: anchor_cache = data
	var variant:= int(body.get_meta("civilian_variant", -1))
	var model:= "police_r10011" if body.name == "Radiowoz" else "player_car_r10011"
	if variant >= 0 and variant < 5:
		model = "car_r10011_" + str(["sedan", "compact", "estate", "crossover", "van"][variant])
	anchors = anchor_cache.get(model, [])
	for i in range(4):
		var mark:= MeshInstance3D.new()
		var mesh:= QuadMesh.new()
		mesh.size = Vector2(0.2, 0.055)
		mark.mesh = mesh
		var mat:= StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.22, 0.21)
		mat.roughness = 0.98
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mark.layers = 2
		mark.material_override = mat
		mark.visible = false
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		marks.append(mark)

func power_factor() -> float:
	var sum_damage:= 0.0
	for value in damage: sum_damage += value
	return 1.0 - clampf((sum_damage - 0.45) * 0.55, 0.0, 0.48)

func top_speed_factor() -> float:
	var sum_damage:= 0.0
	for value in damage: sum_damage += value
	return 1.0 - clampf((sum_damage - 0.8) * 0.16, 0.0, 0.4)

func zone_for(local: Vector3, local_normal: Vector3) -> int:

	if absf(local_normal.z) >= absf(local_normal.x):
		return 0 if local.z < 0.0 else 1
	return 2 if local.x < 0.0 else 3

func apply_hit(world_point: Vector3, normal: Vector3, normal_speed: float, collider_id: int) -> bool:
	if body == null: return false
	var local:= body.to_local(world_point)
	var local_normal:= body.global_transform.basis.inverse() * normal
	var zone:= zone_for(local, local_normal)
	var now:= Engine.get_physics_frames()
	var cooldown:= maxi(1, roundi(float(Engine.physics_ticks_per_second) * 0.55))
	var key:= str(collider_id)
	var previous: int = int(contact_times.get(key, -10000))


	var previous_strength:= float(contact_strength.get(key, 0.0))
	contact_times[key] = now
	contact_strength[key] = maxf(normal_speed, previous_strength) if now - previous < cooldown else normal_speed
	if now % 120 == 0 or contact_times.size() > 128:
		for k in contact_times.keys():
			if now - int(contact_times[k]) > Engine.physics_ticks_per_second * 5:
				contact_times.erase(k)
				contact_strength.erase(k)
	if normal_speed < 0.9: return false
	if now - previous < cooldown and previous_strength >= 0.9: return false
	if now - last_hit_frame < maxi(1, roundi(float(Engine.physics_ticks_per_second) * 0.12)): return false
	last_hit_frame = now
	var amount:= clampf((normal_speed - 0.6) / 22.0, 0.025, 0.75)
	damage[zone] = minf(1.0, damage[zone] + amount)
	_update_mark(zone, local)
	return true

func _update_mark(zone: int, local: Vector3) -> void :
	var mark:= marks[zone]
	var value:= damage[zone]
	if anchors.size() != 4 or anchors[zone].is_empty(): return
	var best:= INF
	var selected: Array = []
	for row in anchors[zone]:
		var p:= Vector3(row[0], row[1], row[2])
		var distance:= p.distance_squared_to(local)
		if distance < best:
			best = distance
			selected = row
	if selected.is_empty(): return
	var point:= Vector3(selected[0], selected[1], selected[2])
	var normal:= Vector3(selected[3], selected[4], selected[5]).normalized()

	var visual:= body.get_node("Visual") as Node3D
	var owner:= visual.find_child(str(selected[6]), true, false) as Node3D
	if owner == null: owner = visual
	if mark.get_parent() != owner: mark.reparent(owner, false)
	var up:= Vector3.RIGHT if absf(normal.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var pose:= Transform3D(Basis.looking_at( - normal, up).scaled_local(Vector3(0.45 + value * 1.65, 0.6 + value * 1.6, 1)), point + normal * 0.009)
	mark.global_transform = body.global_transform * pose
	mark.visible = true
	var mat:= mark.material_override as StandardMaterial3D
	mat.albedo_color = Color(0.3, 0.3, 0.29).lerp(Color(0.08, 0.08, 0.08), value)
	var details = body.get_node("VehicleDetails")
	if zone == 0 or zone == 1:
		details.set_damage_lamps(damage[0], damage[1])

func restore_damage(values: PackedFloat32Array, points: Dictionary) -> void :
	if values.size() != 4: return
	damage = values.duplicate()
	for zone in range(4):
		if damage[zone] > 0.0 and points.has(zone):
			_update_mark(zone, points[zone])
	body.get_node("VehicleDetails").set_damage_lamps(damage[0], damage[1])

func collect_contacts(attempted_velocity: Vector3) -> void :
	for i in range(body.get_slide_collision_count()):
		var hit: KinematicCollision3D = body.get_slide_collision(i)
		var normal:= hit.get_normal()
		if absf(normal.y) > 0.4: continue
		var other:= hit.get_collider() as Node
		if other != null and str(other.name).begins_with("RoadPhysics_"): continue
		var collider_velocity:= hit.get_collider_velocity()
		if other is CharacterBody3D:
			collider_velocity = (other as CharacterBody3D).velocity
		var relative:= attempted_velocity - collider_velocity
		var impulse_speed:= maxf(0.0, - relative.dot(normal))
		apply_hit(hit.get_position(), normal, impulse_speed, hit.get_collider_id())
		if other != null and other.has_node("VehicleDamage"):
			var other_damage = other.get_node("VehicleDamage")
			other_damage.apply_hit(hit.get_position(), - normal, impulse_speed, body.get_instance_id())
		elif other != null and other.has_meta("parked_index"):
			body.get_parent().apply_parked_hit(int(other.get_meta("parked_index")), hit.get_position(), - normal, impulse_speed, body.get_instance_id())
