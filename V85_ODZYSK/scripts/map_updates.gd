extends Node
# R10039 candidate: validated data and standalone GLB visual layers.
const ROOT = "user://konin_map_updates_v27/"
const STATE = ROOT + "state.json"
const BOOT = ROOT + "boot.pending"
const BASE = "R10044_V27_TEST"
const MAX_ZIP = 32 * 1024 * 1024
const MAX_FILE = 4 * 1024 * 1024
const MAX_TOTAL = 32 * 1024 * 1024
var packs: Array = []
var active_count: int = 0
var restart_needed: bool = false
var message: String = ""
var panel: AcceptDialog
var picker: FileDialog
var status_label: Label
var select_button: Button
var undo_button: Button
var clear_button: Button
const VIS_INDEX = "assets/konin_visuals/index.json"
var visual_specs: Array = []
var visual_nodes: Dictionary = {}
var visual_scene: Node
var visual_clock: float = 0.0
var visual_failures: Dictionary = {}
var startup_pending: bool = false
var v27_runtime: Node
var v27_match: Node
var v27_status: Label
var v27_toggle: Button

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	if FileAccess.file_exists(STATE):
		var obj = JSON.parse_string(FileAccess.get_file_as_string(STATE))
		if obj is Dictionary and obj.get("base", "") == BASE and obj.get("packs", []) is Array:
			packs = obj["packs"]
	# A crash during a patched boot causes the next boot to start without packs.
	if FileAccess.file_exists(BOOT):
		packs = []
		if _save_state(packs):
			DirAccess.remove_absolute(BOOT)
		message = "Tryb awaryjny: wyłączono paczki po nieukończonym starcie."
		return
	if packs.is_empty():
		return
	var marker = FileAccess.open(BOOT, FileAccess.WRITE)
	if marker == null:
		message = "Nie można zapisać znacznika bezpieczeństwa. Paczki wyłączone."
		packs = []
		return
	marker.store_string("boot")
	marker.close()
	startup_pending = true
	var mounted: Array = []
	for entry in packs:
		if not entry is Dictionary:
			break
		var h: String = str(entry.get("sha256", ""))
		if not _hex(h):
			break
		var path: String = ROOT + h + ".pck"
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != h:
			break
		if not ProjectSettings.load_resource_pack(path, true):
			break
		mounted.append(entry)
	active_count = mounted.size()
	if mounted.size() != packs.size():
		packs = mounted
		_save_state(packs)
		message = "Nie wczytano uszkodzonej paczki i dalszych zależności."

func _ready() -> void:
	var match_script = load("res://stadion_mecz/mecz_v27.gd")
	if match_script != null and match_script.can_instantiate():
		v27_match = match_script.new()
	else:
		v27_match = preload("res://stadion_mecz/mecz.gd").new()
	add_child(v27_match)
	var runtime_script = load("res://scripts/v27_runtime.gd")
	if runtime_script != null and runtime_script.can_instantiate():
		v27_runtime = runtime_script.new()
		v27_runtime.name = "V27Runtime"
		add_child(v27_runtime)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var canvas = CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)
	var button = Button.new()
	button.text = "AKTUALIZACJE MAPY"
	button.position = Vector2(305, 18)
	button.size = Vector2(185, 43)
	button.add_theme_font_size_override("font_size", 16)
	canvas.add_child(button)
	v27_status = Label.new()
	v27_status.position = Vector2(504, 24)
	v27_status.add_theme_font_size_override("font_size", 16)
	v27_status.add_theme_color_override("font_color", Color.WHITE)
	v27_status.add_theme_color_override("font_outline_color", Color.BLACK)
	v27_status.add_theme_constant_override("outline_size", 5)
	canvas.add_child(v27_status)
	button.pressed.connect(_show_panel)
	panel = AcceptDialog.new()
	panel.title = "Grand Theft Konin – aktualizacje mapy"
	panel.ok_button_text = "Wróć do gry"
	panel.min_size = Vector2i(640, 310)
	add_child(panel)
	var content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(610, 245)
	panel.add_child(content)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(600, 110)
	content.add_child(status_label)
	select_button = Button.new()
	select_button.text = "Wgraj paczkę ZIP z telefonu"
	content.add_child(select_button)
	select_button.pressed.connect(_pick)
	undo_button = Button.new()
	undo_button.text = "Cofnij ostatnią paczkę"
	content.add_child(undo_button)
	undo_button.pressed.connect(_undo)
	clear_button = Button.new()
	clear_button.text = "Wyłącz wszystkie paczki"
	content.add_child(clear_button)
	clear_button.pressed.connect(_clear)
	v27_toggle = Button.new()
	v27_toggle.text = "Włącz/wyłącz geometrię V27"
	v27_toggle.disabled = not is_instance_valid(v27_runtime)
	content.add_child(v27_toggle)
	v27_toggle.pressed.connect(_v27_toggle_runtime)
	panel.confirmed.connect(_resume)
	panel.canceled.connect(_resume)
	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.zip ; Paczki Konin ; application/zip"])
	add_child(picker)
	picker.file_selected.connect(_import)
	call_deferred("_load_visual_index")
	# Completion is recorded on the first frame of the game scene, not after a timer.

func _hex(s: String) -> bool:
	if s.length() != 64:
		return false
	for c in s:
		if not "0123456789abcdef".contains(c):
			return false
	return true

func _save_state(entries: Array) -> bool:
	var temp = STATE + ".tmp"
	var f = FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"base": BASE, "packs": entries}))
	f.flush()
	f.close()
	return DirAccess.rename_absolute(temp, STATE) == OK

func _show_panel() -> void:
	get_tree().paused = true
	_refresh()
	panel.popup_centered(Vector2i(650, 310))

func _resume() -> void:
	get_tree().paused = false

func _refresh() -> void:
	var last = "brak"
	if not packs.is_empty():
		last = str(packs.back().get("id", "?"))
	status_label.text = "Baza R10044 V27 | aktywne: %d | zapisane: %d\nOstatnia paczka: %s\n%s" % [active_count, packs.size(), last, message]
	status_label.text += "\nModele 3D w zasięgu: %d / %d | błędy: %d" % [visual_nodes.size(), visual_specs.size(), visual_failures.size()]
	if is_instance_valid(v27_runtime):
		status_label.text += "\n" + str(v27_runtime.call("status_text"))
	if restart_needed:
		status_label.text += "\nZamknij całkowicie grę i uruchom ponownie."
	select_button.disabled = restart_needed or packs.size() >= 128
	undo_button.disabled = restart_needed or packs.is_empty()
	clear_button.disabled = restart_needed or packs.is_empty()

func _pick() -> void:
	picker.popup_centered_ratio(0.85)

func _undo() -> void:
	var entries = packs.duplicate()
	if not entries.is_empty():
		entries.pop_back()
		if _save_state(entries):
			packs = entries
			restart_needed = true
			message = "Cofnięto ostatnią paczkę na następny start."
		else:
			message = "Błąd zapisu stanu."
	_refresh()

func _clear() -> void:
	if _save_state([]):
		packs = []
		restart_needed = true
		message = "Na następnym starcie wróci mapa bazowa."
	else:
		message = "Błąd zapisu stanu."
	_refresh()

func _allowed(path: String) -> bool:
	if path == VIS_INDEX or _model_path(path):
		return true
	if path in ["assets/city_expansion_manifest.json", "assets/r10029/manifest.json"]:
		return true
	var rx = RegEx.new()
	rx.compile("^assets/(city_sectors|building_profiles|building_corrections|infrastructure|roof_silhouettes|r10029/tiles)/-?[0-9]+_-?[0-9]+\\.json$")
	return rx.search(path) != null

func _sha(data: PackedByteArray) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()

# Inspect the ZIP central directory before decompression to limit archive size,
# count and expanded bytes. No ZIP64, encryption, or multi-volume archives.
func _zip_sizes(data: PackedByteArray) -> Dictionary:
	var n = data.size()
	if n < 22 or data.decode_u32(n - 22) != 0x06054b50:
		return {}
	var e = n - 22
	if data.decode_u16(e + 4) != 0 or data.decode_u16(e + 6) != 0 or data.decode_u16(e + 20) != 0:
		return {}
	var count = data.decode_u16(e + 10)
	var p = data.decode_u32(e + 16)
	if count < 2 or count > 512 or data.decode_u16(e + 8) != count or p + data.decode_u32(e + 12) != e:
		return {}
	var result: Dictionary = {}
	var total: int = 0
	for i in range(count):
		if p + 46 > e or data.decode_u32(p) != 0x02014b50:
			return {}
		var flags = data.decode_u16(p + 8)
		var method = data.decode_u16(p + 10)
		var size = data.decode_u32(p + 24)
		var name_len = data.decode_u16(p + 28)
		var extra_len = data.decode_u16(p + 30)
		var comment_len = data.decode_u16(p + 32)
		var end = p + 46 + name_len + extra_len + comment_len
		if end > e or flags & 1 or method not in [0, 8] or size > MAX_FILE:
			return {}
		var name = data.slice(p + 46, p + 46 + name_len).get_string_from_utf8()
		if result.has(name) or (name != "manifest.json" and not _allowed(name)):
			return {}
		result[name] = size
		total += size
		if total > MAX_TOTAL:
			return {}
		p = end
	if p != e or not result.has("manifest.json") or result["manifest.json"] > 262144:
		return {}
	return result

func _import(path: String) -> void:
	if restart_needed:
		return
	message = _install(path)
	_refresh()

func _install(path: String) -> String:
	var src = FileAccess.open(path, FileAccess.READ)
	if src == null:
		return "Nie można odczytać wybranego pliku."
	if src.get_length() > MAX_ZIP or src.get_length() < 22:
		return "Paczka przekracza limit 32 MB lub jest pusta."
	var raw = src.get_buffer(src.get_length())
	src.close()
	var sizes = _zip_sizes(raw)
	if sizes.is_empty():
		return "Nieprawidłowy ZIP lub niedozwolone zasoby."
	var input_path = ROOT + "incoming.zip"
	var dst = FileAccess.open(input_path, FileAccess.WRITE)
	if dst == null:
		return "Nie można zapisać paczki."
	dst.store_buffer(raw)
	dst.close()
	var zip = ZIPReader.new()
	if zip.open(input_path) != OK:
		return "Nie można otworzyć ZIP."
	var entries = zip.get_files()
	if entries.size() != sizes.size():
		return "Niezgodna lista plików."
	for entry in entries:
		if not sizes.has(entry):
			return "Niedozwolony wpis ZIP."
	var manifest = JSON.parse_string(zip.read_file("manifest.json").get_string_from_utf8())
	if not manifest is Dictionary or manifest.get("schema", 0) != 1 or manifest.get("base", "") != BASE:
		return "Paczka nie jest zgodna z bazą R10039/R10038."
	var id: String = str(manifest.get("id", ""))
	if id.is_empty() or id.length() > 80:
		return "Nieprawidłowy identyfikator paczki."
	var parent = "BASE"
	if not packs.is_empty():
		parent = str(packs.back().get("id", ""))
	for entry in packs:
		if entry.get("id", "") == id:
			return "Ta paczka jest już zainstalowana."
	if manifest.get("requires", "") != parent:
		return "Najpierw zainstaluj wymaganą wersję mapy: " + str(manifest.get("requires", "?"))
	var records = manifest.get("files", [])
	if not records is Array or records.size() != sizes.size() - 1:
		return "Niekompletny manifest."
	var checked: Dictionary = {}
	for rec in records:
		if not rec is Dictionary:
			return "Nieprawidłowy wpis manifestu."
		var name: String = str(rec.get("path", ""))
		if not _allowed(name) or not sizes.has(name) or checked.has(name):
			return "Nieprawidłowa lub podwójna ścieżka."
		var payload = zip.read_file(name)
		if payload.size() != sizes[name] or payload.size() != int(rec.get("size", -1)) or _sha(payload) != rec.get("sha256", ""):
			return "Błąd integralności: " + name
		var target = "res://" + name
		var before = "MISSING"
		if FileAccess.file_exists(target):
			before = FileAccess.get_sha256(target)
		if before != rec.get("before", ""):
			return "Konflikt z aktualną mapą: " + name
		if _model_path(name):
			if not _valid_glb(payload):
				return "Nieprawidłowy lub niedozwolony GLB: " + name
		else:
			var parsed = JSON.parse_string(payload.get_string_from_utf8())
			if not (parsed is Dictionary or parsed is Array):
				return "Nieprawidłowe dane JSON: " + name
			if name.begins_with("assets/city_sectors/") and (not parsed is Dictionary or not parsed.get("buildings", []) is Array):
				return "Nieprawidłowy sektor: " + name
			if name == VIS_INDEX and not _valid_visual_index(parsed):
				return "Nieprawidłowy indeks modeli."
		checked[name] = payload
	zip.close()
	if checked.has(VIS_INDEX):
		var vi = JSON.parse_string(checked[VIS_INDEX].get_string_from_utf8())
		for model in vi["models"]:
			var model_path: String = model["file"]
			if not checked.has(model_path) and not FileAccess.file_exists("res://" + model_path):
				return "Brak modelu wskazanego przez indeks: " + model_path
	# Build a new PCK from only the explicitly allowed, validated JSON entries.
	var output = ROOT + "incoming.pck"
	var packer = PCKPacker.new()
	if packer.pck_start(output) != OK:
		return "Nie można utworzyć paczki danych."
	var temp_paths: Array = []
	var index: int = 0
	for name in checked:
		var tmp = ROOT + "payload_%d.tmp" % index
		index += 1
		var f = FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return "Nie można zapisać pliku tymczasowego."
		f.store_buffer(checked[name])
		f.close()
		temp_paths.append(tmp)
		if packer.add_file("res://" + name, tmp) != OK:
			return "Błąd przygotowania zasobu: " + name
	if packer.flush() != OK:
		return "Nie można zakończyć zapisu PCK."
	for tmp in temp_paths:
		DirAccess.remove_absolute(tmp)
	var h = FileAccess.get_sha256(output)
	if not _hex(h):
		return "Nie można sprawdzić PCK."
	var final_path = ROOT + h + ".pck"
	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(output)
	elif DirAccess.rename_absolute(output, final_path) != OK:
		return "Nie można zachować paczki."
	var next = packs.duplicate()
	next.append({"id": id, "sha256": h})
	if not _save_state(next):
		return "Nie można zapisać listy aktualizacji."
	packs = next
	restart_needed = true
	DirAccess.remove_absolute(input_path)
	return "Paczka zapisana i sprawdzona: " + id

# GLB files are inert, standalone geometry. No script/resource replacements, external URIs,
# external images, skins, animation, cameras, or extensions. Use only trusted packages.
func _model_path(path: String) -> bool:
	var rx = RegEx.new()
	rx.compile("^assets/konin_visuals/models/[a-z0-9_]{1,60}\\.glb$")
	return rx.search(path) != null

func _valid_glb(data: PackedByteArray) -> bool:
	if data.size() < 28 or data.size() > MAX_FILE:
		return false
	if data.decode_u32(0) != 0x46546c67 or data.decode_u32(4) != 2 or data.decode_u32(8) != data.size():
		return false
	var jlen: int = data.decode_u32(12)
	if jlen < 2 or jlen > 524288 or jlen % 4 != 0 or 20 + jlen + 8 > data.size() or data.decode_u32(16) != 0x4e4f534a:
		return false
	var p: int = 20 + jlen
	var blen: int = data.decode_u32(p)
	if blen % 4 != 0 or data.decode_u32(p + 4) != 0x004e4942 or p + 8 + blen != data.size():
		return false
	var obj = JSON.parse_string(data.slice(20,p).get_string_from_utf8())
	if not obj is Dictionary or not obj.get("asset", {}) is Dictionary or str(obj.get("asset", {}).get("version", "")) != "2.0":
		return false
	for key in ["animations", "skins", "cameras", "extensionsUsed", "extensionsRequired", "extensions"]:
		if obj.has(key):
			return false
	var buffers = obj.get("buffers", [])
	if not buffers is Array or buffers.size() != 1 or not buffers[0] is Dictionary or buffers[0].has("uri"):
		return false
	if int(buffers[0].get("byteLength", -1)) < 0 or int(buffers[0].get("byteLength", -1)) > blen:
		return false
	var views = obj.get("bufferViews", [])
	var images = obj.get("images", [])
	if not views is Array or views.size() > 1024 or not images is Array or images.size() > 16:
		return false
	for view in views:
		if not view is Dictionary:
			return false
		var offset: int = int(view.get("byteOffset", 0))
		var length: int = int(view.get("byteLength", -1))
		if int(view.get("buffer", -1)) != 0 or offset < 0 or length < 0 or offset + length > blen:
			return false
	for im in images:
		if not im is Dictionary or im.has("uri") or im.get("mimeType", "") != "image/png":
			return false
		var vi: int = int(im.get("bufferView", -1))
		if vi < 0 or vi >= views.size():
			return false
		var off: int = p + 8 + int(views[vi].get("byteOffset",0))
		if int(views[vi]["byteLength"]) < 24 or data.decode_u32(off) != 0x474e5089:
			return false
		var width: int = (int(data[off+16]) << 24) | (int(data[off+17]) << 16) | (int(data[off+18]) << 8) | int(data[off+19])
		var height: int = (int(data[off+20]) << 24) | (int(data[off+21]) << 16) | (int(data[off+22]) << 8) | int(data[off+23])
		if width < 1 or height < 1 or width > 2048 or height > 2048:
			return false
	var accessors = obj.get("accessors", [])
	var nodes = obj.get("nodes", [])
	if not accessors is Array or accessors.size() > 1024 or not nodes is Array or nodes.size() > 256:
		return false
	var count: int = 0
	for ac in accessors:
		if not ac is Dictionary or ac.has("sparse"):
			return false
		var n: int = int(ac.get("count", -1))
		if n < 1 or n > 300000:
			return false
		count += n
		if count > 900000:
			return false
	return true

func _valid_visual_index(obj: Variant) -> bool:
	if not obj is Dictionary or obj.get("schema",0) != 1 or not obj.get("models", null) is Array:
		return false
	if obj["models"].size() > 64:
		return false
	var seen: Dictionary = {}
	for model in obj["models"]:
		if not model is Dictionary or not model.get("file", null) is String or not _model_path(model["file"]) or seen.has(model["file"]):
			return false
		seen[model["file"]] = true
		var xyz = model.get("origin", [])
		if not xyz is Array or xyz.size() != 3:
			return false
		for q in xyz:
			if not (q is float or q is int) or not is_finite(float(q)) or absf(float(q)) > 30000.0:
				return false
		var radius = model.get("radius",0)
		if not (radius is int or radius is float) or not is_finite(float(radius)) or float(radius) < 50.0 or float(radius) > 1500.0:
			return false
	return true

func _load_visual_index() -> void:
	visual_specs = []
	if not FileAccess.file_exists("res://" + VIS_INDEX):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://" + VIS_INDEX))
	if not _valid_visual_index(parsed):
		push_warning("Konin R10039: invalid visual index")
		return
	visual_specs = parsed["models"]

func _v27_toggle_runtime() -> void:
	if is_instance_valid(v27_runtime):
		v27_runtime.call("toggle")
	_refresh()

func _process(delta: float) -> void:
	if is_instance_valid(v27_status):
		v27_status.text = "V27 | %d FPS" % Engine.get_frames_per_second()
	if startup_pending and get_tree().current_scene != null:
		startup_pending = false
		DirAccess.remove_absolute(BOOT)
	if visual_specs.is_empty() or get_tree().paused:
		return
	visual_clock += delta
	if visual_clock < 0.8:
		return
	visual_clock = 0.0
	var current = get_tree().current_scene
	var camera = get_viewport().get_camera_3d()
	if current == null or camera == null:
		return
	if not is_instance_valid(visual_scene) or current != visual_scene:
		for node in visual_nodes.values():
			if is_instance_valid(node):
				node.queue_free()
		visual_nodes.clear()
		visual_failures.clear()
		visual_scene = current
	var loaded: bool = false
	for spec in visual_specs:
		var path: String = spec["file"]
		var xyz: Array = spec["origin"]
		var pos := Vector3(float(xyz[0]),float(xyz[1]),float(xyz[2]))
		var distance: float = camera.global_position.distance_to(pos)
		if visual_nodes.has(path):
			if distance > float(spec["radius"]) + 150.0:
				var node = visual_nodes[path]
				if is_instance_valid(node):
					node.queue_free()
				visual_nodes.erase(path)
			continue
		if loaded or visual_failures.has(path) or distance > float(spec["radius"]):
			continue
		loaded = true
		var bytes = FileAccess.get_file_as_bytes("res://" + path)
		if not _valid_glb(bytes):
			visual_failures[path] = true
			push_warning("Konin R10039: invalid GLB " + path)
			continue
		var own_marker: bool = not FileAccess.file_exists(BOOT)
		if own_marker:
			var marker = FileAccess.open(BOOT, FileAccess.WRITE)
			if marker == null:
				visual_failures[path] = true
				continue
			marker.store_string("GLB " + path)
			marker.flush()
			marker.close()
		var model := _load_glb_scene("res://" + path, bytes)
		if not model is Node3D:
			if own_marker:
				DirAccess.remove_absolute(BOOT)
			if model != null:
				model.free()
			visual_failures[path] = true
			continue
		current.add_child(model)
		model.global_position = pos
		visual_nodes[path] = model
		if own_marker:
			DirAccess.remove_absolute(BOOT)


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
