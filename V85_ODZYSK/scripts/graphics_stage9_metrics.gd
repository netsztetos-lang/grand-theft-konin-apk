extends Node

var output: FileAccess
var frames: Array[float] = []
var elapsed:= 0.0
var previous_tick:= 0

func _ready() -> void :
	output = FileAccess.open("user://stage9_metrics.csv", FileAccess.WRITE)
	if output == null:
		set_process(false)
		return
	output.store_csv_line(PackedStringArray(["ms", "mode", "fps", "frame_p95_ms", "frame_max_ms", "engine_static_bytes", "video_bytes", "draw_calls", "objects", "primitives", "x", "z"]))
	previous_tick = Time.get_ticks_usec()

func _process(delta: float) -> void :
	var now:= Time.get_ticks_usec()
	frames.append(float(now - previous_tick) / 1000.0)
	previous_tick = now
	elapsed += delta
	if elapsed < 1.0:
		return
	frames.sort()
	var idx:= clampi(ceili(float(frames.size()) * 0.95) - 1, 0, frames.size() - 1)
	var game = get_parent()
	var pos: Vector3 = game.active_player().global_position
	output.store_csv_line(PackedStringArray([str(Time.get_ticks_msec()), "light" if game.light_graphics else "normal", str(Engine.get_frames_per_second()), str(frames[idx]), str(frames[-1]), str(Performance.get_monitor(Performance.MEMORY_STATIC)), str(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)), str(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), str(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), str(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), str(pos.x), str(pos.z)]))
	output.flush()
	frames.clear()
	elapsed = 0.0
