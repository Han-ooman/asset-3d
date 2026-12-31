extends SceneTree
## Lari tidak langsung penuh. Tarikan stick di ambang lari masih dekat
## kecepatan jalan, tarikan penuh baru 1.0.
## Jalankan: godot --headless --path dev/godot --script tools/test_run_pace.gd

var errors := 0


func _initialize() -> void:
	var hud = preload("res://hud.gd").new()
	root.add_child(hud)
	await process_frame
	hud._finger = 0
	hud._origin = Vector2.ZERO
	_pull(hud, 80.0)
	_expect(hud.running, "tarikan 80 harus masuk lari")
	_expect(hud.direction.length() < 0.7, "ambang lari jangan langsung penuh, sekarang %s" % hud.direction.length())
	_expect(hud.direction.length() > 0.45, "ambang lari jangan lebih pelan dari jalan penuh, sekarang %s" % hud.direction.length())
	_pull(hud, 96.0)
	_expect(hud.running, "tarikan 96 tetap lari")
	_expect(hud.direction.length() > 0.95, "tarikan penuh harus lari penuh, sekarang %s" % hud.direction.length())
	_pull(hud, 30.0)
	_expect(not hud.running, "tarikan 30 harus kembali jalan")
	_expect(is_equal_approx(hud.direction.length(), 1.0), "jalan penuh tetap 1.0")
	hud.queue_free()
	if errors:
		print("run_pace: %d gagal" % errors)
		quit(1)
	else:
		print("run_pace: ok")
		quit(0)


func _pull(hud, length: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = Vector2(length, 0)
	hud._input(e)


func _expect(ok: bool, msg: String) -> void:
	if ok:
		return
	errors += 1
	push_error(msg)
	print("run_pace: ", msg)
