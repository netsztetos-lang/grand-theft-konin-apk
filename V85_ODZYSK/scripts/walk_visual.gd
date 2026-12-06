extends Node3D



const CHARACTER:= preload("res://assets/casual_walker.glb")
var model: Node3D
var animation_player: AnimationPlayer

func _ready() -> void :
	model = CHARACTER.instantiate() as Node3D

	model.rotation.y = PI
	add_child(model)
	var players:= model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		animation_player = players[0] as AnimationPlayer
		for anim_name in ["idle", "walk"]:
			if animation_player.has_animation(anim_name):
				animation_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		if animation_player.has_animation("idle"):
			animation_player.play("idle")
	if OS.has_feature("mobile"):
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_walk(_phase: float, moving: bool, running: bool) -> void :
	if animation_player == null:
		return
	var animation:= "walk" if moving else "idle"
	if animation_player.has_animation(animation):
		if animation_player.current_animation != animation or not animation_player.is_playing():
			animation_player.play(animation, 0.16)

		animation_player.speed_scale = (1.55 if running else 1.0) if moving else 1.0
