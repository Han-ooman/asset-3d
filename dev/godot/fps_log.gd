extends Node
## Catat performa tiap detik di build uji.

const CityMap := preload("res://city_map.gd")

var city: CityMap
var _frames := 0
var _window := 0.0
var _worst := 0.0
var _time := 0.0


static func enabled() -> bool:
	return OS.has_feature("uji") or OS.has_feature("editor") or OS.has_environment("BEJANJANG_LOK_UJI")


func _process(dt: float) -> void:
	_time += minf(dt, 0.083)
	_frames += 1
	_window += dt
	_worst = maxf(_worst, dt)
	if _window < 1.0:
		return
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var line := "BJL %d fps  terburuk %.1f ms  cpu %.1f  gpu %.1f  lubang %.1f  draw %d  segitiga %dk" % [
		roundi(_frames / _window), _worst * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(view), city.cut,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	print(line)
	# iOS tidak meneruskan print ke konsol devicectl.
	if OS.has_feature("ios"):
		var file := FileAccess.open("user://fps.txt", FileAccess.READ_WRITE if _time > 2.0 else FileAccess.WRITE)
		if file:
			file.seek_end()
			file.store_line(line)
	_frames = 0
	_window = 0.0
	_worst = 0.0
