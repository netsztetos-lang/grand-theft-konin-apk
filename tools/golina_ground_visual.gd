extends Node
## Codex ground treatment, restricted to sectors intersecting the 420 m circle.
const CENTER := Vector2(-11074.108185, -3845.732531)
const INNER_RADIUS := 260.0
const OUTER_RADIUS := 420.0
var game: Node
var material: ShaderMaterial
var soil: Texture2D
var elapsed := 0.5

func _ready() -> void:
    soil = load("res://assets/r10014/soil.png")
    var grass: Texture2D = load("res://assets/r10014/grass.png")
    var dry: Texture2D = load("res://assets/r10014/dry_grass.png")
    if soil == null or grass == null or dry == null:
        push_warning("Golina ground: missing texture; original materials kept")
        set_process(false)
        return
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D soil_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 center;
uniform float inner_radius = 260.0;
uniform float outer_radius = 420.0;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 old_ground = texture(soil_tex, UV).rgb;
    vec2 p = world_pos.xz;
    float broad = sin(p.x * 0.035 + sin(p.y * 0.018) * 1.6) * sin(p.y * 0.031 + p.x * 0.011);
    float blend_grass = smoothstep(-0.65, 0.75, broad);
    vec3 grass = texture(grass_tex, UV * 0.52).rgb * vec3(0.61, 0.72, 0.52);
    vec3 dry = texture(dry_tex, UV * 0.52).rgb * vec3(0.72, 0.74, 0.62);
    vec3 ground = mix(dry, grass, blend_grass * 0.65 + 0.12);
    float local = 1.0 - smoothstep(inner_radius, outer_radius, distance(p, center));
    ALBEDO = mix(old_ground, ground, local);
    ROUGHNESS = 0.96;
}
"""
    material = ShaderMaterial.new()
    material.shader = shader
    material.set_shader_parameter("soil_tex", soil)
    material.set_shader_parameter("grass_tex", grass)
    material.set_shader_parameter("dry_tex", dry)
    material.set_shader_parameter("center", CENTER)
    material.set_shader_parameter("inner_radius", INNER_RADIUS)
    material.set_shader_parameter("outer_radius", OUTER_RADIUS)

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed < 0.5:
        return
    elapsed = 0.0
    if not is_instance_valid(game):
        return
    var roads = game.get("roads_r10029")
    if not is_instance_valid(roads):
        return
    var active = roads.get("active")
    if not active is Dictionary:
        return
    for key in active.keys():
        var cell: PackedStringArray = str(key).split("_")
        if cell.size() != 2 or not cell[0].is_valid_int() or not cell[1].is_valid_int():
            continue
        var left: float = float(cell[0].to_int()) * 256.0
        var top: float = -float(cell[1].to_int()) * 256.0
        var closest := Vector2(clampf(CENTER.x,left,left+256.0),clampf(CENTER.y,top-256.0,top))
        if closest.distance_to(CENTER) >= OUTER_RADIUS:
            continue
        var root = active[key]
        if not is_instance_valid(root):
            continue
        var visual := root.get_node_or_null("Nawierzchnie") as MeshInstance3D
        if visual == null or visual.mesh == null:
            continue
        for i in range(visual.mesh.get_surface_count()):
            var original := visual.mesh.surface_get_material(i) as StandardMaterial3D
            if original != null and original.albedo_texture == soil and visual.get_surface_override_material(i) == null:
                visual.set_surface_override_material(i, material)
