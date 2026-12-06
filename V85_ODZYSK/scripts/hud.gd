extends Control

var game: Node3D
var font: Font = preload("res://assets/DejaVuSans.ttf")
var pressed: Dictionary = {}
var pointer_actions: Dictionary = {}
var areas: Dictionary = {}
var clicked_mouse: String = ""
var result = false
var result_win = false
var result_reason = ""
var quality_level = 1
var credits_open = false
var map_open: bool = false
const CITY_OVERVIEW = preload("res://assets/r10025/overview.png")

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)

var redraw_timer:= 0.0
var map_cache: Array = []
var map_cache_origin:= Vector3(1000000000.0, 0, 1000000000.0)
var map_cache_large:= false
func _process(delta: float) -> void :
	redraw_timer -= delta
	if redraw_timer <= 0.0:
		redraw_timer = 0.1 if OS.has_feature("mobile") else 0.033
		queue_redraw()

func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed.clear()
		pointer_actions.clear()
		clicked_mouse = ""

func _measure() -> void :
	var sz: Vector2 = size
	var k: float = min(sz.x / 1280.0, sz.y / 720.0)
	var side: float = 136.0 * k
	var gap: float = 14.0 * k
	var x: float = 24.0 * k
	var y: float = sz.y - side - 24.0 * k
	areas = {
		"left": Rect2(x, y, side, side), 
		"right": Rect2(x + side + gap, y, side, side), 
		"hand": Rect2(sz.x - 3.0 * side - 2.0 * gap - x, y, side, side), 
		"brake": Rect2(sz.x - 2.0 * side - gap - x, y, side, side), 
		"gas": Rect2(sz.x - side - x, y, side, side), 
		"retry": Rect2(sz.x * 0.5 - 130 * k, sz.y * 0.5 + 70 * k, 260 * k, 65 * k), 
		"credits": Rect2(sz.x * 0.5 - 65 * k, sz.y - 54 * k, 130 * k, 36 * k), 
		"interact": Rect2(sz.x * 0.5 - 105 * k, sz.y - 113 * k, 210 * k, 48 * k), 
		"map": Rect2(sz.x - 264 * k, 126 * k, 112 * k, 42 * k), 
		"minimap": Rect2(20 * k, 126 * k, 220 * k, 220 * k), 
		"quality": Rect2(sz.x - 140 * k, 126 * k, 120 * k, 42 * k), 
		"lights": Rect2(sz.x - 140 * k, 180 * k, 120 * k, 40 * k), 
		"indicator_left": Rect2(sz.x - 264 * k, 180 * k, 54 * k, 40 * k), 
		"indicator_right": Rect2(sz.x - 203 * k, 180 * k, 54 * k, 40 * k), 
		"cargo": Rect2(sz.x - 140 * k, 230 * k, 120 * k, 40 * k), 
		"map_close": Rect2(sz.x * 0.5 + 288 * k, sz.y * 0.5 - 237 * k, 145 * k, 48 * k), 
		"mission08_action": Rect2(sz.x * 0.5 - 190 * k, sz.y * 0.5 + 28 * k, 180 * k, 40 * k), 
		"mission08_cancel": Rect2(sz.x * 0.5 + 10 * k, sz.y * 0.5 + 28 * k, 180 * k, 40 * k), 
		"preview": Rect2(sz.x * 0.5 + 22 * k, sz.y * 0.5 + 100 * k, 390 * k, 45 * k)
	}

func _action_at(point: Vector2) -> String:
	for action in ["left", "right", "hand", "brake", "gas"]:
		if areas.has(action) and areas[action].has_point(point):
			return action
	return ""

func _menu_at(point: Vector2) -> bool:
	if map_open:
		if areas["map_close"].has_point(point):
			map_open = false
		elif areas["preview"].has_point(point) and is_instance_valid(game.city_r10025):
			game.city_r10025.toggle_preview()
		return true
	if result:
		if areas["retry"].has_point(point):
			game.restart_game()
		return true
	if is_instance_valid(game.mission08) and not credits_open:
		if game.mission08.action_label() != "" and areas["mission08_action"].has_point(point):
			game.mission08.action()
			return true
		if game.mission08.state in [1, 2, 3, 4, 6] and areas["mission08_cancel"].has_point(point):
			game.mission08.cancel()
			return true
	if areas["map"].has_point(point) or areas["minimap"].has_point(point):
		map_open = true
		credits_open = false
		pointer_actions.clear()
		clicked_mouse = ""
		_rebuild_pressed()
		return true
	if areas["quality"].has_point(point):
		game.toggle_graphics()
		return true
	if not game.on_foot:
		if areas["lights"].has_point(point):
			game.toggle_headlights()
			return true
		if areas["indicator_left"].has_point(point):
			game.toggle_indicator(-1)
			return true
		if areas["indicator_right"].has_point(point):
			game.toggle_indicator(1)
			return true
		if game.can_toggle_cargo() and areas["cargo"].has_point(point):
			game.toggle_cargo()
			return true
	if areas["interact"].has_point(point):
		game.interact_car()
		return true
	if areas["credits"].has_point(point):
		credits_open = not credits_open
		return true
	return false

func _input(event: InputEvent) -> void :
	if size == Vector2.ZERO:
		return
	_measure()
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _menu_at(touch.position):
				return
			var action: String = _action_at(touch.position)
			if action != "":
				pointer_actions[touch.index] = action
		else:
			pointer_actions.erase(touch.index)
		_rebuild_pressed()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if pointer_actions.has(drag.index):
			var current: String = pointer_actions[drag.index]
			var next: String = _action_at(drag.position)


			if (["left", "right"].has(current) and ["left", "right"].has(next)) or (["gas", "brake"].has(current) and ["gas", "brake"].has(next)):
				pointer_actions[drag.index] = next
			_rebuild_pressed()
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				if _menu_at(mouse.position):
					return
				clicked_mouse = _action_at(mouse.position)
			else:
				clicked_mouse = ""
			_rebuild_pressed()

func _rebuild_pressed() -> void :
	queue_redraw()
	pressed.clear()
	for action in pointer_actions.values():
		if action != "":
			pressed[action] = true
	if clicked_mouse != "":
		pressed[clicked_mouse] = true

func held(action: String) -> bool:
	return pressed.has(action)

func _panel(rect: Rect2, color: Color) -> void :
	draw_rect(rect, color, true)
	draw_rect(rect, Color(0.9, 0.97, 1, 0.18), false, 1.5)

func _text(text: String, pos: Vector2, size_px: int, color: Color = Color.WHITE) -> void :
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func _button(action: String, label: String, accent: Color, k: float) -> void :
	var r: Rect2 = areas[action]
	var bg:= Color(0.025, 0.04, 0.06, 0.77)
	if held(action):
		bg = Color(accent.r, accent.g, accent.b, 0.86)
	_panel(r, bg)
	var string_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k))
	_text(label, Vector2(r.position.x + (r.size.x - string_size.x) * 0.5, r.position.y + r.size.y * 0.58), int(22 * k))

func _road_color(name: String) -> Color:
	match name:
		"Wojska Polskiego": return Color("f0a65d")
		"Wiejska": return Color("ee8775")
		"Trasa Warszawska", "Poznańska": return Color("e9c15c")
		"Dworcowa": return Color("62c5e3")
		"Kolejowa", "Rondo Witolda Friemanna": return Color("86d59a")
		"Dworzec autobusowy": return Color("f6e7a5")
		"3 Maja": return Color("f6c252")
		"Plac Wolności": return Color("efb55a")
		"Przechodnia": return Color("dda376")
		"Zofii Urbanowskiej": return Color("a9d38a")
		"Stanisława Staszica": return Color("50c7f5")
		"Kościelna": return Color("f07f77")
		"Targowa": return Color("83d882")
		"Zamkowa": return Color("cda2f5")
		"Plac Zamkowy": return Color("f2a7cb")
		"PCK": return Color("f29c50")
		"Wiosny Ludów": return Color("55d6bd")
		"Gwoździarska": return Color("e7df81")
	return Color("d3dbe0")



func _clip_road(a: Vector2, b: Vector2, rect: Rect2) -> PackedVector2Array:
	var d:= b - a
	var t0:= 0.0
	var t1:= 1.0
	var ps:= [ - d.x, d.x, - d.y, d.y]
	var qs:= [a.x - rect.position.x, rect.end.x - a.x, a.y - rect.position.y, rect.end.y - a.y]
	for i in range(4):
		var p: float = ps[i]
		var q: float = qs[i]
		if absf(p) < 1e-05:
			if q < 0.0:
				return PackedVector2Array()
			continue
		var r: float = q / p
		if p < 0.0:
			t0 = maxf(t0, r)
		else:
			t1 = minf(t1, r)
		if t0 > t1:
			return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])

func _draw_road_network(rect: Rect2, k: float, large: bool) -> void :
	draw_rect(rect, Color(0.045, 0.09, 0.105, 0.98), true)
	var actor: CharacterBody3D = game.active_player()
	var extent:= Vector2(850, 780) if large else Vector2(330, 300)
	var scale: float = minf(rect.size.x / extent.x, rect.size.y / extent.y)
	var origin: Vector2 = rect.get_center() - Vector2(actor.global_position.x, actor.global_position.z) * scale
	var roads: Array = game.map_roads
	if is_instance_valid(game.city_r10025):
		if map_cache_large != large or map_cache_origin.distance_squared_to(actor.global_position) > 400.0:
			map_cache = game.city_r10025.nearby(actor.global_position, maxf(extent.x, extent.y) * 0.75)
			map_cache_origin = actor.global_position
			map_cache_large = large
		roads = map_cache
	for road in roads:
		var coords: Array = road.get("coordinates_m", [])
		if coords.size() != 2:
			continue
		var a:= origin + Vector2(float(coords[0][0]), - float(coords[0][1])) * scale
		var b:= origin + Vector2(float(coords[1][0]), - float(coords[1][1])) * scale
		var clipped:= _clip_road(a, b, rect)
		if clipped.size() != 2:
			continue
		draw_line(clipped[0], clipped[1], Color(0.01, 0.025, 0.03), (8.5 if large else 11.0) * scale)
		draw_line(clipped[0], clipped[1], _road_color(str(road.get("name", ""))), (5.0 if large else 7.0) * scale)
	if is_instance_valid(game.mission08):
		var mission_goal = game.mission08.goal()
		if mission_goal != null:
			var m: Vector2 = origin + Vector2(mission_goal.x, mission_goal.z) * scale
			m = m.clamp(rect.position + Vector2.ONE * 8 * k, rect.end - Vector2.ONE * 8 * k)
			draw_circle(m, 7 * k, Color("ffd05a"))
	var marker: Vector2 = rect.get_center()
	var world_forward: Vector3 = - actor.global_transform.basis.z
	var forward:= Vector2(world_forward.x, world_forward.z).normalized()
	var side:= Vector2( - forward.y, forward.x)
	var marker_size: float = (10.0 if large else 8.0) * k
	draw_circle(marker, marker_size * 1.25, Color(0.03, 0.04, 0.05, 0.92))
	draw_colored_polygon(PackedVector2Array([marker + forward * marker_size * 1.35, marker - forward * marker_size * 0.8 + side * marker_size * 0.85, marker - forward * marker_size * 0.8 - side * marker_size * 0.85]), Color.WHITE)
	draw_circle(marker, marker_size * 0.36, Color("ee533a"))

func _draw_minimap(k: float) -> void :
	var panel: Rect2 = areas["minimap"]
	_panel(panel, Color(0.015, 0.035, 0.045, 0.94))
	_text("MAPA  •  DOTKNIJ", panel.position + Vector2(13 * k, 22 * k), int(15 * k), Color(0.9, 0.97, 0.97))
	_draw_road_network(Rect2(panel.position + Vector2(15 * k, 30 * k), Vector2(190 * k, 175 * k)), k, false)

func _draw_map(w: float, h: float, k: float) -> void :
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.03, 0.78), true)
	var panel:= Rect2(w * 0.5 - 465 * k, h * 0.5 - 260 * k, 930 * k, 520 * k)
	_panel(panel, Color(0.025, 0.045, 0.055, 0.99))
	_text("KONIN – CAŁE MIASTO", panel.position + Vector2(27 * k, 46 * k), int(27 * k), Color(0.9, 1, 0.95))
	_panel(areas["map_close"], Color(0.1, 0.3, 0.27, 1))
	_text("ZAMKNIJ", areas["map_close"].position + Vector2(20 * k, 32 * k), int(19 * k))
	var map_rect:= Rect2(panel.position + Vector2(67 * k, 66 * k), Vector2(312 * k, 390 * k))
	draw_texture_rect(CITY_OVERVIEW, map_rect, false)
	var data = game.city_r10025
	if is_instance_valid(data) and data.bounds.size() == 4:
		var pos: Vector3 = game.active_player().global_position
		var u:= inverse_lerp(float(data.bounds[0]), float(data.bounds[2]), pos.x)
		var v:= inverse_lerp(float(data.bounds[3]), float(data.bounds[1]), - pos.z)
		if u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0:
			var marker:= map_rect.position + Vector2(u, v) * map_rect.size
			draw_circle(marker, 6 * k, Color.WHITE)
			draw_circle(marker, 4 * k, Color("ee533a"))
	if is_instance_valid(game.mission08) and is_instance_valid(data) and data.bounds.size() == 4:
		var target = game.mission08.goal()
		if target != null:
			var mu: float = inverse_lerp(float(data.bounds[0]), float(data.bounds[2]), target.x)
			var mv: float = inverse_lerp(float(data.bounds[3]), float(data.bounds[1]), - target.z)
			if mu >= 0.0 and mu <= 1.0 and mv >= 0.0 and mv <= 1.0:
				draw_circle(map_rect.position + Vector2(mu, mv) * map_rect.size, 7 * k, Color("ffd05a"))
	var legend:= panel.position + Vector2(486 * k, 105 * k)
	_text("●  TWOJA POZYCJA", legend, int(21 * k), Color.WHITE)
	_text("517 nazw ulic drogowych", legend + Vector2(0, 40 * k), int(18 * k))
	_text("4 791 osi drogowych", legend + Vector2(0, 70 * k), int(18 * k))
	_text("5 107 osi pozostałych", legend + Vector2(0, 100 * k), int(18 * k))
	_text("Drogi 3D włączone • mapa OSM", legend + Vector2(0, 145 * k), int(15 * k))
	_text("Wysokości i szerokości: do pomiaru", legend + Vector2(0, 170 * k), int(15 * k))
	_panel(areas["preview"], Color(0.12, 0.36, 0.25, 1) if is_instance_valid(data) and data.enabled else Color(0.1, 0.2, 0.23, 1))
	_text("PODGLĄD INFRA + OZN.: " + ("WŁ." if is_instance_valid(data) and data.enabled else "WYŁ."), areas["preview"].position + Vector2(12 * k, 29 * k), int(16 * k))
	_text("Drogi z kolizją • wersja robocza", legend + Vector2(0, 306 * k), int(15 * k))
	_text("Dane: © OpenStreetMap contributors · ODbL", panel.position + Vector2(27 * k, 499 * k), int(14 * k), Color(0.7, 0.8, 0.77))

func _draw() -> void :
	if game == null:
		return
	_measure()
	var w: float = size.x
	var h: float = size.y
	var k: float = min(w / 1280.0, h / 720.0)
	_panel(Rect2(20 * k, 18 * k, 274 * k, 98 * k), Color(0.02, 0.035, 0.05, 0.76))
	_text("KONIN  •  UCIECZKA", Vector2(34 * k, 44 * k), int(17 * k), Color(0.72, 0.85, 0.89))
	_text("PIESZO" if game.on_foot else str(int(round(game.car_speed_kmh()))) + " km/h", Vector2(34 * k, 97 * k), int(38 * k if game.on_foot else 42 * k))
	_panel(Rect2(w * 0.5 - 128 * k, 18 * k, 256 * k, 80 * k), Color(0.02, 0.035, 0.05, 0.76))
	if game.wanted_level == 0:
		_text("SWOBODNA GRA", Vector2(w * 0.5 - 76 * k, 45 * k), int(17 * k), Color(0.49, 1, 0.8))
		_text("SPOKÓJ", Vector2(w * 0.5 - 55 * k, 80 * k), int(26 * k))
	else:
		_text(game.police_status(), Vector2(w * 0.5 - 100 * k, 45 * k), int(16 * k), Color(1, 0.73, 0.42))
		_text("★".repeat(game.wanted_level) + "☆".repeat(3 - game.wanted_level), Vector2(w * 0.5 - 48 * k, 80 * k), int(28 * k), Color(1, 0.82, 0.36))
	_panel(Rect2(w - 264 * k, 18 * k, 244 * k, 98 * k), Color(0.02, 0.035, 0.05, 0.76))
	_text(str(game.current_street).to_upper(), Vector2(w - 250 * k, 44 * k), int(15 * k), Color(0.74, 0.89, 0.9))
	_text("NA PIECHOTĘ" if game.on_foot else "W SAMOCHODZIE", Vector2(w - 250 * k, 82 * k), int(18 * k), Color(0.49, 1, 0.8))
	_panel(areas["map"], Color(0.04, 0.19, 0.16, 0.88))
	_text("MAPA", areas["map"].position + Vector2(28 * k, 27 * k), int(16 * k))
	_panel(areas["quality"], Color(0.04, 0.19, 0.16, 0.88))
	_text("ŁADNIEJ" if game.light_graphics else "PŁYNNIEJ", areas["quality"].position + Vector2(12 * k, 27 * k), int(15 * k))
	if not game.on_foot:
		var detail = game.car.get_node("VehicleDetails")
		_panel(areas["lights"], Color(0.12, 0.38, 0.28, 0.96) if game.headlights_enabled else Color(0.04, 0.19, 0.16, 0.88))
		_text("ŚWIATŁA", areas["lights"].position + Vector2(12 * k, 26 * k), int(15 * k))
		for a in ["indicator_left", "indicator_right"]:
			var mode:= -1 if a == "indicator_left" else 1
			_panel(areas[a], Color(0.6, 0.33, 0.06, 0.96) if detail.indicator_mode == mode else Color(0.04, 0.19, 0.16, 0.88))
			_text("←" if mode == -1 else "→", areas[a].position + Vector2(15 * k, 27 * k), int(21 * k))
		if game.can_toggle_cargo():
			_panel(areas["cargo"], Color(0.12, 0.38, 0.28, 0.96) if detail.cargo_target else Color(0.04, 0.19, 0.16, 0.88))
			_text("ŁADOWNIA", areas["cargo"].position + Vector2(9 * k, 26 * k), int(15 * k))
	if not map_open: _draw_minimap(k)
	_text("FPS " + str(Engine.get_frames_per_second()), Vector2(35 * k, 118 * k), int(13 * k), Color(0.8, 0.9, 0.9))
	_button("left", "◀", Color(0.14, 0.45, 0.62), k)
	_button("right", "▶", Color(0.14, 0.45, 0.62), k)
	_button("hand", "BIEG" if game.on_foot else "RĘCZNY", Color(0.65, 0.4, 0.12), k)
	_button("brake", "WSTECZ" if game.on_foot else "HAM/WST", Color(0.62, 0.2, 0.15), k)
	_button("gas", "IDŹ" if game.on_foot else "GAZ", Color(0.08, 0.47, 0.35), k)
	_panel(areas["credits"], Color(0.02, 0.035, 0.05, 0.8))
	_text("ŹRÓDŁA", areas["credits"].position + Vector2(24 * k, 24 * k), int(16 * k), Color(0.78, 0.86, 0.88))
	_panel(areas["interact"], Color(0.08, 0.32, 0.26, 0.96))
	_text("WSIĄDŹ" if game.on_foot else "WYSIĄDŹ", areas["interact"].position + Vector2(44 * k, 31 * k), int(20 * k), Color(0.9, 1, 0.95))
	if credits_open and not result:
		_panel(Rect2(w * 0.5 - 370 * k, h * 0.5 - 130 * k, 740 * k, 245 * k), Color(0.02, 0.035, 0.05, 0.96))
		_text("Mapa: © OpenStreetMap contributors", Vector2(w * 0.5 - 345 * k, h * 0.5 - 94 * k), int(18 * k))
		_text("openstreetmap.org/copyright", Vector2(w * 0.5 - 345 * k, h * 0.5 - 64 * k), int(16 * k))
		_text("Budynki i ortofoto: GUGiK / geoportal.gov.pl", Vector2(w * 0.5 - 345 * k, h * 0.5 - 32 * k), int(16 * k))
		_text("Samochody: tevy.dev, CC0  •  Tekstury: Poly Haven, CC0", Vector2(w * 0.5 - 345 * k, h * 0.5), int(16 * k))
		_text("Czcionka: DejaVu Sans  •  Silnik: Godot Engine", Vector2(w * 0.5 - 345 * k, h * 0.5 + 32 * k), int(16 * k))
		_text("Pełne informacje o licencjach są w pliku CREDITS w projekcie.", Vector2(w * 0.5 - 345 * k, h * 0.5 + 64 * k), int(16 * k))
	if game.notice_time > 0.0:
		var note: String = game.notice
		var tw: float = font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k)).x
		_panel(Rect2(w * 0.5 - tw * 0.5 - 14 * k, 110 * k, tw + 28 * k, 36 * k), Color(0.02, 0.035, 0.05, 0.9))
		_text(note, Vector2(w * 0.5 - tw * 0.5, 135 * k), int(18 * k), Color(1, 0.88, 0.65))
	if not map_open and not result and not credits_open and is_instance_valid(game.mission08):
		_draw_mission08(w, h, k)
	if map_open and not result:
		_draw_map(w, h, k)
	if result:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.03, 0.72), true)
		var panel = Rect2(w * 0.5 - 240 * k, h * 0.5 - 145 * k, 480 * k, 320 * k)
		_panel(panel, Color(0.035, 0.055, 0.07, 0.97))
		var title = "UCIECZKA UDANA" if result_win else "ZŁAPANY"
		_text(title, Vector2(w * 0.5 - 170 * k, h * 0.5 - 45 * k), int(35 * k), Color(0.46, 1, 0.78) if result_win else Color(1, 0.49, 0.4))
		_text(result_reason, Vector2(w * 0.5 - 170 * k, h * 0.5 + 4 * k), int(18 * k), Color(0.85, 0.91, 0.93))
		_panel(areas["retry"], Color(0.06, 0.5, 0.39, 1))
		_text("JESZCZE RAZ", Vector2(areas["retry"].position.x + 36 * k, areas["retry"].position.y + 42 * k), int(24 * k))

func _draw_mission08(w: float, h: float, k: float) -> void :
	var m = game.mission08
	var goal_text: String = m.objective()
	if goal_text != "":
		_panel(Rect2(w * 0.5 - 265 * k, 153 * k, 530 * k, 76 * k), Color(0.02, 0.035, 0.05, 0.92))
		_text("SZYBKIE ZAKUPY", Vector2(w * 0.5 - 249 * k, 174 * k), int(15 * k), Color("ffd05a"))
		_text(goal_text, Vector2(w * 0.5 - 249 * k, 199 * k), int(17 * k))
		if m.state == 3:
			var ratio: float = clampf(m.escape_time / 7.0, 0.0, 1.0)
			draw_rect(Rect2(w * 0.5 - 249 * k, 211 * k, 498 * k, 5 * k), Color(0.2, 0.25, 0.28), true)
			draw_rect(Rect2(w * 0.5 - 249 * k, 211 * k, 498 * k * ratio, 5 * k), Color("ffd05a"), true)
		else:
			var target = m.goal()
			if target != null:
				var meters: float = m.distance(game.active_player().global_position, target)
				_text("%d m" % int(meters), Vector2(w * 0.5 + 185 * k, 174 * k), int(14 * k), Color(0.82, 0.88, 0.92))
	if m.subtitle_time > 0:
		var width: float = minf(700 * k, font.get_string_size(m.subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k)).x + 34 * k)
		_panel(Rect2(w * 0.5 - width * 0.5, h - 218 * k, width, 42 * k), Color(0.02, 0.035, 0.05, 0.91))
		_text(m.subtitle, Vector2(w * 0.5 - width * 0.5 + 17 * k, h - 191 * k), int(17 * k))
	if m.action_label() != "":
		_button("mission08_action", m.action_label(), Color("ffd05a"), k)
	if m.state in [1, 2, 3, 4, 6]:
		_button("mission08_cancel", "ANULUJ", Color("ba5145"), k)

func show_result(win: bool, why: String) -> void :
	pressed.clear()
	pointer_actions.clear()
	clicked_mouse = ""
	map_open = false
	result = true
	result_win = win
	result_reason = why
