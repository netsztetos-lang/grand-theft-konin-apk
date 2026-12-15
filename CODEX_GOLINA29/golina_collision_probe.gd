extends RefCounted
## Diagnostic only: call sample(car, gas) immediately after car.move_and_slide().
## No modifications to vehicle physics or collision layers.
var _file: FileAccess
var _last_key: String = ""
var _last_ms: int = -10000
var _start_ms: int = Time.get_ticks_msec()

func sample(body: CharacterBody3D, throttle: bool) -> void:
	if not is_instance_valid(body):
		return
	var p: Vector3 = body.global_position
	if Vector2(p.x + 11074.108, p.z + 3845.733).length() > 120.0:
		return
	var hits: Array = []
	var keys: PackedStringArray = []
	for i in range(body.get_slide_collision_count()):
		var h: KinematicCollision3D = body.get_slide_collision(i)
		var n: Vector3 = h.get_normal()
		# Flat or sloping ground contacts are not blocking-wall evidence.
		if n.y > 0.65:
			continue
		var collider: Object = h.get_collider()
		var shape_idx: int = h.get_collider_shape_index()
		var path: String = str(collider.get_path()) if collider is Node else str(collider)
		var detail: Dictionary = {
			"path": path, "id": h.get_collider_id(), "shape_index": shape_idx,
			"point": _vec(h.get_position()), "normal": _vec(n),
			"travel": _vec(h.get_travel()), "remainder": _vec(h.get_remainder())
		}
		if collider is CollisionObject3D:
			detail["class"] = collider.get_class()
			detail["layer"] = collider.collision_layer
			detail["mask"] = collider.collision_mask
			detail["origin"] = _vec(collider.global_position)
			if shape_idx >= 0:
				var owner_id: int = collider.shape_find_owner(shape_idx)
				var owner: Object = collider.shape_owner_get_owner(owner_id)
				detail["owner"] = str(owner.get_path()) if owner is Node else str(owner)
		hits.append(detail)
		keys.append(path + ":" + str(shape_idx))
	var speed: float = body.get_real_velocity().length() * 3.6
	var key: String = "|".join(keys)
	var now: int = Time.get_ticks_msec()
	if hits.is_empty() and not (throttle and speed < 5.0):
		_last_key = ""
		return
	if key == _last_key and now - _last_ms < 500:
		return
	_last_key = key
	_last_ms = now
	if _file == null:
		_file = FileAccess.open("user://golina_collision_probe.jsonl", FileAccess.WRITE)
		if _file == null:
			push_warning("Cannot open collision probe log")
			return
	var event: Dictionary = {
		"t_ms": now - _start_ms, "car": _vec(p), "kmh": speed,
		"velocity": _vec(body.velocity), "throttle": throttle,
		"on_floor": body.is_on_floor(), "contacts": hits
	}
	var line: String = JSON.stringify(event)
	_file.store_line(line)
	_file.flush()
	print("GOLINA_COLLISION ", line)

func _vec(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
