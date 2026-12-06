extends RefCounted

var groups: Dictionary = {}
var vertical_offset:= 0.0
var window_count:= 0
var door_count:= 0
var walls_count:= 0
const CELL:= 64.0

func _part(p: Vector3, tangent: Vector3, normal: Vector3, size: Vector3, color: Color, kind: int) -> void :
	if minf(size.x, minf(size.y, size.z)) <= 0.0:
		return
	p.y += vertical_offset
	var key:= Vector3i(floori(p.x / CELL), floori(p.z / CELL), kind)
	if not groups.has(key):
		groups[key] = []

	groups[key].append([Transform3D(Basis(tangent * size.x, Vector3.UP * size.y, normal * size.z), p), color])

func add_wall(a: Vector3, b: Vector3, h: float, normal: Vector3, entrance: bool, windows: bool = true, style: int = -1, building_seed: int = -1, bottom: float = 0.0, mapped_floors: int = 0, allow_projection: bool = true, preferred_door_bay: int = -1, optimized_bays: int = 0, route_detail: bool = false, route_shop: bool = false) -> void :
	var length:= a.distance_to(b)
	if not is_finite(length) or not is_finite(h) or not is_finite(bottom) or length < 0.85 or h - bottom < 1.65 or normal.length_squared() < 0.01:
		return
	walls_count += 1
	var t:= Vector3.UP.cross(normal).normalized()
	var axis:= (b - a).normalized()
	var seed:= absi(roundi(a.x * 47.0 + a.z * 113.0)) if building_seed < 0 else building_seed
	if style < 0:
		style = 3 if h >= 12.0 else (2 if h >= 8.4 else 1)
	var trim: Color = [Color("d4c8b7"), Color("a79885"), Color("bfc0b6"), Color("ddd8c6"), Color("c3b9ab")][seed % 5]
	var frame: Color = [Color("e8e4d8"), Color("665043"), Color("383c3d"), Color("c4c6bf")][seed % 4]
	var glass: Color = [Color("354953"), Color("536b76"), Color("3b535a"), Color("6c777b")][seed % 4]
	if style == 0 or style == 4:
		trim = Color("9da5a2") if seed % 2 == 0 else Color("c4c6bd")
		frame = Color("505a5c")
	var row_target:= 2.85 if style != 4 else 3.8
	var bay_target:= float([2.4, 2.25, 2.6, 2.85, 4.2][style])
	var rows:= mapped_floors if mapped_floors > 0 else maxi(1, floori(h / row_target))
	rows = clampi(rows, 1, 128)
	var floor_h:= h / float(rows)
	var bays:= optimized_bays if optimized_bays > 0 else maxi(1, floori(length / bay_target))
	bays = clampi(bays, 1, 512)
	var bay_width:= length / float(bays)
	var door_bay:= clampi(preferred_door_bay, 0, bays - 1) if preferred_door_bay >= 0 else floori(float(bays) / 2.0)
	var first_window:= window_count

	if entrance and bottom < 0.01 and (style == 0 or style == 4):

		var dw:= minf(length * 0.8, 2.9 if style == 0 else 4.1)
		var dh:= minf(h - 0.16, 2.35 if style == 0 else 3.65)
		var d:= (a + b) * 0.5 + Vector3.UP * (dh * 0.5 + 0.035)
		_part(d + normal * 0.055, t, normal, Vector3(dw + 0.13, dh + 0.12, 0.11), trim, 0)
		_part(d + normal * 0.12, t, normal, Vector3(dw, dh, 0.05), Color("68716e") if seed % 2 == 0 else Color("505e64"), 0)
		for k in range(1, 6):
			_part(d + Vector3.UP * (dh * (float(k) / 6.0 - 0.5)) + normal * 0.15, t, normal, Vector3(dw * 0.95, 0.025, 0.02), frame, 2)
		_part(d - Vector3.UP * (dh * 0.26) + normal * (0.158 if route_detail else 0.17), t, normal, Vector3(0.17, 0.05, 0.06), Color("c3c6c1"), 2)
		_part(d + Vector3.UP * (dh * 0.3) + normal * 0.155, t, normal, Vector3(dw * 0.62, 0.2, 0.025), glass, 1)
		door_count += 1
	for col in range(bays):
		var p:= a + axis * (float(col) + 0.5) * bay_width
		for row in range(rows):
			var level:= float(row) * floor_h
			if level + floor_h < bottom + 0.3:
				continue
			if row == 0 and entrance and col == door_bay and bottom < 0.01 and length >= 1.35 and h >= 1.75:
				if style == 0 or style == 4:
					continue
				var dw:= minf(1.45 if style == 3 else 1.12, bay_width * 0.74)
				var dh:= minf(2.25, h - 0.13)
				if route_detail or route_shop:
					dh = minf(dh, maxf(1.7, floor_h - 0.12))
				var d:= p + Vector3.UP * (dh * 0.5 + 0.035)
				_part(d + normal * 0.065, t, normal, Vector3(dw + 0.18, dh + 0.12, 0.13), trim, 0)
				_part(d + normal * 0.14, t, normal, Vector3(dw, dh, 0.06), Color("57463b") if seed % 2 == 0 else Color("414947"), 0)
				var door_glass_h:= minf(0.55, dh * 0.26) if route_detail else 0.55
				var door_glass_y:= dh * 0.21 if route_detail else 0.43
				_part(d + Vector3.UP * door_glass_y + normal * 0.178, t, normal, Vector3(dw * 0.68, door_glass_h, 0.018), glass, 1)
				if route_detail and dw > 0.6:
					for side in [-1.0, 1.0]:
						_part(d + t * (side * dw * 0.36) + Vector3.UP * door_glass_y + normal * 0.182, t, normal, Vector3(0.026, door_glass_h + 0.04, 0.018), frame, 2)
				_part(d + t * (dw * 0.32) + normal * (0.178 if route_detail else 0.19), t, normal, Vector3(0.09, 0.045, 0.02 if route_detail else 0.06), Color("bfa574"), 2)

				_part(d - Vector3.UP * (dh * 0.27) + normal * 0.176, t, normal, Vector3(dw * 0.68, dh * 0.29, 0.016), Color("665b50") if seed % 2 == 0 else Color("525c5d"), 2)
				_part(d - Vector3.UP * (dh * 0.43) + normal * 0.18, t, normal, Vector3(dw * 0.86, 0.1, 0.018), Color("8b8d86"), 2)
				if route_detail and dw > 0.6 and dh > 1.75:
					_part(d + t * (dw * 0.32) + normal * 0.189 - Vector3.UP * 0.105, t, normal, Vector3(0.035, 0.14, 0.018), Color("a8a39a"), 2)
				if bay_width > dw + 0.55:
					var bell:= p + t * (dw * 0.5 + 0.14) + Vector3.UP * (minf(1.35, dh - 0.2) if route_detail else 1.35) + normal * 0.09
					_part(bell, t, normal, Vector3(0.1, 0.19, 0.05), Color("4e5455"), 2)
					_part(bell + normal * 0.03 - Vector3.UP * 0.045, t, normal, Vector3(0.047, 0.045, 0.015), Color("d2d3cc"), 2)
				_part(p + normal * (0.09 if route_detail else 0.16) + Vector3.UP * 0.065, t, normal, Vector3(dw + 0.2, 0.13, 0.18 if route_detail else 0.28), trim, 2)
				if allow_projection and (style == 2 or style == 3) and ( not route_detail or (dh + 0.26 < floor_h and dw + 0.5 < bay_width)):
					_part(p + Vector3.UP * (dh + 0.15) + normal * (0.12 if route_detail else 0.29), t, normal, Vector3(dw + 0.48, 0.13, 0.24 if route_detail else 0.58), trim, 2)
					if route_detail:
						_part(p + Vector3.UP * (dh + 0.095) + normal * 0.22, t, normal, Vector3(dw + 0.4, 0.065, 0.04), trim.darkened(0.22), 2)
				if route_detail and dh > 1.9 and dw > 0.55:

					if floor_h > dh + 0.25 and bay_width > dw + 0.3:
						_part(p + Vector3.UP * (dh + 0.15) + normal * 0.068, t, normal, Vector3(dw + 0.25, 0.1, 0.12), trim, 2)
					for edge in [-1.0, 1.0]:
						_part(d + t * (edge * (dw * 0.43)) + normal * 0.178, t, normal, Vector3(0.035, dh * 0.92, 0.012), frame, 2)
					_part(d + Vector3.UP * (dh * 0.43) + normal * 0.176, t, normal, Vector3(dw * 0.88, 0.045, 0.018), frame, 2)
				door_count += 1
				continue
			if not windows:
				continue

			if entrance and row == 0 and (style == 0 or style == 4) and absf((float(col) + 0.5) * bay_width - length * 0.5) < minf(length * 0.8, 2.9 if style == 0 else 4.1) * 0.5 + bay_width * 0.45:
				continue
			var wh:= minf(1.45, floor_h * 0.54)
			var ww:= minf(1.22, bay_width * 0.64)
			var cy:= level + floor_h * 0.55
			var balcony:= allow_projection and style == 3 and row > 0 and (seed + col) % 3 == 0 and bay_width > 2.2 and level + 0.02 > bottom + 0.1
			if style == 0:
				wh = minf(0.55, floor_h * 0.3)
				ww = minf(0.85, bay_width * 0.6)
				cy = level + floor_h * 0.72
			elif style == 4:
				wh = minf(0.85, floor_h * 0.38)
				ww = minf(2.45, bay_width * 0.76)
				cy = level + floor_h * 0.72
			elif style == 3:
				ww = minf(1.85, bay_width * 0.73)
				if balcony:

					wh = minf(2.22, floor_h * 0.8)
					cy = level + 0.1 + wh * 0.5
			elif style == 2 and row == 0 and seed % 4 == 0:
				wh = minf(1.85, floor_h * 0.7)
				ww = minf(1.8, bay_width * 0.76)
			if wh < 0.4 or ww < 0.36 or cy - wh * 0.5 < bottom + 0.09:
				continue
			var shop_window:= route_shop and row == 0 and style == 2 and bay_width >= 1.65 and floor_h >= 2.45
			if shop_window:
				ww = minf(bay_width * 0.82, 2.5)
				wh = minf(floor_h - 0.5, 2.35)
				cy = 0.3 + wh * 0.5
			var center:= p + Vector3.UP * cy
			var shade:= glass.lightened(float((seed + col * 13 + row * 7) % 7) * 0.018)


			var glass_kind:= 1
			if style in [1, 2, 3]:
				var variation:= (seed + col * 13 + row * 7) % 7
				glass_kind = 4 if variation == 1 or variation == 3 else (5 if variation == 5 else 1)
			if (route_detail or shop_window) and style in [1, 2, 3] and ww > 0.55 and wh > 0.65:
				var rail:= minf(0.075 if shop_window else 0.065, maxf(0.025, (bay_width - ww) * 0.45))
				var wood:= frame.darkened(0.13) if shop_window else frame
				_part(center + normal * 0.018, t, normal, Vector3(ww + 0.08, wh + 0.08, 0.032), wood.darkened(0.45), 0)
				if route_detail:

					for edge in [-1.0, 1.0]:
						_part(center + t * (edge * (ww * 0.5 - rail - 0.025)) + normal * 0.058, t, normal, Vector3(0.028, wh - 0.1, 0.025), wood.darkened(0.35), 2)
				_part(center + normal * 0.041, t, normal, Vector3(ww - rail, wh - rail, 0.014), shade.lightened(0.1), glass_kind)
				for edge in [-1.0, 1.0]:
					_part(center + t * (edge * (ww * 0.5 + rail * 0.5)) + normal * 0.079, t, normal, Vector3(rail, wh + rail * 2.0, 0.13), trim, 0)
					_part(center + Vector3.UP * (edge * (wh * 0.5 + rail * 0.5)) + normal * 0.079, t, normal, Vector3(ww, rail, 0.13), trim, 0)
					_part(center + t * (edge * (ww * 0.5 - rail * 0.5)) + normal * 0.085, t, normal, Vector3(rail, wh, 0.1), wood, 0)
					_part(center + Vector3.UP * (edge * (wh * 0.5 - rail * 0.5)) + normal * 0.085, t, normal, Vector3(ww - rail * 2.0, rail, 0.1), wood, 0)
				_part(center + normal * 0.085, t, normal, Vector3(0.048, wh - rail * 2.0, 0.1), wood, 2)
				if route_detail and style == 2 and row > 0 and not balcony and ww + 0.24 < bay_width and cy + wh * 0.5 + 0.15 < level + floor_h:
					_part(center + Vector3.UP * (wh * 0.5 + 0.105) + normal * 0.078, t, normal, Vector3(ww + 0.22, 0.055, 0.14), trim.lightened(0.08), 2)
				if shop_window or style == 2 or seed % 3 == 0:
					_part(center + Vector3.UP * (wh * 0.21) + normal * 0.085, t, normal, Vector3(ww - rail * 2.0, 0.048, 0.1), wood, 2)
				if shop_window:
					_part(center - Vector3.UP * (wh * 0.5 + 0.08) + normal * 0.06, t, normal, Vector3(ww + 0.1, 0.12, 0.1), trim.darkened(0.32), 2)
					if wh > 1.65:
						_part(center - Vector3.UP * (wh * 0.38) + normal * 0.085, t, normal, Vector3(ww - 0.13, 0.055, 0.1), wood, 2)
						_part(center - Vector3.UP * (wh * 0.44) + normal * 0.066, t, normal, Vector3(ww - 0.15, wh * 0.07, 0.04), wood.darkened(0.14), 2)
			else:
				_part(center + normal * 0.045, t, normal, Vector3(ww + 0.15, wh + 0.15, 0.085), trim, 0)
				_part(center + normal * 0.1, t, normal, Vector3(ww, wh, 0.045), frame, 0)
				_part(center + normal * 0.128, t, normal, Vector3(ww * 0.88, wh * 0.87, 0.018), shade.lightened(0.12), glass_kind)
				if style != 0:
					_part(center + normal * 0.145, t, normal, Vector3(0.045, wh * 0.89, 0.022), frame, 2)
					if style == 4 or (style == 2 and seed % 2 == 0):
						_part(center + normal * 0.145, t, normal, Vector3(ww * 0.89, 0.045, 0.022), frame, 2)
			if not balcony and not shop_window:
				var sill_w:= minf(ww + 0.23, bay_width - 0.03)
				_part(center - Vector3.UP * (wh * 0.5 + 0.065) + normal * 0.1, t, normal, Vector3(sill_w, 0.12, 0.15 if route_detail else (0.23 if allow_projection else 0.08)), trim, 2)
				if route_detail and sill_w > 0.5 and cy - wh * 0.5 - 0.17 > bottom:
					_part(center - Vector3.UP * (wh * 0.5 + 0.136) + normal * 0.142, t, normal, Vector3(sill_w - 0.07, 0.022, 0.038), trim.darkened(0.28), 2)
			if style == 1 and seed % 6 == 0 and bay_width > 1.8:
				for side in [-1.0, 1.0]:
					_part(center + t * (side * (ww * 0.5 + 0.15)) + normal * 0.068, t, normal, Vector3(0.22, wh, 0.045), frame, 2)
			if balcony:

				var bw:= minf(bay_width * 0.86, 2.45)
				var by:= level + 0.02
				if by > bottom + 0.1:
					var bp:= p + Vector3.UP * by
					_part(bp + normal * 0.57, t, normal, Vector3(bw, 0.15, 1.12), trim, 2)
					_part(bp + Vector3.UP * 0.98 + normal * 1.1, t, normal, Vector3(bw, 0.07, 0.07), frame, 2)
					_part(bp + Vector3.UP * 0.17 + normal * 1.1, t, normal, Vector3(bw, 0.07, 0.07), frame, 2)
					var divisions:= maxi(4, ceili(bw / 0.15)) if route_detail else 4
					for j in range(divisions + 1):
						_part(bp + t * (bw * (float(j) / float(divisions) - 0.5)) + Vector3.UP * 0.57 + normal * 1.1, t, normal, Vector3(0.035 if route_detail else 0.045, 0.86, 0.045), frame, 2)
					for side in [-1.0, 1.0]:
						_part(bp + t * (side * bw * 0.5) + Vector3.UP * 0.98 + normal * 0.57, t, normal, Vector3(0.07, 0.07, 1.08), frame, 2)

						_part(bp + t * (side * bw * 0.5) + Vector3.UP * 0.55 + normal * 0.57, t, normal, Vector3(0.035, 0.76, 1.04), trim.darkened(0.22), 2)
			window_count += 1


	if windows and entrance and bottom < 0.01 and window_count == first_window:
		var wide:= style == 0 or style == 4
		var dw:= minf(length * 0.8, 2.9 if style == 0 else 4.1) if wide else minf(1.45 if style == 3 else 1.12, bay_width * 0.74)
		var dh:= minf(h - 0.16, 2.35 if style == 0 else 3.65) if wide else minf(2.25, h - 0.13)
		if not wide and (route_detail or route_shop):
			dh = minf(dh, maxf(1.7, floor_h - 0.12))
		var pos:= (a + b) * 0.5 if wide else a + axis * (float(door_bay) + 0.5) * bay_width
		var clearance:= h - dh - 0.18
		if clearance >= 0.16:
			var wh:= minf(0.4, minf(clearance * 0.72, clearance - 0.04))
			var ww:= minf(dw * 0.68, 0.95)
			var center:= pos + Vector3.UP * (dh + 0.12 + wh * 0.5)
			_part(center + normal * 0.08, t, normal, Vector3(ww + 0.08, wh + 0.06, 0.1), frame, 0)
			_part(center + normal * 0.14, t, normal, Vector3(ww, wh, 0.025), glass, 1)
			window_count += 1
		elif (length - dw) * 0.5 > 0.45 and wide:
			var ww:= minf(0.65, (length - dw) * 0.5 - 0.16)
			var center:= pos + axis * (dw * 0.5 + 0.1 + ww * 0.5) + Vector3.UP * (h * 0.62)
			_part(center + normal * 0.08, t, normal, Vector3(ww + 0.08, 0.45, 0.1), frame, 0)
			_part(center + normal * 0.14, t, normal, Vector3(ww, 0.37, 0.025), glass, 1)
			window_count += 1

	if windows and length > 2.0:
		if route_detail and style in [1, 2] and h - bottom > 2.5 and length > 2.4:

			_part((a + b) * 0.5 + Vector3.UP * (h - 0.06) + normal * 0.072, t, normal, Vector3(length - 0.1, 0.1, 0.18), trim, 2)
			_part((a + b) * 0.5 + Vector3.UP * (h - 0.17) + normal * 0.045, t, normal, Vector3(length - 0.14, 0.12, 0.1), trim.darkened(0.13), 2)
		else:
			_part((a + b) * 0.5 + Vector3.UP * (h - 0.1) + normal * 0.075, t, normal, Vector3(length, 0.18, 0.2), trim, 2)
		if rows > 1 and (style == 2 or style == 3 or seed % 3 == 0):
			for storey in range(1, rows):
				if storey * floor_h > bottom + 0.1:
					if route_detail and style == 3 and allow_projection and bay_width > 2.2:
						for col in range(bays):
							if (seed + col) % 3 != 0:
								_part(a + axis * ((float(col) + 0.5) * bay_width) + Vector3.UP * (storey * floor_h) + normal * 0.055, t, normal, Vector3(bay_width - 0.035, 0.11, 0.14), trim, 2)
					else:
						_part((a + b) * 0.5 + Vector3.UP * (storey * floor_h) + normal * 0.055, t, normal, Vector3(length - 0.04 if route_detail else length, 0.11, 0.14), trim, 2)
		if bottom < 0.01 and (route_detail or route_shop):
			_route_ground_finish(a, axis, t, normal, length, h, style, seed, rows, bay_width, door_bay, entrance, route_shop, trim)
		elif bottom < 0.01:
			if length > 3.2 and seed % 2 == 0:
				_part(a + axis * 0.24 + Vector3.UP * (h * 0.49) + normal * 0.1, t, normal, Vector3(0.085, h * 0.98, 0.085), Color("5d6260"), 2)
			_part((a + b) * 0.5 + Vector3.UP * 0.19 + normal * 0.04, t, normal, Vector3(length, 0.32, 0.08), trim.darkened(0.24), 2)

func _route_ground_finish(a: Vector3, axis: Vector3, t: Vector3, normal: Vector3, length: float, h: float, style: int, seed: int, rows: int, bay_width: float, door_bay: int, entrance: bool, route_shop: bool, trim: Color) -> void :

	var spans: Array = [Vector2(0.035, length - 0.035)]
	if entrance:
		var dw:= minf(length * 0.8, 2.9 if style == 0 else 4.1) if style in [0, 4] else minf(1.45 if style == 3 else 1.12, bay_width * 0.74)
		var door_x:= length * 0.5 if style in [0, 4] else (float(door_bay) + 0.5) * bay_width
		var half_gap:= dw * 0.5 + 0.12
		spans = [Vector2(0.035, door_x - half_gap), Vector2(door_x + half_gap, length - 0.035)]
	for span in spans:
		var width:= float(span.y - span.x)
		if width < 0.12:
			continue
		var p:= a + axis * (float(span.x + span.y) * 0.5)

		var base_h:= 0.12 if route_shop else 0.26
		_part(p + Vector3.UP * (base_h * 0.5) + normal * 0.033, t, normal, Vector3(width, base_h, 0.06), trim.darkened(0.2), 7)
		_part(p + Vector3.UP * (base_h + 0.012) + normal * 0.043, t, normal, Vector3(width, 0.024, 0.08), trim.darkened(0.19), 2)


	if style not in [1, 2] or route_shop or length <= 3.2 or h < 3.0 or seed % 2 != 0:
		return
	var ww:= minf(1.8, bay_width * 0.76) if style == 2 and seed % 4 == 0 else minf(1.22, bay_width * 0.64)
	var window_margin:= (bay_width - ww) * 0.5 - 0.09
	if style == 1 and seed % 6 == 0 and bay_width > 1.8:
		window_margin -= 0.26
	if entrance and door_bay == 0:
		window_margin = minf(window_margin, (bay_width - minf(1.12, bay_width * 0.74)) * 0.5 - 0.12)
	if window_margin < 0.24:
		return
	var pipe:= a + axis * 0.14 + normal * 0.1
	var pipe_color:= Color("777b76") if seed % 3 == 0 else Color("535b5c")
	_part(pipe + Vector3.UP * (h * 0.5), t, normal, Vector3(0.075, h - 0.24, 0.075), pipe_color, 6)
	for j in range(1, mini(6, maxi(2, ceili(h / 2.1)))):
		var yy:= 0.24 + float(j) * (h - 0.5) / float(mini(6, maxi(2, ceili(h / 2.1))))
		_part(pipe + Vector3.UP * yy, t, normal, Vector3(0.094, 0.042, 0.094), pipe_color.darkened(0.22), 6)
	_part(pipe + Vector3.UP * 0.17, t, normal, Vector3(0.09, 0.16, 0.09), pipe_color.darkened(0.18), 6)


func add_roof_detail(p: Vector3, size: float, style: int, seed: int, route_roof: bool = false) -> void :

	var tangent:= Vector3.RIGHT
	var normal:= Vector3.BACK
	var h:= 0.42 if style == 0 else (0.88 if style == 1 else 0.58)
	if style == 3 or style == 4:
		h = 0.72
	var color:= Color("8a7264") if style == 1 else Color("848b89")
	if style == 1 and seed % 2 == 0:
		color = Color("9a6d55")
	_part(p + Vector3.UP * (h * 0.5), tangent, normal, Vector3(size, h, size * 0.8), color, 2)
	_part(p + Vector3.UP * (h + 0.055), tangent, normal, Vector3(size + 0.12, 0.11, size * 0.8 + 0.12), Color("5d6260"), 2)
	if style >= 2:
		for k in range(3):
			_part(p + Vector3.UP * (0.16 + float(k) * 0.12) + normal * (size * 0.4 + 0.012), tangent, normal, Vector3(size * 0.78, 0.035, 0.025), Color("424b4c"), 2)
	if route_roof and size >= 0.35:

		var cap_y:= h + 0.111
		if style == 1:
			_part(p + Vector3.UP * cap_y, tangent, normal, Vector3(size * 0.47, 0.012, size * 0.37), Color("313332"), 2)
		else:
			for k in range(4):
				_part(p + Vector3.UP * cap_y + tangent * (float(k) - 1.5) * size * 0.15, tangent, normal, Vector3(size * 0.07, 0.012, size * 0.54), Color("454b4d"), 2)

func finish(parent: Node3D, incremental: bool = false) -> void :
	var cube:= BoxMesh.new()
	cube.size = Vector3.ONE
	var pipe_mesh:= CylinderMesh.new()
	pipe_mesh.top_radius = 0.5
	pipe_mesh.bottom_radius = 0.5
	pipe_mesh.height = 1.0
	pipe_mesh.radial_segments = 16
	pipe_mesh.rings = 0
	var mats: Array[StandardMaterial3D] = []
	for k in range(8):
		var material:= StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		var is_glass:= k in [1, 3, 4, 5]
		material.roughness = 0.36 if k == 1 else (0.43 if k == 4 else (0.48 if k == 5 else (0.38 if is_glass else 0.9)))
		material.metallic = 0.0 if is_glass else (0.35 if k == 6 else 0.0)
		if k == 1:
			material.albedo_texture = preload("res://assets/r10003_glass_0.png")
		elif k == 4:
			material.albedo_texture = preload("res://assets/r10003_glass_1.png")
		elif k == 5:
			material.albedo_texture = preload("res://assets/r10003_glass_2.png")
		elif k == 7:

			material.albedo_texture = preload("res://assets/concrete_wall_001.jpg")
			material.normal_enabled = true
			material.normal_texture = preload("res://assets/concrete_wall_normal.jpg")
			material.normal_scale = 0.3
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3(1.0, 1.0, 1.0)
			material.roughness = 0.96
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats.append(material)
	var slice_started:= Time.get_ticks_usec()
	for key in groups.keys():
		if incremental and Time.get_ticks_usec() - slice_started >= 4500:
			await parent.get_tree().process_frame
			slice_started = Time.get_ticks_usec()
		var records: Array = groups[key]
		var mm:= MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = pipe_mesh if key.z == 6 else cube
		mm.instance_count = records.size()
		for i in range(records.size()):
			mm.set_instance_transform(i, records[i][0])
			mm.set_instance_color(i, records[i][1])
		var node:= MultiMeshInstance3D.new()
		node.name = "Facade_%d_%d_%d" % [key.x, key.y, key.z]
		node.multimesh = mm
		node.material_override = mats[key.z]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 280.0 if key.z in [0, 1, 3, 4, 5] else 115.0
		node.visibility_range_end_margin = 20.0
		if key.z == 7:
			node.visibility_range_end = 150.0
		parent.add_child(node)
		groups.erase(key)
	groups.clear()

func add_static(parent: Node3D) -> void :
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/all_facade_walls.json"))
	if not data is Array:
		return
	var route_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/route_facade_profiles_r10016.json"))
	var profiles: Dictionary = route_data.get("static", {}) if route_data is Dictionary else {}
	for i in range(data.size()):
		var w: Array = data[i]
		var profile: Dictionary = profiles.get(str(i), {})
		if profile.get("skip", false):
			continue
		if profile.is_empty():
			add_wall(Vector3(w[0], 0, w[1]), Vector3(w[2], 0, w[3]), float(w[4]), Vector3(w[5], 0, w[6]), bool(w[7]), bool(w[8]))
		else:
			add_wall(Vector3(w[0], 0, w[1]), Vector3(w[2], 0, w[3]), float(w[4]), Vector3(w[5], 0, w[6]), bool(w[7]), bool(w[8]), int(profile["style"]), int(profile["seed"]), 0.0, int(profile["floors"]), bool(profile["projection"]), -1, 0, bool(profile["detail"]), bool(profile.get("shop", false)))
	finish(parent)
