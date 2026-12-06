extends RefCounted


const ALL_RED:= 2.0
const VEHICLE_GREEN:= 20.0
const VEHICLE_AMBER:= 3.0
const RED_AMBER:= 1.0
const PED_GREEN:= 12.0
const PED_CLEARANCE:= 8.0
var groups: Array = []
var cycle: Array = []
var duration:= 0.0

func configure(new_groups: Array) -> bool:
	groups.clear()
	cycle.clear()
	duration = 0.0
	var ids: Dictionary = {}
	for group in new_groups:
		if not group is Dictionary: return false
		var id:= str(group.get("id", ""))
		var kind:= str(group.get("kind", ""))
		if id.is_empty() or ids.has(id) or kind not in ["car", "ped"]: return false
		ids[id] = true
		groups.append({"id": id, "kind": kind})
	if groups.size() < 2: return false
	for group in groups:
		var id: String = group.id
		if group.kind == "car":
			_add("", "red", ALL_RED)
			_add(id, "red_amber", RED_AMBER)
			_add(id, "green", VEHICLE_GREEN)
			_add(id, "amber", VEHICLE_AMBER)
		else:
			_add("", "red", ALL_RED)
			_add(id, "green", PED_GREEN)

			_add("", "red", PED_CLEARANCE)
	_add("", "red", ALL_RED)
	return true

func _add(group: String, state: String, seconds: float) -> void :
	cycle.append({"group": group, "state": state, "seconds": seconds})
	duration += seconds

func state(group: String, seconds: float) -> String:
	if duration <= 0.0: return "red"
	var t:= fposmod(seconds, duration)
	for phase in cycle:
		if t < float(phase.seconds):
			return str(phase.state) if group == str(phase.group) and not group.is_empty() else "red"
		t -= float(phase.seconds)
	return "red"
