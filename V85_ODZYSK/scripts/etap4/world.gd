extends Node3D

const Models = preload("res://scripts/etap4/models.gd")
const Heritage = preload("res://scripts/etap4/details_v5.gd")
const Wear = preload("res://scripts/etap4/details_v4.gd")
const Details = preload("res://scripts/etap4/details_v3.gd")
const Phases = preload("res://scripts/etap4/phases.gd")
const DATA:= "res://assets/etap4_infrastructure/"
const SIZE:= 256.0
const LIMIT:= 120
var game: Node3D
var enabled:= false
var models:= Models.new()
var tile_nodes: Dictionary = {}
var queue: Array = []
var approved: Dictionary = {}
var junctions: Dictionary = {}
var clock:= 0.0
var elapsed:= 0.0
var cell:= Vector2i(99999, 99999)
var heads: Array = []
const KINDS:= ["lamp", "bench", "bin", "bollard", "fence", "wall", "guardrail", "kerb", "sidewalk", "zebra", "stop_line", "lane_dash", "lane_solid", "yield", "stop", "bus_stop", "crossing_sign", "shelter", "signal_car", "signal_ped"]

func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA + path))

func _ready() -> void :
	set_process(enabled)
	if enabled: _load_approved()

func _vec(en: Array, y: float = 0.0) -> Vector3:
	return Vector3(float(en[0]), y, - float(en[1]))

func _valid_en(value: Variant) -> bool:
	if not value is Array or value.size() != 2: return false
	for v in value:
		if not (v is float or v is int) or not is_finite(float(v)): return false
	return true

func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func _valid_object(row: Dictionary) -> bool:
	var kind:= str(row.get("kind", ""))
	if kind in Heritage.KINDS:
		if not _number(row.get("length_m")) or not _number(row.get("width_m")): return false
		if kind in Heritage.FLAT:
			if row.get("surface_verified", false) != true or float(row.length_m) > 4.0 or float(row.width_m) > 4.0: return false
		else:
			if row.get("clearance_verified", false) != true or row.get("outside_carriageway_verified", false) != true: return false
			if float(row.length_m) > 4.0 or float(row.width_m) > 3.0: return false
			if kind == "stone_stairs" and (row.get("surface_replaced", false) != true or row.get("pedestrian_route_verified", false) != true): return false

	if kind in Wear.KINDS:
		if not _number(row.get("length_m")) or not _number(row.get("width_m")): return false
		if kind in Wear.FLAT or kind in Wear.MOUNTED:
			if row.get("surface_verified", false) != true: return false
			if float(row.length_m) > 4.0 or float(row.width_m) > 3.0: return false
		if kind in Wear.SOLID and row.get("clearance_verified", false) != true: return false
	if kind == "kerb_ramp" and row.get("surface_replaced", false) != true: return false
	if kind == "street_plate" and (str(row.get("street_name", "")).strip_edges().is_empty() or str(row.get("street_name", "")).length() > 24): return false
	if kind in ["granite_surface", "asphalt_patch"] and ( not _number(row.get("length_m")) or not _number(row.get("width_m"))): return false
	return row.get("approved", false) == true and not str(row.get("id", "")).is_empty() and not str(row.get("evidence", "")).is_empty() and (kind in KINDS or kind in Details.KINDS or kind in Wear.KINDS or kind in Heritage.KINDS) and _valid_en(row.get("en")) and _number(row.get("y_m")) and _number(row.get("yaw_deg")) and _number(row.get("length_m", 2.0)) and _number(row.get("width_m", 0.15)) and float(row.get("length_m", 2.0)) > 0.0 and float(row.get("length_m", 2.0)) <= 20.0 and float(row.get("width_m", 0.15)) > 0.0 and float(row.get("width_m", 0.15)) <= 20.0 and _number(row.get("pitch_deg", 0.0))

func _key(p: Vector3) -> String:
	return "%d_%d" % [floori(p.x / SIZE), floori( - p.z / SIZE)]

func _load_approved() -> void :
	var data = _read("approved.json")
	if not data is Dictionary: return
	for j in data.get("junctions", []):
		if not j is Dictionary or j.get("approved", false) != true or str(j.get("evidence", "")).is_empty(): continue
		var id:= str(j.get("id", ""))
		if id.is_empty() or junctions.has(id): continue
		var p:= Phases.new()
		if not p.configure(j.get("groups", [])): continue
		var valid:= true
		for a in j.get("approaches", []):
			if not a is Dictionary or not _valid_en(a.get("stop_en")) or not _valid_en(a.get("travel_en")) or not _number(a.get("y_m")) or not _number(a.get("half_width_m")):
				valid = false
				break
			var d:= _vec(a.travel_en)
			if d.length() < 0.1 or float(a.half_width_m) <= 0 or float(a.half_width_m) > 12 or not p.groups.any( func(g): return g.id == str(a.get("group", "")) and g.kind == "car"):
				valid = false
				break
		if valid: junctions[id] = {"phase": p, "approaches": j.get("approaches", [])}
	var ids: Dictionary = {}
	for row in data.get("objects", []):
		if not row is Dictionary or not _valid_object(row) or ids.has(str(row.id)): continue
		if str(row.kind) in ["signal_car", "signal_ped"]:
			var j_id:= str(row.get("junction", ""))
			if not junctions.has(j_id): continue
			var expected:= "car" if str(row.kind) == "signal_car" else "ped"
			if not junctions[j_id].phase.groups.any( func(g): return g.id == str(row.get("group", "")) and g.kind == expected): continue
		ids[str(row.id)] = true
		var k:= _key(_vec(row.en))
		if not approved.has(k): approved[k] = []
		approved[k].append(row)

func _process(delta: float) -> void :
	clock += delta
	if not is_instance_valid(game) or game.car == null: return
	var pos: Vector3 = game.active_player().global_position
	var next:= Vector2i(floori(pos.x / SIZE), floori( - pos.z / SIZE))
	if cell != next:
		cell = next
		_update_tiles()
	var budget:= 12
	while budget > 0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		if tile_nodes.has(item[0]): _spawn(tile_nodes[item[0]], item[1])
		budget -= 1
	elapsed += delta
	if elapsed >= 0.1:
		elapsed = 0.0
		for i in range(heads.size() - 1, -1, -1):
			var h: Array = heads[i]
			if not is_instance_valid(h[0]) or h[0].is_queued_for_deletion():
				heads.remove_at(i)
			else: models.set_signal(h[0], junctions[h[1]].phase.state(h[2], clock))

func _update_tiles() -> void :
	var wanted: Dictionary = {}
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k:= "%d_%d" % [cell.x + dx, cell.y + dy]
			if approved.has(k): wanted[k] = true
	for k in tile_nodes.keys():
		if not wanted.has(k):
			tile_nodes[k].queue_free()
			tile_nodes.erase(k)
	queue = queue.filter( func(item): return wanted.has(item[0]))
	for k in wanted:
		if tile_nodes.has(k): continue
		var n:= Node3D.new()
		n.name = "ETAP4_" + str(k)
		add_child(n)
		tile_nodes[k] = n
		if approved[k].size() > LIMIT:
			push_warning("ETAP4: tile exceeds prototype budget; split/merge geometry first: " + str(k))
			continue
		for row in approved[k]: queue.append([k, row])

func _spawn(parent: Node3D, row: Dictionary) -> void :
	var kind:= str(row.kind)
	var n: Node3D = models.make(kind, float(row.get("length_m", 2.0)), float(row.get("width_m", 0.15)), true, str(row.get("variant", "default")))
	n.position = _vec(row.en, float(row.y_m))

	n.basis = Basis(Vector3.UP, deg_to_rad(float(row.yaw_deg))) * Basis(Vector3.BACK, deg_to_rad(float(row.get("pitch_deg", 0.0))))
	if kind == "street_plate":
		n.get_node("StreetName").text = str(row.street_name)
	n.set_meta("source_id", str(row.id))
	parent.add_child(n)
	if kind in ["signal_car", "signal_ped"]:
		var j:= str(row.junction)
		var g:= str(row.group)
		heads.append([n, j, g])
		models.set_signal(n, junctions[j].phase.state(g, clock))

func must_stop(pos: Vector3, forward: Vector3) -> bool:
	if not enabled: return false
	for j in junctions.values():
		for a in j.approaches:
			var line:= _vec(a.stop_en, float(a.y_m))
			if absf(pos.y - line.y) > 1.5: continue
			var travel:= _vec(a.travel_en).normalized()
			var diff:= pos - line
			diff.y = 0.0
			var along:= diff.dot(travel)
			var lateral:= (diff - travel * along).length()
			if along >= -14.0 and along <= 0.0 and lateral <= float(a.half_width_m) and forward.dot(travel) > 0.65 and j.phase.state(str(a.group), clock) != "green": return true
	return false

func pedestrian_can_enter(junction: String, group: String) -> bool:
	return enabled and junctions.has(junction) and junctions[junction].phase.groups.any( func(g): return g.id == group and g.kind == "ped") and junctions[junction].phase.state(group, clock) == "green"


func set_night_amount(amount: float) -> void :
	Details.set_night(models, amount)
