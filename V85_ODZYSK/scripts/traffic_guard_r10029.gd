extends RefCounted

const CONFIG_PATH:= "res://assets/traffic_r10029/config.json"
static func config() -> Dictionary:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	return raw if raw is Dictionary else {}

static func safe_spawn(actor: Node3D, point: Vector3, minimum: float, front_distance: float) -> bool:
	var diff:= point - actor.global_position
	diff.y = 0
	if diff.length() < minimum: return false
	var forward:= - actor.global_transform.basis.z
	forward.y = 0
	return diff.length() >= front_distance or forward.normalized().dot(diff.normalized()) < 0.25

static func clear_box(world: World3D, point: Vector3, size: Vector3, basis: Basis, exclude: Array[RID] = []) -> bool:
	var shape:= BoxShape3D.new()
	shape.size = size
	var query:= PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(basis, point)
	query.collision_mask = 3
	query.exclude = exclude
	return world.direct_space_state.intersect_shape(query, 1).is_empty()

static func set_active(body: CharacterBody3D, active: bool) -> void :
	body.visible = active
	body.collision_layer = 2 if active else 0
	body.collision_mask = 3 if active else 0
	if not active: body.velocity = Vector3.ZERO

static func is_ahead(origin: Vector3, forward: Vector3, other: Vector3, reach: float, width: float) -> bool:
	var diff:= other - origin
	if absf(diff.y) > 2.0: return false
	diff.y = 0
	var along:= diff.dot(forward)
	return along > 0.0 and along < reach and (diff - forward * along).length() < width
