extends Node
## Opt-in adapter. Pass the EXISTING world environment and sunlight.
## No second sun, no automatic modification of world geometry or physics.
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var original_env: Environment
var original_sun: Dictionary = {}
var active := false
const PROFILES := {
	"balanced": {"distance": 110.0, "ambient": 0.50, "sun": 1.05, "casters": 8, "actor_range": 32.0},
	"light": {"distance": 65.0, "ambient": 0.57, "sun": 0.92, "casters": 4, "actor_range": 22.0}
}
const SUN_KEYS := ["rotation", "light_color", "light_energy", "shadow_enabled", "shadow_bias", "shadow_normal_bias", "directional_shadow_max_distance", "directional_shadow_mode", "directional_shadow_fade_start"]

func activate(existing_environment: WorldEnvironment, existing_sun: DirectionalLight3D, profile: String = "balanced") -> bool:
	if not is_instance_valid(existing_environment) or not is_instance_valid(existing_sun) or not PROFILES.has(profile):
		return false
	if active:
		deactivate()
	world_env = existing_environment
	sun = existing_sun
	original_env = world_env.environment
	original_sun.clear()
	for key in SUN_KEYS:
		original_sun[key] = sun.get(key)
	var p: Dictionary = PROFILES[profile]
	var env := Environment.new() if original_env == null else original_env.duplicate() as Environment
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#528cc8")
	sky_material.sky_horizon_color = Color("#c5d8e5")
	sky_material.ground_bottom_color = Color("#515c46")
	sky_material.ground_horizon_color = Color("#c5d8e5")
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfdef1")
	env.ambient_light_energy = float(p.ambient)
	env.ambient_light_sky_contribution = 0.0
	# Avoid dependence on screen-space features or changing rendering backend.
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.sdfgi_enabled = false
	env.glow_enabled = false
	env.volumetric_fog_enabled = false
	world_env.environment = env
	# Artistic afternoon sun. Local rotation assumes unrotated parent.
	sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(128.0), 0.0)
	sun.light_color = Color("#fff0d9")
	sun.light_energy = float(p.sun)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 0.8
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = float(p.distance)
	sun.directional_shadow_fade_start = 0.8
	active = true
	return true

func deactivate() -> void:
	if not active:
		return
	if is_instance_valid(world_env):
		world_env.environment = original_env
	if is_instance_valid(sun):
		for key in original_sun:
			sun.set(key, original_sun[key])
	active = false
	original_env = null
	original_sun.clear()

func _exit_tree() -> void:
	deactivate()
