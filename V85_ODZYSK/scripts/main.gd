extends Node3D

const PLAYER_SCENE = preload("res://assets/player_car_r10011.glb")
const POLICE_SCENE = preload("res://assets/police_r10011.glb")
const TRAFFIC_SCENE = preload("res://assets/traffic_r10004.glb")
const PARKED_SCENE = preload("res://assets/parked_car.glb")
const CIVILIAN_SCENES = [preload("res://assets/car_r10011_sedan.glb"), preload("res://assets/car_r10011_compact.glb"), preload("res://assets/car_r10011_estate.glb"), preload("res://assets/car_r10011_crossover.glb"), preload("res://assets/car_r10011_van.glb")]
const CIVILIAN_FAR_SCENES = [preload("res://assets/car_far_r10011_sedan.glb"), preload("res://assets/car_far_r10011_compact.glb"), preload("res://assets/car_far_r10011_estate.glb"), preload("res://assets/car_far_r10011_crossover.glb"), preload("res://assets/car_r10011_van.glb")]
const CIVILIAN_PARKED_SCENES = [preload("res://assets/parked_far_r10011_sedan.glb"), preload("res://assets/parked_far_r10011_compact.glb"), preload("res://assets/parked_far_r10011_estate.glb"), preload("res://assets/parked_far_r10011_crossover.glb"), preload("res://assets/parked_r10011_van.glb")]
const CIVILIAN_PARKED_NEAR_SCENES = [preload("res://assets/parked_r10011_sedan.glb"), preload("res://assets/parked_r10011_compact.glb"), preload("res://assets/parked_r10011_estate.glb"), preload("res://assets/parked_r10011_crossover.glb"), preload("res://assets/parked_r10011_van.glb")]
const CIVILIAN_SIZES = [Vector3(2.103221, 1.44732, 4.906044), Vector3(1.977027, 1.430227, 4.317318), Vector3(2.103221, 1.709603, 5.102285), Vector3(2.187349, 1.770227, 4.709802), Vector3(2.15, 2.11, 4.681)]
const CIVILIAN_CENTERS = [Vector3(0.0, 0.7232460000000001, -0.033859), Vector3(0.0, 0.7147, -0.029796), Vector3(0.0, 0.854388, -0.035214), Vector3(0.0, 0.8847, -0.032505), Vector3(0, 1.055, -0.027727)]
const CITY_SCENE = preload("res://assets/konin_city.glb")
const AllFacades = preload("res://scripts/all_facades.gd")
const STAROWKA_RELIEF = preload("res://assets/starowka_facade_relief.glb")
const STAROWKA_SPAWN:= Vector3(-13.82, 0.08, -84.08)
const STAROWKA_YAW:= 0.18
const HudScript = preload("res://scripts/hud.gd")
const TerrainR4 = preload("res://scripts/terrain_r4.gd")
var terrain_r4
const CityExpansion = preload("res://scripts/city_expansion.gd")
const StationRoute = preload("res://scripts/station_route.gd")
const CarDetails = preload("res://scripts/car_details.gd")
const VehicleHandling = preload("res://scripts/vehicle_handling.gd")
const NorthSquare = preload("res://scripts/north_square.gd")
const RoadMap = preload("res://scripts/map_data.gd")
const InfraR21 = preload("res://scripts/infrastructure_collision_r10021.gd")
const DamageR21 = preload("res://scripts/vehicle_damage_r10021.gd")
const ParkingLayout = preload("res://scripts/parking_layout.gd")
const StreetLife = preload("res://scripts/street_life.gd")
const StreetDetails = preload("res://scripts/street_details.gd")
const WalkVisual = preload("res://scripts/walk_visual.gd")
const FacadeDetails = preload("res://scripts/facade_details.gd")
const MajaStreet = preload("res://scripts/maja_street.gd")

var car: CharacterBody3D
var car_visual: Node3D
var wheels: Array[Node3D] = []
var police: CharacterBody3D
var police_visual: Node3D
var camera: Camera3D
var hud: Control
var speed: float = 0.0
var police_speed: float = 0.0
var elapsed: float = 0.0
var catch_timer: float = 0.0
var finished: bool = false
var on_foot:= false
var walker: CharacterBody3D
var walk_visual: Node3D
var cars_owned: Array[CharacterBody3D] = []
var parked_entries: Array = []
const PoliceStage7 = preload("res://scripts/police_stage7.gd")
var police_stage7
var wanted_level:= 0
var wanted_escape_time:= 0.0
var crime_cooldown:= 0.0
var notice:= ""
var notice_time:= 0.0
var walk_phase:= 0.0
var interact_key_was_down:= false
var access_time:= -1.0
var access_entering:= false
var access_start:= Vector3.ZERO
var access_end:= Vector3.ZERO
var access_wait:= Vector3.ZERO
var access_side:= 0
var access_stolen:= false
var traffic: Array = []
const TrafficGuard = preload("res://scripts/traffic_guard_r10029.gd")
var traffic_tuning:= TrafficGuard.config()
var traffic_tiles: Dictionary = {}
var traffic_refresh:= 0.0
var traffic_cursor:= 0
var city_collision_count: int = 0
var parked_count: int = 0
var sound_engine: AudioStreamPlayer
var sound_siren: AudioStreamPlayer
var sound_skid: AudioStreamPlayer
var test_controls: Dictionary = {}
var sun: DirectionalLight3D
var light_graphics: bool = OS.has_feature("mobile")
var vehicle_reflection_probes: Array[ReflectionProbe] = []
var map_roads: Array = []
var city_r10025: Node3D
const CityR10025 = preload("res://scripts/city_r10025.gd")
const RoadsR10029 = preload("res://scripts/roads_r10029.gd")
var roads_r10029: Node3D
var current_street: String = "Starówka"
var street_timer: float = 0.0
var vehicle_lod_timer: float = 0.0
var street_life: Node3D
var north_square: Node3D
var city_expansion: Node3D
var station_route: Node3D
var street_details: Node3D
var starowka_relief: Node3D
var smoothed_steer: float = 0.0
var reverse_hold: float = 0.0
var blocked_seconds: float = 0.0
var blocked_label: String = ""
var block_log_timer: float = 0.0
var street_lamps: Array[OmniLight3D] = []
var headlight: SpotLight3D
var headlight_right: SpotLight3D
var headlights_enabled:= false
var vehicle_keys:= {}
var police_beacon: OmniLight3D
var police_beacon_materials: Array[BaseMaterial3D] = []
var lamp_update_timer:= 0.0
const MAX_SPEED: float = 36.0
const Mission08 = preload("res://scripts/missions/szybkie_zakupy.gd")
var mission08: Node3D

func _ready() -> void :
	Engine.max_fps = 30 if OS.has_feature("mobile") else 60
	Engine.max_physics_steps_per_frame = 4 if OS.has_feature("mobile") else 8

	Input.emulate_mouse_from_touch = false
	Input.emulate_touch_from_mouse = false
	_setup_environment()
	var city: Node = CITY_SCENE.instantiate()
	city.name = "RealGeometry_Konin"
	add_child(city)
	_adjust_town_hall(city)
	_adjust_house_26(city)
	_remove_floating_26_cornice(city)
	for child in city.find_children("*", "MeshInstance3D", true, false):
		if child.name.begins_with("Historic balcony batch") or child.name.begins_with("Background 3D city"):
			child.visible = false
		if child.name.begins_with("Tree trunks 3D"):
			child.create_trimesh_collision()
		if child.name.begins_with("Tree solid canopy 3D") and OS.has_feature("mobile"):
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if child.name.begins_with("Tree foliage"):
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var leaf_material: Material = child.mesh.surface_get_material(0)
			if leaf_material is BaseMaterial3D:
				leaf_material.albedo_color = Color(0.65, 0.75, 0.6, 1)
				leaf_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				leaf_material.alpha_scissor_threshold = 0.35
		if child.name.begins_with("CityBuildings"):
			child.create_trimesh_collision()
			city_collision_count += 1
		if child.name.begins_with("Bruk ") or child.name.begins_with("Asfalt ") or child.name.begins_with("Pavements") or child.name.begins_with("Intersection") or child.name.begins_with("3 Maja junction") or child.name.begins_with("Koscielna"):
			for surface_index in range(child.mesh.get_surface_count()):
				var road_material: Material = child.mesh.surface_get_material(surface_index)
				if road_material is BaseMaterial3D:
					road_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	InfraR21.central(city)
	_style_film_materials(city)
	starowka_relief = STAROWKA_RELIEF.instantiate()
	starowka_relief.name = "StarowkaRelief"
	add_child(starowka_relief)
	for part in starowka_relief.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 96.0
		part.visibility_range_end_margin = 16.0
	street_details = StreetDetails.new()
	add_child(street_details)
	var facade_details = FacadeDetails.new()
	add_child(facade_details)
	var maja_street = MajaStreet.new()
	maja_street.name = "3 Maja - opracowany fragment"
	add_child(maja_street)
	var maja_34: Node3D = preload("res://assets/maja_34_reference.glb").instantiate()
	maja_34.name = "3 Maja 34 - detale referencyjne"
	add_child(maja_34)


	north_square = NorthSquare.new()
	north_square.name = "Plac Wolności i północna 3 Maja"
	add_child(north_square)
	var full_facades = AllFacades.new()
	full_facades.add_static(self)
	_add_ground()
	_add_parked_vehicles()

	station_route = StationRoute.new()
	station_route.name = "Droga Starówka - Dworzec"
	add_child(station_route)
	car = _vehicle("Gracz", PLAYER_SCENE, STAROWKA_SPAWN)
	car.rotation.y = STAROWKA_YAW
	cars_owned.append(car)
	car_visual = car.get_node("Visual")
	for wheel in car_visual.find_children("wheel_*", "Node3D", true, false):
		wheels.append(wheel)
	police = _vehicle("Radiowoz", POLICE_SCENE, Vector3(-8.0, 0.08, 63.0))
	police.rotation.y = - 0.23
	police_visual = police.get_node("Visual")
	_set_police_active(false)
	_add_walker()
	_add_film_lighting()
	_add_traffic()
	_add_camera()
	_add_audio()
	street_life = StreetLife.new()
	street_life.game = self
	add_child(street_life)
	hud = HudScript.new()
	hud.game = self
	var layer:= CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)


	map_roads = RoadMap.ROADS.duplicate(true)
	var north_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/north_roads_osm.json"))
	map_roads.append_array(north_data["roads"])
	var expansion_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/city_expansion_manifest.json"))
	map_roads.append_array(expansion_data["roads"])
	map_roads.append_array(station_route.roads)
	var source_roads = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map_source_roads_r5.json"))
	if source_roads is Dictionary:
		for road in source_roads.get("roads", []):
			if not str(road.get("name", "")).is_empty():
				map_roads.append(road)
	var proposed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10021_urbanowskiej_estimate.json"))
	if proposed is Dictionary:
		var coords: Array = proposed.get("coordinates_m", [])
		for i in range(coords.size() - 1):
			map_roads.append({"name": "Odcinek szacunkowy", "highway": "residential", "coordinates_m": [coords[i], coords[i + 1]]})
	city_r10025 = CityR10025.new()
	city_r10025.game = self
	city_r10025.name = "Konin_R10025_OSM"
	add_child(city_r10025)
	roads_r10029 = RoadsR10029.new()
	roads_r10029.game = self
	roads_r10029.name = "R10029 Drogi fizyczne"
	add_child(roads_r10029)
	police_stage7 = PoliceStage7.new(self)
	var corridor_r10030 = preload("res://scripts/corridor_r10030.gd").new()
	corridor_r10030.game = self
	corridor_r10030.name = "R10030 Korytarz Starowka Nowy Konin"
	add_child(corridor_r10030)
	var infra_etap4 = preload("res://scripts/etap4/world.gd").new()
	infra_etap4.game = self
	infra_etap4.enabled = false
	add_child(infra_etap4)
	var expansion = CityExpansion.new()
	city_expansion = expansion
	expansion.name = "Rozbudowa miasta"
	expansion.game = self
	add_child(expansion)
	_update_street()
	_add_vehicle_reflections()
	_apply_graphics()
	mission08 = Mission08.new()
	mission08.name = "Mission08_SzybkieZakupy"
	mission08.game = self
	add_child(mission08)
	if "--graphics-metrics" in OS.get_cmdline_user_args():
		var metrics:= preload("res://scripts/graphics_stage9_metrics.gd").new()
		add_child(metrics)
	print("KONIN_STARTED city_collision=", city_collision_count, " traffic=", traffic.size())

func _exit_tree() -> void :
	for player in [sound_engine, sound_siren, sound_skid]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func _setup_environment() -> void :
	var env:= Environment.new()
	var sky:= Sky.new()
	var material:= ProceduralSkyMaterial.new()
	material.sky_top_color = Color(0.38, 0.53, 0.69)
	material.sky_horizon_color = Color(0.72, 0.76, 0.8)
	material.ground_bottom_color = Color(0.25, 0.27, 0.27)
	material.ground_horizon_color = Color(0.53, 0.57, 0.59)
	sky.sky_material = material
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.89, 0.93)
	env.ambient_light_energy = 0.51
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.76, 0.83)
	env.fog_density = 0.00085
	env.fog_sun_scatter = 0.08
	env.fog_depth_begin = 120.0
	env.fog_depth_end = 620.0
	env.fog_depth_curve = 1.15
	var world:= WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.name = "Światło dzienne"
	sun.rotation_degrees = Vector3(-43.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.89)
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	add_child(sun)

func _style_film_materials(city: Node) -> void :


	for node in city.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null:
			continue
		for index in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(index)
			if not original is BaseMaterial3D:
				continue
			var modified: BaseMaterial3D
			if node.name.begins_with("CityBuildings") and original.resource_name.begins_with("Reference facade 017 "):

				modified = original.duplicate() as BaseMaterial3D
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10014/plaster_normal.png")
				modified.normal_scale = 0.25
				modified.roughness = 0.94
			elif node.name.begins_with("CityBuildings") and original.resource_name.begins_with("Approximate facade "):
				var palette:= [preload("res://assets/r10015/plaster_0.png"), preload("res://assets/r10015/plaster_1.png"), preload("res://assets/r10015/plaster_2.png"), preload("res://assets/r10015/plaster_3.png"), preload("res://assets/r10015/plaster_4.png"), preload("res://assets/r10015/plaster_5.png"), preload("res://assets/r10015/plaster_6.png")]
				var color_index: int = original.resource_name.get_slice(" ", 2).to_int()
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color.WHITE
				modified.albedo_texture = palette[clampi(color_index, 0, palette.size() - 1)]
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10014/plaster_normal.png")
				modified.normal_scale = 0.28
				modified.roughness = 0.95
			elif original.resource_name == "Handmade approximate roof tiles":

				modified = original.duplicate() as BaseMaterial3D
				modified.roughness = 0.96
				modified.metallic = 0.0
				modified.albedo_color = original.albedo_color.darkened(0.035)
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10016/roof_normal.png")
				modified.normal_scale = 0.48
			elif node.name.begins_with("CityBuildings") and original.resource_name.begins_with("Wall "):
				modified = original.duplicate() as BaseMaterial3D
				modified.roughness = 0.93
				modified.metallic = 0.0
			elif node.name.begins_with("CityBuildings") and (original.resource_name == "Landmark sowa" or original.resource_name == "Landmark mtbs"):
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_texture = preload("res://assets/r10014/plaster.png")
				modified.albedo_color = Color(1.0, 0.94, 0.8) if original.resource_name == "Landmark sowa" else Color(0.95, 0.95, 0.92)
			elif node.name.begins_with("CityBuildings") and original.resource_name == "Landmark townhall":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.72, 0.67, 0.58)
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10014/plaster_normal.png")
				modified.normal_scale = 0.28
			elif node.name == "TownHallTower":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.26, 0.16, 0.12)
			elif node.name.begins_with("Shopfront details") and original.resource_name.begins_with("Awning "):
				modified = original.duplicate() as BaseMaterial3D
				if original.resource_name == "Awning terracotta":
					modified.albedo_color = Color(0.95, 0.56, 0.48)
				elif original.resource_name == "Awning forest green":
					modified.albedo_color = Color(0.58, 0.95, 0.72)
				else:
					modified.albedo_color = Color(1.0, 0.94, 0.75)
			elif node.name.begins_with("Shopfront details") and original.resource_name == "Shop window glass":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.25, 0.31, 0.35)
				modified.emission_enabled = true
				modified.emission = Color(1.0, 0.66, 0.3)
				modified.emission_energy_multiplier = 0.1
			elif node.name.begins_with("Bruk "):
				modified = original.duplicate() as BaseMaterial3D
				modified.roughness = 0.9
				modified.albedo_color = Color(0.84, 0.84, 0.83)
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10014/granite_normal.png")
				modified.normal_scale = 0.55
			elif node.name.begins_with("Asfalt "):
				modified = original.duplicate() as BaseMaterial3D
				modified.roughness = 0.86
				modified.albedo_color = Color(0.82, 0.83, 0.83)
				modified.normal_enabled = true
				modified.normal_texture = preload("res://assets/r10014/asphalt_normal.png")
				modified.normal_scale = 0.4
			elif (node.name.begins_with("WindowDetails") or node.name.begins_with("Recognisable facades")) and original.resource_name == "Glass":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.42, 0.47, 0.51)
				modified.albedo_texture = preload("res://assets/r10003_glass_0.png")
				modified.roughness = 0.4
				modified.metallic = 0.0
				modified.emission_enabled = false
			elif node.name.begins_with("Streetlamp batch") and original.resource_name == "Lamp glass":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.83, 0.84, 0.8)
				modified.emission_enabled = false
			elif node.name.begins_with("Church fence batch") and original.resource_name == "Off white trim":
				modified = original.duplicate() as BaseMaterial3D
				modified.albedo_color = Color(0.66, 0.61, 0.52)
				modified.roughness = 0.95
			if modified != null:
				modified.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				node.set_surface_override_material(index, modified)

func _adjust_town_hall(city: Node) -> void :



	var roof:= city.find_child("Roof Town Hall", true, false) as MeshInstance3D
	if roof != null:


		var original: Mesh = roof.mesh
		var tapered:= ArrayMesh.new()
		for surface in range(original.get_surface_count()):
			var arrays:= original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for index in range(vertices.size()):
				var p: Vector3 = vertices[index]
				var toward_front: float = clampf((p.z + 111.0) / 19.5, 0.0, 1.0)
				var right_edge: float = 5.4 - 6.2 * toward_front
				p.x = -11.7 + (p.x + 11.7) / 17.1 * (right_edge + 11.7)
				vertices[index] = p
			arrays[Mesh.ARRAY_VERTEX] = vertices
			tapered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tapered.surface_set_material(surface, original.surface_get_material(surface))
		roof.mesh = tapered
		roof.scale.y = 0.65


		roof.position.y = 8.25 - 10.64 * 0.65
	for name in ["TownHallTowerBase", "TownHallTower", "TownHallTowerRoof", "TownHallSpire", "TownHallClock", "ClockHand long", "ClockHand short"]:
		var part:= city.find_child(name, true, false) as Node3D
		if part != null:
			part.position += Vector3(-2.5, -2.1, 6.0)

func _adjust_house_26(city: Node) -> void :


	var building:= city.find_child("CityBuildings", true, false) as MeshInstance3D
	if building == null or building.mesh == null:
		return
	var source: Mesh = building.mesh
	var corrected:= ArrayMesh.new()
	for index in range(source.get_surface_count()):
		var arrays: Array = source.surface_get_arrays(index)
		var material: Material = source.surface_get_material(index)
		if material != null and material.resource_name in ["Landmark yellow_house", "Landmark townhall"]:
			var eave_height: float = 8.1 if material.resource_name == "Landmark yellow_house" else 8.25
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in range(vertices.size()):
				var point: Vector3 = vertices[i]
				point.y = minf(point.y, eave_height)
				vertices[i] = point
			arrays[Mesh.ARRAY_VERTEX] = vertices
		elif material != null and material.resource_name == "Handmade approximate roof tiles":
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in range(vertices.size()):
				var point: Vector3 = vertices[i]
				if abs(point.y - 10.32) < 0.025 and point.x >= -38.7 and point.x <= -16.5 and point.z <= -50.0 and point.z >= -68.6:
					point.y = 8.1
					vertices[i] = point
				elif abs(point.y - 10.64) < 0.025 and point.x >= -11.8 and point.x <= 5.8 and point.z <= -89.8 and point.z >= -114.3:
					point.y = 8.25
					vertices[i] = point
			arrays[Mesh.ARRAY_VERTEX] = vertices
		corrected.add_surface_from_arrays(source.surface_get_primitive_type(index), arrays)
		corrected.surface_set_material(index, material)
	building.mesh = corrected
	var roof:= city.find_child("Roof 3 Maja 26", true, false) as MeshInstance3D
	if roof != null:
		roof.position.y -= 2.22

func _remove_floating_26_cornice(city: Node) -> void :


	var details:= city.find_child("WindowDetails", true, false) as MeshInstance3D
	if details == null or details.mesh == null:
		return
	var source: Mesh = details.mesh
	var rebuilt:= ArrayMesh.new()
	for surface in range(source.get_surface_count()):
		var arrays: Array = source.surface_get_arrays(surface)
		var material: Material = source.surface_get_material(surface)
		if material != null and material.resource_name == "Window surrounds":
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var old_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep:= PackedInt32Array()
			for i in range(0, old_indices.size(), 3):
				var a: Vector3 = verts[old_indices[i]]
				var b: Vector3 = verts[old_indices[i + 1]]
				var c: Vector3 = verts[old_indices[i + 2]]
				var center: Vector3 = (a + b + c) / 3.0
				var high: bool = minf(a.y, minf(b.y, c.y)) >= 9.9 and maxf(a.y, maxf(b.y, c.y)) <= 10.11
				var house: bool = center.x >= -39.0 and center.x <= -15.8 and center.z <= -49.5 and center.z >= -69.0
				if not (high and house):
					keep.append(old_indices[i])
					keep.append(old_indices[i + 1])
					keep.append(old_indices[i + 2])
			arrays[Mesh.ARRAY_INDEX] = keep
		rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays)
		rebuilt.surface_set_material(surface, material)
	details.mesh = rebuilt

func _add_film_lighting() -> void :


	for y in [14.0, 31.0, 49.0, 67.0, 84.0]:
		for side in [-1.0, 1.0]:
			var lamp:= OmniLight3D.new()
			lamp.name = "Ciepłe światło latarni"
			lamp.position = Vector3( - 0.185 * y + side * 6.1, 3.7, - y)
			lamp.light_color = Color(1.0, 0.62, 0.32)
			lamp.light_energy = 0.75
			lamp.omni_range = 10.0
			lamp.shadow_enabled = false
			add_child(lamp)
			street_lamps.append(lamp)

	headlight = SpotLight3D.new()
	headlight.name = "Światła samochodu"
	headlight.position = Vector3( - 0.62, 0.75, -2.0)
	headlight.rotation_degrees.x = -6.0
	headlight.light_color = Color(1.0, 0.91, 0.77)
	headlight.light_energy = 0.85
	headlight.spot_range = 21.0
	headlight.spot_angle = 31.0
	headlight.shadow_enabled = false
	car.add_child(headlight)
	headlight_right = headlight.duplicate() as SpotLight3D
	headlight_right.name = "Prawe światło samochodu"
	headlight_right.position.x = 0.62
	car.add_child(headlight_right)
	police_beacon = OmniLight3D.new()
	police_beacon.name = "Błysk radiowozu"
	police_beacon.position = Vector3(0, 1.9, 0)
	police_beacon.light_color = Color(0.12, 0.38, 1.0)
	police_beacon.light_energy = 1.1
	police_beacon.omni_range = 8.0
	police_beacon.shadow_enabled = false
	police.add_child(police_beacon)
	for node in car_visual.find_children("*", "MeshInstance3D", true, false):
		for index in range(node.mesh.get_surface_count()):
			var source: Material = node.mesh.surface_get_material(index)
			if source is BaseMaterial3D and source.resource_name == "glass":
				var glass: BaseMaterial3D = source.duplicate() as BaseMaterial3D
				glass.albedo_color = Color(0.4, 0.53, 0.58, 0.27)
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.roughness = 0.13
				node.set_surface_override_material(index, glass)
	for node in police_visual.find_children("Emergency lamp*", "MeshInstance3D", true, false):
		var source: Material = node.mesh.surface_get_material(0)
		if source is BaseMaterial3D:
			var beacon: BaseMaterial3D = source.duplicate() as BaseMaterial3D
			beacon.albedo_color = Color(0.09, 0.28, 1.0)
			beacon.emission_enabled = true
			beacon.emission = Color(0.05, 0.25, 1.0)
			node.set_surface_override_material(0, beacon)
			police_beacon_materials.append(beacon)
	_update_nearby_lamps()

func _update_nearby_lamps() -> void :
	for lamp in street_lamps:
		lamp.visible = false
	if headlight != null:
		headlight.visible = headlights_enabled
		var variant:= int(car.get_meta("civilian_variant", -1))
		var lens_z: float = -2.4 if variant < 0 else - (CIVILIAN_SIZES[variant].z * 0.5 + CIVILIAN_CENTERS[variant].z)
		var lens_x: float = 0.62 if variant < 0 else 0.3 * CIVILIAN_SIZES[variant].x
		headlight.position = Vector3( - lens_x, 0.77, lens_z - 0.015)
		headlight.light_energy = (1.15 if light_graphics else 0.85) * (1.0 - float(car.get_node("VehicleDamage").damage[0]) * 0.85)
	if headlight_right != null:
		headlight_right.visible = headlights_enabled and not light_graphics
		headlight_right.position = Vector3( - headlight.position.x, headlight.position.y, headlight.position.z)
		headlight_right.light_energy = headlight.light_energy
	if car != null:
		car.get_node("VehicleDetails").set_headlights(headlights_enabled)
	if police_beacon != null:
		police_beacon.visible = not light_graphics and wanted_level > 0 and police.visible

func _update_film_lighting(delta: float) -> void :
	lamp_update_timer -= delta
	if lamp_update_timer <= 0.0:
		_update_nearby_lamps()
		lamp_update_timer = 0.5
	var flash: bool = int(Time.get_ticks_msec() / 230) % 2 == 0
	if police_beacon != null:
		police_beacon.light_energy = 1.1 if flash else 0.08
	for index in range(police_beacon_materials.size()):
		police_beacon_materials[index].emission_energy_multiplier = 1.5 if (flash == (index % 2 == 0)) else 0.15

func _add_ground() -> void :
	terrain_r4 = TerrainR4.new()
	terrain_r4.name = "Teren GUGiK - interpolacja"
	add_child(terrain_r4)
	for part in [[Vector3(-4650, 2, -5125), Vector3(1, 200, 17150)], [Vector3(5550, 2, -5125), Vector3(1, 200, 17150)], [Vector3(450, 2, -13700), Vector3(10200, 200, 1)], [Vector3(450, 2, 3450), Vector3(10200, 200, 1)]]:
		var edge:= StaticBody3D.new()
		var edge_shape:= CollisionShape3D.new()
		var boundary:= BoxShape3D.new()
		boundary.size = part[1]
		edge_shape.shape = boundary
		edge_shape.position = part[0]
		edge.add_child(edge_shape)
		add_child(edge)

func _vehicle(label: String, scene: PackedScene, pos: Vector3, variant: int = -1) -> CharacterBody3D:
	var body:= CharacterBody3D.new()
	body.name = label
	body.floor_snap_length = 0.9
	body.safe_margin = 0.015
	body.max_slides = 6
	body.platform_floor_layers = 0


	body.collision_layer = 2
	body.collision_mask = 3
	var collider:= CollisionShape3D.new()
	var shape:= ConvexPolygonShape3D.new()
	var hull_size: Vector3 = (Vector3(2.104, 1.56, 4.907) if label == "Radiowoz" else Vector3(2.104, 1.447, 4.907)) if variant < 0 else CIVILIAN_SIZES[variant]
	var half:= hull_size * 0.5
	var points:= PackedVector3Array()
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			for y in [ - half.y + 0.2, half.y]:
				points.append(Vector3(x_sign * (half.x - 0.14), y, z_sign * half.z))
				points.append(Vector3(x_sign * half.x, y, z_sign * (half.z - 0.17)))
			points.append(Vector3(x_sign * (half.x - 0.24), - half.y + 0.06, z_sign * (half.z - 0.3)))
	shape.points = points
	body.set_meta("hull_size", hull_size)
	collider.shape = shape
	collider.position = (Vector3(0, 0.777, 0.034) if label == "Radiowoz" else Vector3(0, 0.723, 0.034)) if variant < 0 else Vector3( - CIVILIAN_CENTERS[variant].x, CIVILIAN_CENTERS[variant].y, - CIVILIAN_CENTERS[variant].z)
	body.set_meta("civilian_variant", variant)
	body.add_child(collider)
	var visual: Node3D = scene.instantiate()
	visual.name = "Visual"

	visual.rotation.y = PI
	body.add_child(visual)
	_mark_vehicle_render_layer(visual)
	if variant >= 0:
		var far_visual: Node3D = CIVILIAN_FAR_SCENES[variant].instantiate()
		far_visual.name = "FarVisual"
		far_visual.rotation.y = PI
		far_visual.visible = false
		body.add_child(far_visual)
		_mark_vehicle_render_layer(far_visual)
	body.position = pos
	add_child(body)
	var detail = CarDetails.new()
	detail.name = "VehicleDetails"
	body.add_child(detail)
	var damage = DamageR21.new()
	damage.name = "VehicleDamage"
	body.add_child(damage)
	return body

func _add_parked_vehicles() -> void :

	var groups: Array = [[], [], [], [], []]
	var specs: Array = ParkingLayout.CARS + [[-367.0, 2408.0, PI / 2], [-360.0, 2408.0, PI / 2], [-353.0, 2408.0, PI / 2]]
	for i in range(specs.size()):
		groups[4 if i % 8 == 3 else i % 4].append(specs[i])
	var colors:= [Color("9a3930"), Color("ded9c9"), Color("32617b"), Color("568266"), Color("b6a078"), Color("4f525b"), Color("b9c5c9"), Color("232a32"), Color("878c98"), Color("654d42")]
	var collision:= Node3D.new()
	collision.name = "Zaparkowane auta 3D"
	add_child(collision)
	for variant in range(groups.size()):
		var group: Array = groups[variant]
		if group.is_empty(): continue
		var template: Node3D = CIVILIAN_PARKED_SCENES[variant].instantiate()
		var meshes: Array[Node] = template.find_children("*", "MeshInstance3D", true, false)
		if template is MeshInstance3D: meshes.push_front(template)
		if meshes.is_empty():
			template.free()
			continue
		var mesh_node: MeshInstance3D = meshes[0]
		var near_template: Node3D = CIVILIAN_PARKED_NEAR_SCENES[variant].instantiate()
		var near_meshes: Array[Node] = near_template.find_children("*", "MeshInstance3D", true, false)
		if near_template is MeshInstance3D: near_meshes.push_front(near_template)
		var near_source: MeshInstance3D = near_meshes[0]
		var mesh: Mesh = mesh_node.mesh.duplicate()
		for surface in range(mesh.get_surface_count()):
			var original: Material = mesh.surface_get_material(surface)
			if original is BaseMaterial3D and original.resource_name.begins_with("Traffic body"):
				var paint: BaseMaterial3D = original.duplicate()
				paint.albedo_color = Color.WHITE
				paint.vertex_color_use_as_albedo = true
				mesh.surface_set_material(surface, paint)
		var instances:= MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.mesh = mesh
		instances.instance_count = group.size()
		for i in range(group.size()):
			var spec: Array = group[i]
			var position:= Vector3(spec[0], terrain_r4.height_at(spec[0], - spec[1]) + 0.015, - spec[1])
			var facing:= Basis(Vector3.UP, float(spec[2]))
			var far_transform:= Transform3D(facing, position) * mesh_node.transform
			instances.set_instance_transform(i, far_transform)
			var color: Color = colors[parked_count % colors.size()]
			instances.set_instance_color(i, color)
			var near_car:= MeshInstance3D.new()
			near_car.name = "ParkedNear"
			near_car.mesh = near_source.mesh
			near_car.layers = 2
			near_car.transform = Transform3D(facing, position) * near_source.transform
			near_car.visible = false
			near_car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for surface in range(near_car.mesh.get_surface_count()):
				var source: Material = near_car.mesh.surface_get_material(surface)
				if source is BaseMaterial3D and source.resource_name.begins_with("Traffic body"):
					var near_paint: BaseMaterial3D = source.duplicate()
					near_paint.albedo_color = color
					near_car.set_surface_override_material(surface, near_paint)
			add_child(near_car)
			var shape:= CollisionShape3D.new()
			var box:= BoxShape3D.new()
			box.size = CIVILIAN_SIZES[variant]
			shape.shape = box
			var parked_body:= StaticBody3D.new()
			parked_body.collision_layer = 2
			parked_body.collision_mask = 1
			parked_body.position = position
			parked_body.rotation.y = float(spec[2]) + PI
			parked_body.set_meta("parked_index", parked_entries.size())
			shape.position = Vector3( - CIVILIAN_CENTERS[variant].x, CIVILIAN_CENTERS[variant].y, - CIVILIAN_CENTERS[variant].z)
			parked_body.add_child(shape)
			collision.add_child(parked_body)
			parked_entries.append({"position": position, "rotation": float(spec[2]), "shape": shape, "batch": instances, "index": i, "paint": color, "variant": variant, "taken": false, "near": near_car, "far_transform": far_transform, "near_active": false, "parked_body": parked_body, "damage": PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), "damage_points": {}, "damage_marks": {}, "damage_contacts": {}})
			parked_count += 1
		var batch:= MultiMeshInstance3D.new()
		batch.name = "Samochody na parkingu 3D"
		batch.multimesh = instances
		batch.layers = 2
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(batch)
		template.free()
		near_template.free()


func apply_parked_hit(index: int, point: Vector3, normal: Vector3, strength: float, attacker_id: int) -> void :
	if index < 0 or index >= parked_entries.size(): return
	var entry: Dictionary = parked_entries[index]
	if entry.taken: return
	var parked: StaticBody3D = entry.parked_body
	var now:= Engine.get_physics_frames()
	var contacts: Dictionary = entry.damage_contacts
	var previous:= int(contacts.get(attacker_id, -10000))
	if strength < 0.9: return
	contacts[attacker_id] = now
	if now - previous < maxi(1, roundi(float(Engine.physics_ticks_per_second) * 0.55)): return
	var local:= parked.to_local(point)
	var n:= parked.global_basis.inverse() * normal
	var zone:= (0 if local.z < 0.0 else 1) if absf(n.z) >= absf(n.x) else (2 if local.x < 0.0 else 3)
	var damage: PackedFloat32Array = entry.damage
	damage[zone] = minf(1.0, damage[zone] + clampf((strength - 0.6) / 22.0, 0.025, 0.75))
	entry.damage = damage
	entry.damage_points[zone] = local
	var model:= "car_r10011_" + str(["sedan", "compact", "estate", "crossover", "van"][int(entry.variant)])
	var anchors: Array = DamageR21.anchor_cache.get(model, [])
	if anchors.size() != 4: return
	var best:= INF
	var selected: Array = []
	for row in anchors[zone]:
		var p:= Vector3(row[0], row[1], row[2])
		var distance:= p.distance_squared_to(local)
		if distance < best:
			best = distance
			selected = row
	if selected.is_empty(): return
	var mark: MeshInstance3D = entry.damage_marks.get(zone) as MeshInstance3D
	if mark == null:
		mark = MeshInstance3D.new()
		var mesh:= QuadMesh.new()
		mesh.size = Vector2(0.2, 0.055)
		mark.mesh = mesh
		var mat:= StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.98
		mark.material_override = mat
		mark.visibility_range_end = 32.0
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parked.add_child(mark)
		entry.damage_marks[zone] = mark
	var anchor:= Vector3(selected[0], selected[1], selected[2])
	var surface_normal:= Vector3(selected[3], selected[4], selected[5]).normalized()
	var up:= Vector3.RIGHT if absf(surface_normal.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var value:= damage[zone]
	mark.transform = Transform3D(Basis.looking_at( - surface_normal, up).scaled_local(Vector3(0.45 + value * 1.65, 0.6 + value * 1.6, 1)), anchor + surface_normal * 0.009)
	var mat:= mark.material_override as StandardMaterial3D
	mat.albedo_color = Color(0.3, 0.3, 0.29).lerp(Color(0.08, 0.08, 0.08), value)
	mark.visible = bool(entry.near_active)

func _update_vehicle_lod() -> void :
	var origin: Vector3 = active_player().global_position
	_update_vehicle_reflections(origin)
	for state in traffic:
		var body: CharacterBody3D = state.body
		body.get_node("VehicleDetails").update_lod(body.global_position.distance_to(origin))
	for owned in cars_owned:
		if is_instance_valid(owned):
			owned.get_node("VehicleDetails").update_lod(0.0 if owned == car else owned.global_position.distance_to(origin))

	var candidates: Array = []
	for entry in parked_entries:
		if not entry.taken:
			var distance: float = entry.position.distance_to(origin)
			if distance < (34.0 if entry.near_active else 28.0):
				candidates.append({"entry": entry, "distance": distance})
	candidates.sort_custom( func(a, b): return a.distance < b.distance)
	var selected: Dictionary = {}
	for i in range(mini(2 if light_graphics else 6, candidates.size())):
		selected[candidates[i].entry.near.get_instance_id()] = true
	for entry in parked_entries:
		var near_now: bool = not entry.taken and selected.has(entry.near.get_instance_id())
		if near_now == entry.near_active:
			continue
		entry.near_active = near_now
		entry.near.visible = near_now
		for mark in entry.damage_marks.values():
			mark.visible = near_now
		if near_now or entry.taken:
			entry.batch.set_instance_transform(entry.index, Transform3D(Basis.from_scale(Vector3.ZERO), entry.position))
		else:
			entry.batch.set_instance_transform(entry.index, entry.far_transform)

func _add_walker() -> void :
	walker = CharacterBody3D.new()
	walker.name = "Bohater"
	walker.collision_layer = 2
	walker.collision_mask = 3
	walker.floor_snap_length = 0.45
	walker.position = Vector3(0, 0.08, 0)
	var collider:= CollisionShape3D.new()
	var capsule:= CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.9
	walker.add_child(collider)
	walk_visual = WalkVisual.new()
	walker.add_child(walk_visual)
	add_child(walker)
	walker.visible = false
	walker.collision_layer = 0
	walker.collision_mask = 0

func active_player() -> CharacterBody3D:
	return walker if on_foot else car

func _set_police_active(active: bool) -> void :
	if police == null:
		return
	police.visible = active
	police.collision_layer = 2 if active else 0
	police.collision_mask = 3 if active else 0
	if not active:
		police_speed = 0.0
		police.velocity = Vector3.ZERO

func _message(message: String, duration: float = 3.0) -> void :
	notice = message
	notice_time = duration

func toggle_headlights() -> void :
	headlights_enabled = not headlights_enabled
	_update_nearby_lamps()

func toggle_indicator(mode: int) -> void :
	if on_foot: return
	var details = car.get_node("VehicleDetails")
	details.set_indicator(0 if details.indicator_mode == mode else mode)

func can_toggle_cargo() -> bool:
	return car != null and not on_foot and car.get_node("VehicleDetails").has_cargo_doors()

func toggle_cargo() -> void :
	if not can_toggle_cargo(): return
	if absf(speed) > 0.15:
		_message("Zatrzymaj samochód, aby otworzyć ładownię")
		return
	var details = car.get_node("VehicleDetails")
	if not details.cargo_target:
		var q:= PhysicsShapeQueryParameters3D.new()
		var shape:= BoxShape3D.new()
		shape.size = Vector3(1.5, 1.45, 0.75)
		q.shape = shape
		q.collision_mask = 3
		q.exclude = [car.get_rid()]
		q.transform = Transform3D(car.global_basis, car.to_global(Vector3(0, 1.18, 2.65)))
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			_message("Brak miejsca za samochodem")
			return
	details.cargo_target = not details.cargo_target
	_message("Otwieranie ładowni" if details.cargo_target else "Zamykanie ładowni")


func _access_spot(pose: Transform3D, half_width: float, entering: bool, excluded: Array[RID]) -> Dictionary:
	var preferred:= -1
	if entering and (walker.global_position - pose.origin).dot(pose.basis.x) > 0.0:
		preferred = 1
	var shape:= CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.7
	var query:= PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 3
	query.exclude = excluded
	var sweep:= BoxShape3D.new()
	sweep.size = Vector3(1.28, 1.66, 1.54)
	var door_query:= PhysicsShapeQueryParameters3D.new()
	door_query.shape = sweep
	door_query.collision_mask = 3
	door_query.exclude = excluded
	for side in ([preferred] if entering else [preferred, - preferred]):
		var outer: Vector3 = pose * Vector3(float(side) * (half_width + 1.28), 0, 0.46)
		outer.y = terrain_r4.height_at(outer.x, outer.z) + 0.125
		var sill: Vector3 = pose * Vector3(float(side) * (half_width + 0.4), 0, 0.34)
		sill.y = terrain_r4.height_at(sill.x, sill.z) + 0.125
		var center: Vector3 = pose * Vector3(float(side) * (half_width + 0.67), 1.12, - 0.29)
		center.y = maxf(center.y, terrain_r4.height_at(center.x, center.z) + 0.76)
		door_query.transform = Transform3D(pose.basis, center)
		if not get_world_3d().direct_space_state.intersect_shape(door_query, 1).is_empty():
			continue
		var clear:= true
		for sample in [outer, sill, outer.lerp(sill, 0.5)]:
			query.transform = Transform3D(Basis.IDENTITY, sample + Vector3.UP * 0.9)
			if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				clear = false
				break
		if not clear:
			continue
		if entering:
			if walker.global_position.distance_to(outer) > 2.8:
				continue

			query.transform = Transform3D(Basis.IDENTITY, walker.global_position + Vector3.UP * 0.9)
			query.motion = outer - walker.global_position
			query.exclude = [walker.get_rid()]
			var safe: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(query)
			query.motion = Vector3.ZERO
			query.exclude = excluded
			if safe.size() > 0 and safe[0] < 0.99:
				continue
		return {"side": side, "outer": outer, "sill": sill}
	return {}

func _begin_access(spot: Dictionary, entering: bool, stolen: bool = false) -> void :
	access_time = 0.0
	access_entering = entering
	access_side = int(spot.side)
	access_stolen = stolen
	access_wait = spot.outer
	access_end = spot.sill if entering else spot.outer
	access_start = walker.global_position if entering else spot.sill
	car.velocity = Vector3.ZERO
	speed = 0.0
	reverse_hold = 0.0
	smoothed_steer = 0.0
	walker.collision_layer = 0
	walker.collision_mask = 0
	walker.velocity = Vector3.ZERO
	if not entering:
		on_foot = true
		walker.global_position = access_start
		walker.visible = false
	car.get_node("VehicleDetails").set_side_door(access_side)

func _update_access(delta: float) -> void :
	access_time += delta
	var detail = car.get_node("VehicleDetails")

	if access_entering:
		if access_time < 0.38:
			walker.global_position = access_start.lerp(access_wait, smoothstep(0.0, 0.38, access_time))
		else:
			walker.global_position = access_wait.lerp(access_end, smoothstep(0.38, 0.8, access_time))
		walker.visible = access_time < 0.8
	else:
		walker.visible = access_time >= 0.32
		walker.global_position = access_start.lerp(access_end, smoothstep(0.32, 0.8, access_time))
	var toward: Vector3 = (access_end - walker.global_position) if access_entering else (access_end - access_start)
	if toward.length_squared() > 0.001:
		walker.rotation.y = atan2( - toward.x, - toward.z)
	walk_visual.set_walk(0.0, walker.visible and access_time < 0.8, false)
	if access_time >= 0.8:
		detail.set_side_door(0)
	if access_time >= 1.17:
		access_time = -1.0
		if access_entering:
			on_foot = false
			walker.visible = false
			if access_stolen:
				report_crime("Zabrano cudzy samochód")
			else:
				_message("Wsiadasz do samochodu")
		else:
			walker.global_position = access_end
			walker.visible = true
			walker.collision_layer = 2
			walker.collision_mask = 3
			walk_visual.set_walk(0.0, false, false)
			_message("Podejdź do auta i wybierz WSIĄDŹ")

func interact_car() -> void :
	if access_time >= 0.0:
		return
	if hud != null and hud.map_open:
		return
	if not on_foot:
		if abs(speed) > 0.35:
			_message("Najpierw zatrzymaj samochód")
			return
		var variant: int = int(car.get_meta("civilian_variant", -1))
		var width: float = CIVILIAN_SIZES[variant].x * 0.5 if variant >= 0 else 1.052
		var exclusions: Array[RID] = [car.get_rid(), walker.get_rid()]
		var spot: Dictionary = _access_spot(car.global_transform, width, false, exclusions)
		if spot.is_empty():
			_message("Brak miejsca do wysiadania")
			return
		car.get_node("VehicleDetails").cargo_target = false
		car.get_node("VehicleDetails").set_indicator(0)
		_begin_access(spot, false)
		return
	var closest: CharacterBody3D = null
	var closest_dist:= 4.0
	for candidate in cars_owned:
		if not is_instance_valid(candidate):
			continue
		var distance: float = candidate.global_position.distance_to(walker.global_position)
		if distance < closest_dist:
			closest_dist = distance
			closest = candidate
	var chosen: Dictionary = {}
	for entry in parked_entries:
		if entry.taken:
			continue
		var distance: float = Vector2(entry.position.x, entry.position.z).distance_to(Vector2(walker.global_position.x, walker.global_position.z))
		if distance < closest_dist:
			closest_dist = distance
			closest = null
			chosen = entry
	var chosen_traffic: Dictionary = {}
	for state in traffic:
		var traffic_car: CharacterBody3D = state.body
		if not traffic_car.visible:
			continue
		var distance: float = traffic_car.global_position.distance_to(walker.global_position)
		if distance < closest_dist:
			closest_dist = distance
			closest = traffic_car
			chosen = {}
			chosen_traffic = state
	if closest == null and chosen.is_empty():
		_message("Podejdź bliżej do samochodu")
		return
	if not chosen_traffic.is_empty() and float(chosen_traffic.get("current_speed", 0.0)) > 0.45:
		_message("Poczekaj, aż samochód się zatrzyma")
		return
	var target_pose: Transform3D
	var target_width: float
	var exclude_access: Array[RID] = [walker.get_rid()]
	if not chosen.is_empty():
		var target_variant: int = chosen.get("variant", 0)
		target_pose = Transform3D(Basis(Vector3.UP, float(chosen.rotation) + PI), chosen.position)
		target_width = CIVILIAN_SIZES[target_variant].x * 0.5
		var parked_body: StaticBody3D = chosen.parked_body
		exclude_access.append(parked_body.get_rid())
	else:
		target_pose = closest.global_transform
		var target_variant: int = int(closest.get_meta("civilian_variant", -1))
		target_width = CIVILIAN_SIZES[target_variant].x * 0.5 if target_variant >= 0 else 1.052
		exclude_access.append(closest.get_rid())
	var spot: Dictionary = _access_spot(target_pose, target_width, true, exclude_access)
	if spot.is_empty():
		_message("Podejdź do przednich drzwi — potrzebne wolne miejsce")
		return
	var stolen:= not chosen.is_empty() or not chosen_traffic.is_empty()
	if not chosen.is_empty():
		chosen.taken = true
		chosen.near.visible = false
		chosen.near_active = false
		chosen.shape.set_deferred("disabled", true)
		chosen.parked_body.visible = false
		chosen.batch.set_instance_transform(chosen.index, Transform3D(Basis.from_scale(Vector3.ZERO), chosen.position))
		var variant: int = chosen.get("variant", 0)
		closest = _vehicle("Zabrany samochód", CIVILIAN_SCENES[variant], chosen.position + Vector3(0, 0.04, 0), variant)
		closest.rotation.y = chosen.rotation + PI
		_paint_traffic_car(closest.get_node("Visual"), chosen.get("paint", Color("4d5155")))
		closest.get_node("VehicleDamage").restore_damage(chosen.damage, chosen.damage_points)
		cars_owned.append(closest)
	elif not chosen_traffic.is_empty():
		traffic.erase(chosen_traffic)
		cars_owned.append(closest)
	car.get_node("VehicleDetails").set_headlights(false)
	car.get_node("VehicleDetails").set_indicator(0)
	car = closest
	car_visual = car.get_node("Visual")
	wheels.clear()
	for wheel in car_visual.find_children("wheel_*", "Node3D", true, false):
		wheels.append(wheel)
	if headlight != null and headlight.get_parent() != car:
		headlight.reparent(car, false)
	if headlight_right != null and headlight_right.get_parent() != car:
		headlight_right.reparent(car, false)
	_update_nearby_lamps()
	_begin_access(spot, true, stolen)

func report_crime(reason: String) -> void :
	if crime_cooldown > 0.0 or police_stage7 == null:
		return
	crime_cooldown = 3.0
	police_stage7.report(reason)

func police_status() -> String:
	return police_stage7.status if police_stage7 != null else "SPOKÓJ"

func _update_wanted(delta: float) -> void :
	if police_stage7 != null:
		police_stage7.tick(delta)

func _busted() -> void :
	if is_instance_valid(mission08): mission08.fail("Policja cię zatrzymała.")
	access_time = -1.0
	car.get_node("VehicleDetails").set_side_door(0)
	wanted_level = 0
	catch_timer = 0.0
	crime_cooldown = 0.0
	_set_police_active(false)
	on_foot = false
	walker.visible = false
	walker.collision_layer = 0
	walker.collision_mask = 0

	var query:= PhysicsShapeQueryParameters3D.new()
	var clearance:= BoxShape3D.new()
	clearance.size = Vector3(1.9, 1.2, 4.4)
	query.shape = clearance
	query.collision_mask = 3
	query.exclude = [car.get_rid(), walker.get_rid(), police.get_rid()]
	for place in [[STAROWKA_SPAWN, STAROWKA_YAW], [station_route.spawn_position, station_route.spawn_rotation], [Vector3(-378, 0.08, -2422), 1.8], [Vector3(-410, 0.08, -2397), 1.8], [Vector3(-1.5, 0.08, 30), - 0.23]]:
		var candidate: Vector3 = place[0]
		var angle: float = place[1]
		query.transform = Transform3D(Basis(Vector3.UP, angle), candidate + Vector3(0, 0.9, 0))
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			car.global_position = candidate
			car.rotation.y = angle
			break
	car.velocity = Vector3.ZERO
	speed = 0.0
	smoothed_steer = 0.0
	reverse_hold = 0.0
	_message("POLICJA CIĘ ZŁAPAŁA — wracasz do miasta", 5.0)

func _color_traffic_car(visual: Node3D, index: int) -> void :

	var paints:= [Color("8f3028"), Color("bcb9af"), Color("2c536e"), Color("446b54"), Color("be9d64"), Color("4d5155")]
	_paint_traffic_car(visual, paints[index % paints.size()])

func _paint_traffic_car(visual: Node3D, color: Color) -> void :
	var meshes: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false)
	var far_visual: Node3D = visual.get_parent().get_node_or_null("FarVisual") as Node3D
	if far_visual != null:
		meshes.append_array(far_visual.find_children("*", "MeshInstance3D", true, false))
	for node in meshes:
		for i in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(i)
			if original is BaseMaterial3D and original.resource_name.begins_with("Traffic body"):
				var paint: BaseMaterial3D = original.duplicate()
				paint.albedo_color = color
				node.set_surface_override_material(i, paint)

func _add_camera() -> void :
	camera = Camera3D.new()
	camera.name = "Kamera za autem"
	camera.current = true
	camera.fov = 68
	camera.far = 420.0
	camera.near = 0.15
	add_child(camera)
	var forward: Vector3 = - car.global_transform.basis.z.normalized()
	camera.global_position = car.global_position - forward * 7.5 + Vector3(0, 3.3, 0)
	camera.look_at(car.global_position + forward * 3.0 + Vector3(0, 1, 0), Vector3.UP)

func _add_audio() -> void :
	sound_engine = AudioStreamPlayer.new()
	sound_engine.stream = load("res://assets/engine.wav")
	sound_engine.volume_db = -16
	add_child(sound_engine)
	sound_engine.play()
	sound_siren = AudioStreamPlayer.new()
	sound_siren.stream = load("res://assets/siren.wav")
	sound_siren.volume_db = -23
	add_child(sound_siren)
	sound_siren.play()
	sound_skid = AudioStreamPlayer.new()
	sound_skid.stream = load("res://assets/skid.wav")
	sound_skid.volume_db = -60
	add_child(sound_skid)
	sound_skid.play()

func _add_traffic() -> void :
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/traffic_r10029/traffic_tiles.json"))
	if raw is Dictionary: traffic_tiles = raw

func _new_traffic_actor() -> Dictionary:
	var variant:= traffic_cursor % CIVILIAN_SCENES.size()
	traffic_cursor += 1
	var node: CharacterBody3D = _vehicle("Ruch lokalny", CIVILIAN_SCENES[variant], Vector3(0, -100, 0), variant)
	TrafficGuard.set_active(node, false)
	_color_traffic_car(node.get_node("Visual"), traffic_cursor)
	var state:= {"body": node, "route": [], "index": 1, "dir": 1, "speed": 0.0, "current_speed": 0.0, "route_id": "", "retire": false}
	traffic.append(state)
	return state

func _refresh_traffic_pool() -> void :
	var player:= active_player()
	var origin:= player.global_position
	var cap:= clampi(int(traffic_tuning.get("cars_low" if light_graphics else "cars_max", 4 if light_graphics else 8)), 0, 12)
	var active:= 0
	var used: Dictionary = {}
	var inactive: Array = []
	for state in traffic:
		var node: CharacterBody3D = state.body
		if node.visible:
			active += 1
			used[state.route_id] = true
		else: inactive.append(state)
	if active > cap:
		for state in traffic:
			if active <= cap: break
			var body: CharacterBody3D = state.body
			if body.visible and TrafficGuard.safe_spawn(player, body.global_position, 55.0, 100.0):
				TrafficGuard.set_active(body, false)
				state.current_speed = 0.0
				active -= 1
	if active >= cap: return
	var cell:= Vector2i(floori(origin.x / 128.0), floori( - origin.z / 128.0))
	var candidates: Array = []
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var key:= "%d_%d" % [cell.x + dx, cell.y + dy]
			var entries: Array = traffic_tiles.get(key, [])
			for i in range(entries.size()):
				var id:= key + ":" + str(i)
				if used.has(id): continue
				var entry: Dictionary = entries[i]
				var points: Array = entry.points
				if points.size() < 2: continue
				var a:= Vector3(points[0][0], 0, - points[0][1])
				var b:= Vector3(points[1][0], 0, - points[1][1])
				var pos:= a.lerp(b, 0.1)
				pos.y = terrain_r4.height_at(pos.x, pos.z) + 0.08
				var distance:= pos.distance_to(origin)
				if distance > float(traffic_tuning.get("cars_spawn_max_m", 125)): continue
				if not TrafficGuard.safe_spawn(player, pos, float(traffic_tuning.get("cars_spawn_min_m", 55)), float(traffic_tuning.get("cars_spawn_front_m", 100))): continue

				if entry.has("osm_id"):
					if not is_instance_valid(roads_r10029): continue
					if not roads_r10029.has_tile(pos) or not roads_r10029.has_road_at(pos): continue
				candidates.append([distance, id, entry, pos, (b - a).normalized()])
	candidates.sort_custom( func(a, b): return a[0] < b[0])

	for item in candidates:
		var pos: Vector3 = item[3]
		var heading: Vector3 = item[4]
		var basis:= Basis.looking_at(heading, Vector3.UP)
		if not TrafficGuard.clear_box(get_world_3d(), pos + Vector3.UP * 0.95, Vector3(2.6, 1.55, 5.6), basis): continue
		var state: Dictionary = inactive.pop_back() if not inactive.is_empty() else _new_traffic_actor()
		var node: CharacterBody3D = state.body
		var route: Array = []
		for point in item[2].points: route.append(Vector3(point[0], 0, - point[1]))
		node.global_position = pos
		node.rotation.y = atan2( - heading.x, - heading.z)
		state.route = route
		state.index = 1
		state.dir = 1
		state.speed = clampf(float(traffic_tuning.get("cars_speed_mps", 8.0)), 3.0, 12.0)
		state.current_speed = 0.0
		state.route_id = item[1]
		state.retire = false
		state["probe_timer"] = 0.0
		state["probe_blocked"] = false
		TrafficGuard.set_active(node, true)
		break

func _held(action: String, keys: Array) -> bool:
	if test_controls.has(action):
		return bool(test_controls[action])
	if hud != null and hud.held(action):
		return true
	for key in keys:
		if Input.is_key_pressed(key):
			return true
	return false

func _physics_process(delta: float) -> void :
	if car == null or police == null:
		return
	if hud != null and hud.map_open:
		sound_engine.volume_db = -60
		sound_siren.volume_db = -60
		sound_skid.volume_db = -60
		return
	var interact_down: bool = Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_F)
	if interact_down and not interact_key_was_down:
		interact_car()
	interact_key_was_down = interact_down
	for key in [KEY_L, KEY_Q, KEY_R, KEY_H, KEY_B]:
		var down:= Input.is_key_pressed(key)
		if down and not vehicle_keys.get(key, false) and not on_foot:
			match key:
				KEY_L: toggle_headlights()
				KEY_Q: toggle_indicator(-1)
				KEY_R: toggle_indicator(1)
				KEY_H: toggle_indicator(2)
				KEY_B: toggle_cargo()
		vehicle_keys[key] = down
	crime_cooldown = maxf(0.0, crime_cooldown - delta)
	notice_time = maxf(0.0, notice_time - delta)
	if not finished:
		if access_time >= 0.0:
			_update_access(delta)
		elif on_foot:
			_update_walker(delta)
		else:
			_update_player(delta)
			_check_pedestrian_collision()
		_update_traffic(delta)
		vehicle_lod_timer -= delta
		if vehicle_lod_timer <= 0.0:
			_update_vehicle_lod()
			vehicle_lod_timer = 0.5 if light_graphics else 0.25
		street_timer -= delta
		if street_timer <= 0:
			_update_street()
			street_timer = 0.4
		_update_wanted(delta)
		if is_instance_valid(mission08): mission08.tick(delta)
	_update_camera(delta)
	_update_audio()
	_update_film_lighting(delta)

func _update_player(delta: float) -> void :
	var left: bool = _held("left", [KEY_A, KEY_LEFT])
	var right: bool = _held("right", [KEY_D, KEY_RIGHT])
	var gas: bool = _held("gas", [KEY_W, KEY_UP])
	var braking: bool = _held("brake", [KEY_S, KEY_DOWN])
	var hand: bool = _held("hand", [KEY_SPACE])
	var steer_input: float = float(int(right) - int(left))
	smoothed_steer = move_toward(smoothed_steer, steer_input, delta * (18.0 if steer_input != 0.0 else 24.0))
	var steer: float = smoothed_steer
	var details = car.get_node("VehicleDetails")
	if details.cargo_angle > 0.01 or details.cargo_target:
		if gas or braking:
			details.cargo_target = false
		gas = false
		braking = false
	var variant: int = int(car.get_meta("civilian_variant", -1))
	var wheelbase: float = VehicleHandling.WHEELBASE[VehicleHandling.profile_index(variant)]
	var result: Vector2 = VehicleHandling.step_speed(speed, gas, braking, hand, reverse_hold, delta, variant)
	var old_speed:= speed
	var power: float = car.get_node("VehicleDamage").power_factor()
	speed = lerpf(old_speed, result.x, power) if absf(result.x) > absf(old_speed) else result.x
	var damaged_limit: float = float(VehicleHandling.TOP_SPEED[VehicleHandling.profile_index(variant)]) * float(car.get_node("VehicleDamage").top_speed_factor())
	if speed > damaged_limit:
		speed = move_toward(speed, damaged_limit, delta * 8.0)
	reverse_hold = result.y
	var wheel_angle: float = VehicleHandling.steering_angle(steer, speed, wheelbase, hand)
	car.rotation.y -= VehicleHandling.yaw_rate(speed, wheel_angle, wheelbase) * delta
	var direction: Vector3 = - car.global_transform.basis.z.normalized()
	car.velocity = Vector3(direction.x * speed, -2.0, direction.z * speed)
	var attempted:= car.velocity
	car.move_and_slide()
	car.get_node("VehicleDamage").collect_contacts(attempted)
	for i in range(car.get_slide_collision_count()):
		var contact: KinematicCollision3D = car.get_slide_collision(i)
		if abs(contact.get_normal().y) < 0.4:
			var hit_node:= contact.get_collider() as Node
			if hit_node != null and (str(hit_node.name).begins_with("RoadPhysics_") or terrain_r4.is_ancestor_of(hit_node)):
				continue
			if police_stage7 != null:
				police_stage7.report_collision(contact.get_collider(), absf(attempted.dot(contact.get_normal())))
			var normal_speed:= maxf(0.0, - attempted.dot(contact.get_normal()))
			var impact_ratio:= clampf(normal_speed / maxf(absf(speed), 0.1), 0.0, 1.0)
			if impact_ratio > 0.15:
				speed *= lerpf(1.0, 0.35, impact_ratio)
			break
	var measured_speed: float = car.get_real_velocity().dot(direction)
	block_log_timer = maxf(0.0, block_log_timer - delta)
	if gas and not braking and absf(measured_speed) < 0.6 and car.get_slide_collision_count() > 0:
		blocked_seconds += delta
		if blocked_seconds > 0.8 and block_log_timer <= 0.0:
			block_log_timer = 3.0
			var obstruction:= "podłoże lub teren"
			for j in range(car.get_slide_collision_count()):
				var hit:= car.get_slide_collision(j)
				if absf(hit.get_normal().y) < 0.65:
					var collider_node:= hit.get_collider() as Node
					if collider_node != null:
						obstruction = str(collider_node.get_path())
					break
			blocked_label = obstruction.get_file().left(28)
			_message("BLOKADA: " + blocked_label, 2.0)
			var file:= FileAccess.open("user://r10034_blockades.log", FileAccess.READ_WRITE if FileAccess.file_exists("user://r10034_blockades.log") else FileAccess.WRITE)
			if file != null:
				file.seek_end()
				file.store_line("%s %s pos=%s fps=%s" % [current_street, obstruction, str(car.global_position), str(Engine.get_frames_per_second())])
				file.close()
	else:
		blocked_seconds = 0.0
	car.get_node("VehicleDetails").update_motion(delta, measured_speed, - steer, (braking and measured_speed >= - 0.12) or hand, true, - wheel_angle)

func _update_walker(delta: float) -> void :
	var steer:= float(int(_held("right", [KEY_D, KEY_RIGHT])) - int(_held("left", [KEY_A, KEY_LEFT])))
	var movement:= float(int(_held("gas", [KEY_W, KEY_UP])) - int(_held("brake", [KEY_S, KEY_DOWN])))
	var running: bool = _held("hand", [KEY_SPACE])
	walker.rotation.y -= steer * 2.3 * delta
	var forward: Vector3 = - walker.global_basis.z.normalized()
	var walk_speed:= (4.7 if running else 2.6) * movement
	walker.velocity = Vector3(forward.x * walk_speed, -2.0, forward.z * walk_speed)
	walker.move_and_slide()
	walk_phase += abs(walk_speed) * delta * 2.7
	var real_speed:= Vector2(walker.get_real_velocity().x, walker.get_real_velocity().z).length()
	walk_visual.set_walk(walk_phase, real_speed > 0.12, running and real_speed > 2.8)

func _check_pedestrian_collision() -> void :
	if street_life == null or abs(speed) < 4.0 or crime_cooldown > 0.0:
		return
	var forward: Vector3 = - car.global_basis.z.normalized()
	for i in range(street_life.visible_people_count):
		var person: Dictionary = street_life.people[i]
		if not person.has("position"):
			continue
		if float(person.get("hit_until", 0.0)) > street_life.clock:
			continue
		var difference: Vector3 = person.position - car.global_position
		difference.y = 0.0
		var lateral: float = abs(difference.dot(car.global_basis.x.normalized()))
		var longitudinal: float = difference.dot(forward)
		if lateral < 1.35 and abs(longitudinal) < 2.45:
			person["hit_until"] = street_life.clock + 8.0
			person["hit_position"] = person.position
			report_crime("Potrącenie przechodnia")
			speed *= 0.65
			break

func _on_side_street(position: Vector3) -> bool:
	return position.x < -20.0 and abs(position.z) < 36.0

func _update_police(delta: float) -> void :

	if police_stage7 != null and police.visible:
		police_stage7._drive(delta)

func _update_traffic(delta: float) -> void :
	traffic_refresh -= delta
	if traffic_refresh <= 0.0:
		traffic_refresh = maxf(0.4, float(traffic_tuning.get("cars_refresh_s", 0.8)))
		_refresh_traffic_pool()
	for state in traffic:
		var node: CharacterBody3D = state["body"]
		if not node.visible: continue
		var distance:= node.global_position.distance_to(active_player().global_position)
		if distance > float(traffic_tuning.get("cars_hide_m", 150)) or (state.retire and TrafficGuard.safe_spawn(active_player(), node.global_position, 55.0, 100.0)):
			TrafficGuard.set_active(node, false)
			state.current_speed = 0.0
			continue
		var route: Array = state["route"]
		var idx: int = state["index"]
		var target: Vector3 = route[idx]
		var diff: Vector3 = target - node.global_position
		diff.y = 0
		if diff.length() < 2.5:
			if idx + 1 >= route.size():
				state.retire = true
			else:
				idx += 1
				state.index = idx
				target = route[idx]
				diff = target - node.global_position
				diff.y = 0.0
		if diff.length() > 0.3 and not state.retire:
			var yaw: float = atan2( - diff.x, - diff.z)
			node.rotation.y = lerp_angle(node.rotation.y, yaw, clamp(delta * 1.2, 0.0, 1.0))
		var fwd: Vector3 = - node.global_transform.basis.z.normalized()
		var reach:= maxf(8.0, 4.0 + float(state.current_speed) * 0.8 + pow(float(state.current_speed), 2) / 12.0)
		var stop_for_player:= TrafficGuard.is_ahead(node.global_position, fwd, active_player().global_position, reach, 2.4)
		var stop_for_signal: bool = street_life != null and street_life.signals_stop and node.global_position.x < -174.0 and node.global_position.x > -190.0 and abs(node.global_position.z - 24.0) < 7.0 and fwd.x < - 0.2
		if street_life != null and street_life.junction_signals != null:
			stop_for_signal = stop_for_signal or street_life.junction_signals.must_stop(node.global_position, fwd)
		var blocked:= false
		for other in traffic:
			if other.body == node or not other.body.visible:
				continue
			var ahead: Vector3 = other.body.global_position - node.global_position
			ahead.y = 0.0
			var along:= ahead.dot(fwd)
			if along > 0.0 and along < reach and (ahead - fwd * along).length() < 2.0:
				blocked = true
				break

		var exclude: Array[RID] = [node.get_rid()]
		var probe:= node.global_position + fwd * (reach * 0.5 + 1.0) + Vector3.UP * 1.0
		var probe_timer: float = float(state.get("probe_timer", 0.0)) - delta
		if probe_timer <= 0.0:
			state["probe_blocked"] = not TrafficGuard.clear_box(get_world_3d(), probe, Vector3(2.25, 1.25, reach), node.global_basis.orthonormalized(), exclude)
			probe_timer = 0.1
		state["probe_timer"] = probe_timer
		blocked = blocked or bool(state.get("probe_blocked", false))
		if street_life != null:
			for person in street_life.people:
				if person.has("position") and TrafficGuard.is_ahead(node.global_position, fwd, person.position, reach, 1.9):
					blocked = true
					break
		var alignment:= absf(angle_difference(node.rotation.y, atan2( - diff.x, - diff.z))) if diff.length() > 0.3 else 0.0
		var wanted: float = 0.0 if state.retire or stop_for_player or stop_for_signal or blocked or alignment > 1.0 else float(state["speed"]) * lerpf(1.0, 0.38, clampf(alignment, 0.0, 1.0))
		if idx == route.size() - 1: wanted = minf(wanted, sqrt(maxf(0.0, diff.length() - 2.5) * 8.0))
		var previous: float = state.get("current_speed", 0.0)
		var actual:= move_toward(previous, wanted, delta * (11.0 if wanted < previous else 4.0 * float(node.get_node("VehicleDamage").power_factor())))
		node.velocity = Vector3(fwd.x * actual, -2, fwd.z * actual)
		var attempted:= node.velocity
		node.move_and_slide()
		node.get_node("VehicleDamage").collect_contacts(attempted)
		state["current_speed"] = Vector2(node.get_real_velocity().x, node.get_real_velocity().z).length()
		var steer_visual:= clampf(angle_difference(node.rotation.y, atan2( - diff.x, - diff.z)), - 0.5, 0.5) if diff.length() > 0.3 else 0.0
		var details = node.get_node("VehicleDetails")
		details.set_indicator(-1 if steer_visual > 0.22 else (1 if steer_visual < - 0.22 else 0))
		details.update_motion(delta, float(state["current_speed"]), steer_visual, wanted < previous - 0.1 or wanted == 0.0)

func _update_street() -> void :
	if car == null:
		return
	var player_position: Vector3 = active_player().global_position
	var p:= Vector2(player_position.x, - player_position.z)
	var closest_distance:= 15.0
	var closest_name:= "Konin"
	var source: Array = map_roads
	if is_instance_valid(city_r10025):
		var nearby: Array = city_r10025.nearby(player_position, 32.0)
		if not nearby.is_empty():
			source = nearby
	for road in source:
		if str(road.get("name", "")).is_empty():
			continue
		var coords: Array = road.get("coordinates_m", [])
		if coords.size() != 2:
			continue
		var a:= Vector2(coords[0][0], coords[0][1])
		var b:= Vector2(coords[1][0], coords[1][1])
		var ab:= b - a
		if ab.length_squared() < 0.001:
			continue
		var nearest: Vector2 = a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var distance: float = p.distance_to(nearest)
		if distance < closest_distance:
			closest_distance = distance
			closest_name = road.get("name", "Starówka")
	current_street = closest_name


func _mark_vehicle_render_layer(root: Node3D) -> void :
	if root is MeshInstance3D:
		root.layers = 2
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2

func _add_vehicle_reflections() -> void :


	var points: Array[Vector3] = [STAROWKA_SPAWN, Vector3(-1.5, 0.08, 30.0), station_route.spawn_position]
	for i in range(points.size()):
		var probe:= ReflectionProbe.new()
		probe.name = "VehicleReflection_%d" % i
		probe.size = Vector3(66.0, 12.0, 66.0)
		probe.position = Vector3(points[i].x, terrain_r4.height_at(points[i].x, points[i].z) + 2.2, points[i].z)
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.cull_mask = 1
		probe.reflection_mask = 2
		probe.max_distance = 56.0
		probe.intensity = 0.85
		probe.enable_shadows = false
		probe.mesh_lod_threshold = 2.0
		probe.visible = false
		add_child(probe)
		vehicle_reflection_probes.append(probe)

func _update_vehicle_reflections(origin: Vector3) -> void :

	var nearest: ReflectionProbe = null
	var best:= 39.0
	if not light_graphics:
		for probe in vehicle_reflection_probes:
			var distance:= Vector2(probe.position.x - origin.x, probe.position.z - origin.z).length()
			if distance < best:
				nearest = probe
				best = distance
	for probe in vehicle_reflection_probes:
		var enabled:= probe == nearest
		if probe.visible != enabled:
			probe.visible = enabled

func _apply_graphics() -> void :
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 0.7 if light_graphics else (0.88 if OS.has_feature("mobile") else 1.0)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if light_graphics else Viewport.MSAA_2X
	if sun != null:
		sun.shadow_enabled = not light_graphics
		sun.directional_shadow_max_distance = 48.0 if light_graphics else 85.0
	if street_life != null:
		street_life.set_reduced_density(light_graphics)
	if starowka_relief != null:
		for part in starowka_relief.find_children("*", "MeshInstance3D", true, false):
			part.visibility_range_end = 48.0 if light_graphics else 96.0
			part.visibility_range_end_margin = 16.0
	if is_instance_valid(camera):
		camera.far = 270.0 if light_graphics else 420.0
	_update_nearby_lamps()
	if is_instance_valid(car):
		_update_vehicle_reflections(active_player().global_position)

func toggle_graphics() -> void :
	light_graphics = not light_graphics
	_apply_graphics()

func _update_camera(delta: float) -> void :
	var actor: CharacterBody3D = active_player()
	var forward: Vector3 = - actor.global_transform.basis.z.normalized()
	var center: Vector3 = actor.global_position + Vector3(0, 1.4 if on_foot else 1.2, 0)
	var wish: Vector3 = center - forward * (4.4 if on_foot else 7.0) + Vector3(0, 1.8 if on_foot else 3.0, 0)
	var query:= PhysicsRayQueryParameters3D.create(center, wish)
	query.exclude = [car.get_rid(), police.get_rid(), walker.get_rid()]
	query.collision_mask = 1
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		wish = hit["position"] + hit["normal"] * 0.3

	var smoothed: Vector3 = camera.global_position.lerp(wish, 1.0 - exp(-6.0 * delta))
	if not hit.is_empty():
		smoothed = wish
	elif smoothed.distance_squared_to(wish) > 0.25:
		query.to = smoothed
		var sweep_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if not sweep_hit.is_empty():
			smoothed = sweep_hit["position"] + sweep_hit["normal"] * 0.3
	camera.global_position = smoothed
	camera.look_at(center + forward * (2.0 if on_foot else 3.0), Vector3.UP)
	camera.fov = lerp(camera.fov, 65.0 if on_foot else 66.0 + min(abs(speed), 22.0) * 0.28, clampf(delta * 2, 0.0, 1.0))

func _update_audio() -> void :
	if not sound_engine.playing: sound_engine.play()
	if not sound_siren.playing: sound_siren.play()
	if not sound_skid.playing: sound_skid.play()
	sound_engine.volume_db = -60 if on_foot else -16
	sound_engine.pitch_scale = 0.72 + min(abs(speed) / 22.0, 1.0) * 0.95
	sound_siren.volume_db = -60 if wanted_level == 0 or finished or not police.visible else lerp(-13.0, -38.0, clamp(active_player().global_position.distance_to(police.global_position) / 95.0, 0.0, 1.0))
	sound_skid.volume_db = -25 if not on_foot and _held("hand", [KEY_SPACE]) and abs(speed) > 5 else -60

func car_speed_kmh() -> float:
	if car == null: return 0.0
	var actual:= car.get_real_velocity()
	return Vector2(actual.x, actual.z).length() * 3.6

func restart_game() -> void :
	get_tree().reload_current_scene()
